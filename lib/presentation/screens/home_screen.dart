import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/services/location_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/user_provider.dart';
import '../widgets/add_user_dialog.dart';
import '../widgets/sort_bottom_sheet.dart';
import '../widgets/user_card.dart';

/// Main directory screen with search, age-category sorting,
/// lazy-loaded user list, and user creation.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final LocationService _locationService = const LocationService();

  String _locationLabel = 'Locating...';
  LocationStatus _locationStatus = LocationStatus.granted;
  bool _pendingSettingsRefresh = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_onScroll);
    _loadCurrentLocation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<UserProvider>().loadInitialUsers();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _pendingSettingsRefresh) {
      _pendingSettingsRefresh = false;
      _loadCurrentLocation();
    }
  }

  Future<void> _loadCurrentLocation() async {
    final result = await _locationService.fetchCurrentLocation();
    if (!mounted) return;
    setState(() {
      _locationLabel = result.label;
      _locationStatus = result.status;
    });
  }

  Future<void> _handleLocationTap() async {
    if (_locationStatus == LocationStatus.deniedForever) {
      _pendingSettingsRefresh = true;
      await _locationService.openAppSettings();
      return;
    }
    if (_locationStatus == LocationStatus.serviceDisabled) {
      _pendingSettingsRefresh = true;
      await _locationService.openLocationSettings();
      return;
    }
    await _loadCurrentLocation();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 180) {
      context.read<UserProvider>().loadMoreUsers();
    }
  }

  Future<void> _openSortSheet() async {
    final userProvider = context.read<UserProvider>();
    final selected = await showModalBottomSheet<AgeCategoryFilter>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => SortBottomSheet(currentFilter: userProvider.sortFilter),
    );
    if (selected != null && mounted) {
      await userProvider.setSortFilter(selected);
    }
  }

  Future<void> _openAddUserDialog() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 500),
        reverseDuration: Duration(milliseconds: 450),
      ),
      builder: (_) => const AddUserDialog(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      body: Column(
        children: [
          _TopLocationHeader(
            locationLabel: _locationLabel,
            showLocationArrow: _locationStatus != LocationStatus.granted,
            onRefreshLocation: _handleLocationTap,
            onSignOut: () => context.read<AuthProvider>().signOut(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {});
                      context.read<UserProvider>().onSearchChanged(value);
                    },
                    decoration: InputDecoration(
                      hintText: 'search by name or phone',
                      hintStyle: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 14.5,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppTheme.textSecondary,
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                                context.read<UserProvider>().applySearch('');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide:
                            const BorderSide(color: AppTheme.borderLight),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide:
                            const BorderSide(color: AppTheme.borderLight),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: const BorderSide(
                          color: AppTheme.primaryBlue,
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Material(
                  color: AppTheme.darkHeader,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: _openSortSheet,
                    borderRadius: BorderRadius.circular(12),
                    child: const SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(
                        Icons.filter_list,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                const Text(
                  'Users Lists',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const Spacer(),
                if (userProvider.sortFilter != AgeCategoryFilter.all)
                  InputChip(
                    label: Text(
                      userProvider.sortFilter.label,
                      style: const TextStyle(fontSize: 12),
                    ),
                    onDeleted: () =>
                        userProvider.setSortFilter(AgeCategoryFilter.all),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ),
          Expanded(
            child: _buildUserList(userProvider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddUserDialog,
        backgroundColor: AppTheme.darkHeader,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 28),
      ),
      ),
    );
  }

  Widget _buildUserList(UserProvider userProvider) {
    if (userProvider.isLoading && userProvider.users.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (userProvider.errorMessage != null && userProvider.users.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                userProvider.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: userProvider.loadInitialUsers,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (userProvider.users.isEmpty) {
      final hasFilters = userProvider.searchQuery.trim().isNotEmpty ||
          userProvider.sortFilter != AgeCategoryFilter.all;
      return RefreshIndicator(
        onRefresh: userProvider.loadInitialUsers,
        child: ListView(
          children: [
            const SizedBox(height: 120),
            Center(
              child: Text(
                hasFilters
                    ? 'No matching users found'
                    : 'No users yet. Tap + to add a user.',
                style: const TextStyle(
                  fontSize: 15,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final itemCount =
        userProvider.users.length + (userProvider.isLoadingMore ? 1 : 0);

    return RefreshIndicator(
      onRefresh: userProvider.loadInitialUsers,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          if (index >= userProvider.users.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                ),
              ),
            );
          }
          return UserCard(user: userProvider.users[index]);
        },
      ),
    );
  }
}

class _TopLocationHeader extends StatelessWidget {
  const _TopLocationHeader({
    required this.locationLabel,
    required this.showLocationArrow,
    required this.onRefreshLocation,
    required this.onSignOut,
  });

  final String locationLabel;
  final bool showLocationArrow;
  final VoidCallback onRefreshLocation;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.darkHeader,
      width: double.infinity,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onRefreshLocation,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          locationLabel,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (showLocationArrow) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right,
                          color: Colors.white70,
                          size: 20,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 48,
                height: 32,
                child: IconButton(
                  onPressed: onSignOut,
                  tooltip: 'Sign out',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(
                    Icons.logout,
                    color: Colors.white70,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
