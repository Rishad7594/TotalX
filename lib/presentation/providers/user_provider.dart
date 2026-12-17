import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/user_repository.dart';

/// Provider managing paginated (lazy-loaded) users, search, sorting, and creation.
class UserProvider extends ChangeNotifier {
  UserProvider({required UserRepository userRepository})
      : _userRepository = userRepository;

  final UserRepository _userRepository;

  final List<UserModel> _users = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isSaving = false;
  bool _hasMore = true;
  Object? _nextCursor;
  String _searchQuery = '';
  AgeCategoryFilter _sortFilter = AgeCategoryFilter.all;
  String? _accountId;
  String? _errorMessage;
  Timer? _searchDebounce;

  /// Updates the active signed-in account scope and resets cached list state.
  void setAccountScope(String? accountId) {
    if (_accountId == accountId) return;
    _accountId = accountId;
    _searchDebounce?.cancel();
    _users.clear();
    _nextCursor = null;
    _hasMore = true;
    _searchQuery = '';
    _sortFilter = AgeCategoryFilter.all;
    _errorMessage = null;
  }

  List<UserModel> get users => List.unmodifiable(_users);
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isSaving => _isSaving;
  bool get hasMore => _hasMore;
  String get searchQuery => _searchQuery;
  AgeCategoryFilter get sortFilter => _sortFilter;
  String? get errorMessage => _errorMessage;

  /// Loads the first page of users, resetting any existing pagination state.
  Future<void> loadInitialUsers() async {
    _isLoading = true;
    _errorMessage = null;
    _nextCursor = null;
    _hasMore = true;
    notifyListeners();

    try {
      final result = await _userRepository.fetchUsers(
        limit: AppConstants.usersPageSize,
        searchQuery: _searchQuery,
        sortFilter: _sortFilter,
        accountId: _accountId,
      );
      _users
        ..clear()
        ..addAll(result.users);
      _hasMore = result.hasMore;
      _nextCursor = result.nextCursor;
    } catch (e) {
      _errorMessage = 'Failed to load users. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Lazily fetches the next page of users when scrolling near the list bottom.
  Future<void> loadMoreUsers() async {
    if (_isLoading || _isLoadingMore || !_hasMore) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      final result = await _userRepository.fetchUsers(
        limit: AppConstants.usersPageSize,
        cursor: _nextCursor,
        searchQuery: _searchQuery,
        sortFilter: _sortFilter,
        accountId: _accountId,
      );
      _users.addAll(result.users);
      _hasMore = result.hasMore;
      _nextCursor = result.nextCursor;
    } catch (e) {
      _errorMessage = 'Failed to load more users.';
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  /// Updates the search query (name or phone number) with debounce.
  void onSearchChanged(String query) {
    _searchDebounce?.cancel();
    _searchQuery = query;
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      loadInitialUsers();
    });
  }

  /// Immediately applies a search query without waiting for debounce.
  Future<void> applySearch(String query) async {
    _searchDebounce?.cancel();
    _searchQuery = query;
    await loadInitialUsers();
  }

  /// Applies an age-category filter and reloads from page 1.
  Future<void> setSortFilter(AgeCategoryFilter filter) async {
    if (_sortFilter == filter) return;
    _sortFilter = filter;
    await loadInitialUsers();
  }

  /// Persists a new user and refreshes the list.
  Future<bool> addUser({
    required String name,
    required String phoneNumber,
    required int age,
    String? localImagePath,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final newUser = UserModel(
        id: '',
        name: name.trim(),
        phoneNumber: phoneNumber.trim(),
        age: age,
        localImagePath: localImagePath,
        createdAt: DateTime.now(),
      );
      await _userRepository.addUser(newUser, accountId: _accountId);
      _isSaving = false;
      await loadInitialUsers();
      return true;
    } catch (e) {
      _errorMessage = 'Could not save user. Please try again.';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
