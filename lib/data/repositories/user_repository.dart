import 'package:cloud_firestore/cloud_firestore.dart';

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

/// Contract for fetching (with lazy loading) and creating user records.
abstract class UserRepository {
  Future<PaginatedUsersResult> fetchUsers({
    int limit = AppConstants.usersPageSize,
    Object? cursor,
    String searchQuery = '',
    AgeCategoryFilter sortFilter = AgeCategoryFilter.all,
  });

  Future<UserModel> addUser(UserModel user);
}

/// Cloud Firestore implementation supporting cursor-based lazy loading.
class FirestoreUserRepository implements UserRepository {
  FirestoreUserRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

  @override
  Future<PaginatedUsersResult> fetchUsers({
    int limit = AppConstants.usersPageSize,
    Object? cursor,
    String searchQuery = '',
    AgeCategoryFilter sortFilter = AgeCategoryFilter.all,
  }) async {
    Query<Map<String, dynamic>> query = _usersCollection;

    if (sortFilter == AgeCategoryFilter.older) {
      query = query
          .where('age', isGreaterThan: AppConstants.olderAgeThreshold)
          .orderBy('age', descending: true);
    } else if (sortFilter == AgeCategoryFilter.younger) {
      query = query
          .where('age', isLessThan: AppConstants.olderAgeThreshold)
          .orderBy('age', descending: false);
    } else {
      query = query.orderBy('createdAt', descending: true);
    }

    if (cursor is DocumentSnapshot<Map<String, dynamic>>) {
      query = query.startAfterDocument(cursor);
    }

    final snapshot = await query.limit(limit).get();
    final fetched = snapshot.docs
        .map((doc) => UserModel.fromMap(doc.id, doc.data()))
        .toList();

    final filtered = searchQuery.trim().isEmpty
        ? fetched
        : fetched.where((u) => _matchesUserQuery(u, searchQuery)).toList();

    return PaginatedUsersResult(
      users: filtered,
      hasMore: snapshot.docs.length == limit,
      nextCursor: snapshot.docs.isNotEmpty ? snapshot.docs.last : null,
    );
  }

  @override
  Future<UserModel> addUser(UserModel user) async {
    final docRef = await _usersCollection.add(user.toMap());
    return user.copyWith(id: docRef.id);
  }
}

/// In-memory paginated repository for offline/unconfigured environments & tests.
class InMemoryUserRepository implements UserRepository {
  InMemoryUserRepository({List<UserModel>? seedUsers})
      : _users = List<UserModel>.from(seedUsers ?? _defaultSeedUsers());

  final List<UserModel> _users;

  @override
  Future<PaginatedUsersResult> fetchUsers({
    int limit = AppConstants.usersPageSize,
    Object? cursor,
    String searchQuery = '',
    AgeCategoryFilter sortFilter = AgeCategoryFilter.all,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));

    Iterable<UserModel> filtered = _users;

