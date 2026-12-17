import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../models/user_model.dart';

/// Paginated response returned by [UserRepository.fetchUsers].
class PaginatedUsersResult {
  const PaginatedUsersResult({
    required this.users,
    required this.hasMore,
    this.nextCursor,
  });

  final List<UserModel> users;
  final bool hasMore;
  final Object? nextCursor;
}

/// Matches [user] when the full name, any word in the name, or any phone token
/// starts with [rawQuery] (case-insensitive).
bool _matchesUserQuery(UserModel user, String rawQuery) {
  final query = rawQuery.trim().toLowerCase();
  if (query.isEmpty) return true;

  final name = user.name.toLowerCase();
  if (name.startsWith(query)) return true;

  final nameWords = name.split(RegExp(r'\s+'));
  if (nameWords.any((word) => word.startsWith(query))) return true;

  final phone = user.phoneNumber.toLowerCase();
  if (phone.startsWith(query)) return true;

  final phoneTokens = phone.split(RegExp(r'\s+'));
  return phoneTokens.any((token) => token.startsWith(query));
}

PaginatedUsersResult _filterAndPaginateUsers(
  List<UserModel> source, {
  required int limit,
  Object? cursor,
  required String searchQuery,
  required AgeCategoryFilter sortFilter,
}) {
  Iterable<UserModel> filtered = source;

  if (searchQuery.trim().isNotEmpty) {
    filtered = filtered.where((user) => _matchesUserQuery(user, searchQuery));
  }

  if (sortFilter == AgeCategoryFilter.older) {
    filtered = filtered.where((user) => user.isOlder).toList()
      ..sort((a, b) => b.age.compareTo(a.age));
  } else if (sortFilter == AgeCategoryFilter.younger) {
    filtered = filtered.where((user) => user.isYounger).toList()
      ..sort((a, b) => a.age.compareTo(b.age));
  }

  final list = filtered.toList();
  final startIndex = cursor is int ? cursor : 0;
  if (startIndex >= list.length) {
    return const PaginatedUsersResult(
      users: [],
      hasMore: false,
      nextCursor: null,
    );
  }

  final endIndex = (startIndex + limit).clamp(0, list.length);
  final page = list.sublist(startIndex, endIndex);
  final hasMore = endIndex < list.length;

  return PaginatedUsersResult(
    users: page,
    hasMore: hasMore,
    nextCursor: hasMore ? endIndex : null,
  );
}

/// Contract for fetching (with lazy loading) and creating user records.
abstract class UserRepository {
  Future<PaginatedUsersResult> fetchUsers({
    int limit = AppConstants.usersPageSize,
    Object? cursor,
    String searchQuery = '',
    AgeCategoryFilter sortFilter = AgeCategoryFilter.all,
    String? accountId,
  });

  Future<UserModel> addUser(UserModel user, {String? accountId});
}

/// Persistent local storage implementation backed by [SharedPreferences],
/// scoped per signed-in Google account.
class LocalStorageUserRepository implements UserRepository {
  LocalStorageUserRepository({SharedPreferences? preferences})
      : _preferences = preferences;

  static const String _storageKeyPrefix = 'totalx_users_v1';

  final SharedPreferences? _preferences;

  Future<SharedPreferences> get _prefs async =>
      _preferences ?? await SharedPreferences.getInstance();

  String _storageKeyFor(String? accountId) {
    final scope =
        (accountId == null || accountId.isEmpty) ? 'default' : accountId;
    return '${_storageKeyPrefix}_$scope';
  }

  Future<List<UserModel>> _loadAll(String? accountId) async {
    final prefs = await _prefs;
    final raw = prefs.getString(_storageKeyFor(accountId));
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => UserModel.fromMap('', item as Map<String, dynamic>))
        .toList();
  }

  Future<void> _saveAll(List<UserModel> users, String? accountId) async {
    final prefs = await _prefs;
    final encoded = jsonEncode(users.map((u) => u.toMap()).toList());
    await prefs.setString(_storageKeyFor(accountId), encoded);
  }

  @override
  Future<PaginatedUsersResult> fetchUsers({
    int limit = AppConstants.usersPageSize,
    Object? cursor,
    String searchQuery = '',
    AgeCategoryFilter sortFilter = AgeCategoryFilter.all,
    String? accountId,
  }) async {
    final users = await _loadAll(accountId);
    return _filterAndPaginateUsers(
      users,
      limit: limit,
      cursor: cursor,
      searchQuery: searchQuery,
      sortFilter: sortFilter,
    );
  }

  @override
  Future<UserModel> addUser(UserModel user, {String? accountId}) async {
    final users = await _loadAll(accountId);
    final created = user.copyWith(
      id: 'user_${DateTime.now().microsecondsSinceEpoch}',
    );
    users.insert(0, created);
    await _saveAll(users, accountId);
    return created;
  }
}

/// In-memory repository (empty by default) for unit/widget tests.
class InMemoryUserRepository implements UserRepository {
  InMemoryUserRepository({List<UserModel>? initialUsers})
      : _usersByAccount = {
          if (initialUsers != null) 'default': List<UserModel>.from(initialUsers),
        };

  final Map<String, List<UserModel>> _usersByAccount;

  List<UserModel> _bucketFor(String? accountId) {
    final key =
        (accountId == null || accountId.isEmpty) ? 'default' : accountId;
    return _usersByAccount.putIfAbsent(key, () => []);
  }

  @override
  Future<PaginatedUsersResult> fetchUsers({
    int limit = AppConstants.usersPageSize,
    Object? cursor,
    String searchQuery = '',
    AgeCategoryFilter sortFilter = AgeCategoryFilter.all,
    String? accountId,
  }) async {
    return _filterAndPaginateUsers(
      _bucketFor(accountId),
      limit: limit,
      cursor: cursor,
      searchQuery: searchQuery,
      sortFilter: sortFilter,
    );
  }

  @override
  Future<UserModel> addUser(UserModel user, {String? accountId}) async {
    final created = user.copyWith(
      id: 'user_${DateTime.now().microsecondsSinceEpoch}',
    );
    _bucketFor(accountId).insert(0, created);
    return created;
  }
}
