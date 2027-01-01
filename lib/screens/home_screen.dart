import '../services/reminders.dart';
import "issue_reports_screen.dart";
import "native_features_screen.dart";
import "login_screen.dart";
import "../services/auth_service.dart";
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/bus_route.dart';
import '../providers/transport_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/route_card.dart';
import 'add_route_screen.dart';
import 'route_details_screen.dart';
import 'route_search_screen.dart';
import 'saved_advisories_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final AppLifecycleListener _lifecycle;
  bool _loaded = false;
  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _openReminder() async {
    if (!_loaded) return;
    final id = await Reminders.opened();
    if (!mounted || id == null) return;
    final routes = context.read<TransportProvider>().routes.where(
      (r) => r.id == id,
    );
    if (routes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This route is no longer available.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RouteDetailsScreen(route: routes.first),
      ),
    );
  }

  String _selectedShiftFilter = 'All';

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _openReminder);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await context.read<TransportProvider>().initializeApp();
      if (mounted) {
        _loaded = true;
        await _openReminder();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransportProvider>();

    final displayedRoutes = provider.routes.where((route) {
      if (_selectedShiftFilter == 'All') return true;
      return route.shift == _selectedShiftFilter;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Campus Transport Assistant'),
            Badge(
              backgroundColor: AppTheme.accentAmber,
              textColor: AppTheme.primaryNavy,
              label: Text(provider.isAdmin ? 'Admin' : 'Student'),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip:
                'Offline Saved Advisories (${provider.savedAdvisories.length})',
            icon: Badge(
              label: Text('${provider.savedAdvisories.length}'),
              isLabelVisible: provider.savedAdvisories.isNotEmpty,
              child: const Icon(Icons.bookmarks_outlined),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SavedAdvisoriesScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Search Routes & Stops',
            icon: const Icon(Icons.search_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RouteSearchScreen()),
              );
            },
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWideScreen = constraints.maxWidth >= 750;

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isWideScreen ? 32 : 16,
              vertical: 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const IssueReportsScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.assignment_outlined),
                      label: const Text("Issue reports"),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NativeFeaturesScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.sensors),
                      label: const Text("Native features"),
                    ),
                    TextButton.icon(
                      onPressed: AuthService.ready
                          ? AuthService.logout
                          : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LoginScreen(),
                              ),
                            ),
                      icon: const Icon(Icons.person_outline),
                      label: Text(
                        AuthService.ready ? "Log out" : "Local mode • Log in",
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Hero Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.primaryNavy, Color(0xFF1E3A8A)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Assalam-o-Alaikum, Arsalan',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Campus Routes & Live Road Status',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          _buildStatBadge(
                            Icons.directions_bus,
                            '${provider.routes.length} Routes',
                          ),
                          _buildStatBadge(
                            Icons.star_rounded,
                            '${provider.favouriteRoutes.length} Favourites',
                          ),
                          _buildStatBadge(
                            Icons.offline_pin,
                            '${provider.savedAdvisories.length} Saved Bulletins',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Live Web API Weather & Road Advisory Card (Tasks 1, 2 & 5)
                Consumer<TransportProvider>(
                  builder: (context, p, _) => AnimatedSize(
                    duration: const Duration(milliseconds: 240),
                    alignment: Alignment.topCenter,
                    child: _buildApiAdvisoryCard(context, p),
                  ),
                ),
                const SizedBox(height: 20),

                // Routes Header & Shift Chips
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  children: [
                    const Text(
                      'Campus Bus Routes',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RouteSearchScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.search, size: 18),
                      label: const Text('Search Stops'),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: ['All', 'Morning', 'Evening'].map((shift) {
                    final isSelected = _selectedShiftFilter == shift;
                    return ChoiceChip(
                      label: Text(shift),
                      selected: isSelected,
                      selectedColor: AppTheme.primaryNavy,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppTheme.primaryNavy,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) =>
                          setState(() => _selectedShiftFilter = shift),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),

                if (provider.routeError != null)
                  Text(provider.routeError!)
                else if (displayedRoutes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text('No routes stored for this shift.'),
                    ),
                  )
                else if (isWideScreen)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 4,
                          childAspectRatio: 2.3,
                        ),
                    itemCount: displayedRoutes.length,
                    itemBuilder: (context, index) =>
                        _buildRouteItem(displayedRoutes[index]),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: displayedRoutes.length,
                    itemBuilder: (context, index) =>
                        _buildRouteItem(displayedRoutes[index]),
                  ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: !provider.isAdmin
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppTheme.accentAmber,
              foregroundColor: AppTheme.primaryNavy,
              onPressed: () {
                if (!provider.isAdmin) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddRouteScreen()),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text(
                'Add Route',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
    );
  }

  Widget _buildApiAdvisoryCard(
    BuildContext context,
    TransportProvider provider,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.cloud_sync_rounded, color: AppTheme.accentTeal),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Live Namal Road & Weather Advisory (API)',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
              IconButton(
                tooltip: 'Refresh API',
                icon: const Icon(Icons.refresh_rounded, size: 20),
                onPressed: provider.apiStatus == LoadStatus.loading
                    ? null
                    : () => provider.fetchLiveAdvisory(forceRefresh: true),
              ),
            ],
          ),
          const Divider(),
          if (provider.apiStatus == LoadStatus.loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                  SizedBox(width: 12),
                  Text('Fetching live Mianwali weather & road conditions...'),
                ],
              ),
            )
          else if (provider.apiStatus == LoadStatus.error)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  provider.apiErrorMessage ?? 'Failed to load API data.',
                  style: const TextStyle(
                    color: AppTheme.errorRose,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        provider.fetchLiveAdvisory(forceRefresh: true);
                      },
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Retry API'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SavedAdvisoriesScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.offline_pin, size: 16),
                      label: Text(
                        'View Offline Saved (${provider.savedAdvisories.length})',
                      ),
                    ),
                  ],
                ),
              ],
            )
          else if (provider.liveAdvisory != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${provider.liveAdvisory!.conditionSummary} • ${provider.liveAdvisory!.temperatureC.toStringAsFixed(1)}°C',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryNavy,
                      ),
                    ),
                    Text(
                      'Wind: ${provider.liveAdvisory!.windSpeedKmh} km/h',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  provider.liveAdvisory!.routeImpactNote,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentTeal,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () async {
                        final saved = await provider
                            .saveCurrentAdvisoryOffline();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: saved
                                ? AppTheme.successEmerald
                                : AppTheme.accentAmber,
                            content: Text(
                              saved
                                  ? 'Advisory saved to SQLite for offline viewing!'
                                  : 'This advisory is already saved offline (duplicate prevented).',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.download_done, size: 18),
                      label: const Text('Save Offline'),
                    ),
                    const SizedBox(width: 10),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SavedAdvisoriesScreen(),
                          ),
                        );
                      },
                      child: Text(
                        'Saved (${provider.savedAdvisories.length}) →',
                      ),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildStatBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppTheme.accentAmber),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteItem(BusRoute route) {
    return RouteCard(
      route: route,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => RouteDetailsScreen(route: route)),
        );
      },
    );
  }
}