    if (searchQuery.trim().isNotEmpty) {
      filtered =
          filtered.where((user) => _matchesUserQuery(user, searchQuery));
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

  @override
  Future<UserModel> addUser(UserModel user) async {
    final created = user.copyWith(
      id: 'user_${DateTime.now().microsecondsSinceEpoch}',
    );
    _users.insert(0, created);
    return created;
  }

  static List<UserModel> _defaultSeedUsers() {
    final now = DateTime.now();
    return [
      UserModel(
        id: '1',
        name: 'Martin Dokidis',
        phoneNumber: '+91 9876543210',
        age: 34,
        imageUrl: 'https://i.pravatar.cc/150?img=11',
        createdAt: now.subtract(const Duration(minutes: 1)),
      ),
      UserModel(
        id: '2',
        name: 'Marilyn Rosser',
        phoneNumber: '+91 9876543211',
        age: 65,
        imageUrl: 'https://i.pravatar.cc/150?img=5',
        createdAt: now.subtract(const Duration(minutes: 2)),
      ),
      UserModel(
        id: '3',
        name: 'Cristofer Lipshutz',
        phoneNumber: '+91 9876543212',
        age: 28,
        imageUrl: 'https://i.pravatar.cc/150?img=12',
        createdAt: now.subtract(const Duration(minutes: 3)),
      ),
      UserModel(
        id: '4',
        name: 'Wilson Botosh',
        phoneNumber: '+91 9876543213',
        age: 72,
        imageUrl: 'https://i.pravatar.cc/150?img=15',
        createdAt: now.subtract(const Duration(minutes: 4)),
      ),
      UserModel(
        id: '5',
        name: 'Anika Saris',
        phoneNumber: '+91 9876543214',
        age: 24,
        imageUrl: 'https://i.pravatar.cc/150?img=9',
        createdAt: now.subtract(const Duration(minutes: 5)),
      ),
      UserModel(
        id: '6',
        name: 'Phillip Gouse',
        phoneNumber: '+91 9876543215',
        age: 63,
        imageUrl: 'https://i.pravatar.cc/150?img=18',
        createdAt: now.subtract(const Duration(minutes: 6)),
      ),
      UserModel(
        id: '7',
        name: 'Wilson Bergson',
        phoneNumber: '+91 9876543216',
        age: 39,
        imageUrl: 'https://i.pravatar.cc/150?img=20',
        createdAt: now.subtract(const Duration(minutes: 7)),
      ),
      UserModel(
        id: '8',
        name: 'Kierra Franci',
        phoneNumber: '+91 9876543217',
        age: 68,
        imageUrl: 'https://i.pravatar.cc/150?img=25',
        createdAt: now.subtract(const Duration(minutes: 8)),
      ),
      UserModel(
        id: '9',
        name: 'Ruben Workman',
        phoneNumber: '+91 9876543218',
        age: 45,
        imageUrl: 'https://i.pravatar.cc/150?img=33',
        createdAt: now.subtract(const Duration(minutes: 9)),
      ),
      UserModel(
        id: '10',
        name: 'Tatiana Dias',
        phoneNumber: '+91 9876543219',
        age: 74,
        imageUrl: 'https://i.pravatar.cc/150?img=32',
        createdAt: now.subtract(const Duration(minutes: 10)),
      ),
      UserModel(
        id: '11',
        name: 'Marcus Vetrovs',
        phoneNumber: '+91 9876543220',
        age: 31,
        imageUrl: 'https://i.pravatar.cc/150?img=51',
        createdAt: now.subtract(const Duration(minutes: 11)),
      ),
      UserModel(
        id: '12',
        name: 'Gretchen Culhane',
        phoneNumber: '+91 9876543221',
        age: 62,
        imageUrl: 'https://i.pravatar.cc/150?img=44',
        createdAt: now.subtract(const Duration(minutes: 12)),
      ),
      UserModel(
        id: '13',
        name: 'Jaxson Korsgaard',
        phoneNumber: '+91 9876543222',
        age: 22,
        imageUrl: 'https://i.pravatar.cc/150?img=53',
        createdAt: now.subtract(const Duration(minutes: 13)),
      ),
      UserModel(
        id: '14',
        name: 'Lydia Ekstrom',
        phoneNumber: '+91 9876543223',
        age: 70,
        imageUrl: 'https://i.pravatar.cc/150?img=47',
        createdAt: now.subtract(const Duration(minutes: 14)),
      ),
      UserModel(
        id: '15',
        name: 'Desirae Schleifer',
        phoneNumber: '+91 9876543224',
        age: 52,
        imageUrl: 'https://i.pravatar.cc/150?img=49',
        createdAt: now.subtract(const Duration(minutes: 15)),
      ),
      UserModel(
        id: '16',
        name: 'Nolan Mango',
        phoneNumber: '+91 9876543225',
        age: 66,
        imageUrl: 'https://i.pravatar.cc/150?img=59',
        createdAt: now.subtract(const Duration(minutes: 16)),
      ),
      UserModel(
        id: '17',
        name: 'Skylar Levin',
        phoneNumber: '+91 9876543226',
        age: 27,
        imageUrl: 'https://i.pravatar.cc/150?img=60',
        createdAt: now.subtract(const Duration(minutes: 17)),
      ),
      UserModel(
        id: '18',
        name: 'Avery Stanton',
        phoneNumber: '+91 9876543227',
        age: 79,
        imageUrl: 'https://i.pravatar.cc/150?img=61',
        createdAt: now.subtract(const Duration(minutes: 18)),
      ),
    ];
  }
}
