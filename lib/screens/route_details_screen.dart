import "../services/reminders.dart";
import "../widgets/ride_reminder.dart";
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/bus_route.dart';
import '../providers/transport_provider.dart';
import '../theme/app_theme.dart';
import 'edit_route_screen.dart';

class RouteDetailsScreen extends StatefulWidget {
  final BusRoute route;

  const RouteDetailsScreen({super.key, required this.route});

  @override
  State<RouteDetailsScreen> createState() => _RouteDetailsScreenState();
}

class _RouteDetailsScreenState extends State<RouteDetailsScreen> {
  int? _expandedStopIndex;

  Future<void> _confirmDelete(
    BuildContext context,
    TransportProvider provider,
    BusRoute route,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${route.routeNumber}?'),
        content: Text(
          'Are you sure you want to remove "${route.routeName}" for all users?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRose,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted && provider.isAdmin) {
      final deleted = await provider.deleteRoute(route.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: deleted
              ? AppTheme.successEmerald
              : AppTheme.errorRose,
          content: Text(
            deleted
                ? 'Route ${route.routeNumber} deleted from database.'
                : 'Could not delete route. Check access and retry.',
          ),
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransportProvider>();
    final currentRoute = provider.routes.firstWhere(
      (r) => r.id == widget.route.id,
      orElse: () => widget.route,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('${currentRoute.routeNumber} Details'),
        actions: [
          IconButton(
            tooltip: 'Toggle Favourite',
            icon: Icon(
              currentRoute.isFavourite
                  ? Icons.star_rounded
                  : Icons.star_border_rounded,
              color: currentRoute.isFavourite
                  ? AppTheme.accentAmber
                  : Colors.white,
            ),
            onPressed: () => provider.toggleFavourite(currentRoute.id),
          ),
          if (provider.isAdmin)
            IconButton(
              tooltip: 'Edit Route',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () {
                if (!provider.isAdmin) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditRouteScreen(route: currentRoute),
                  ),
                );
              },
            ),
          if (provider.isAdmin)
            IconButton(
              tooltip: 'Delete Route',
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: () => _confirmDelete(context, provider, currentRoute),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryNavy, AppTheme.secondarySlate],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Chip(
                        backgroundColor: AppTheme.accentAmber,
                        label: Text(
                          '${currentRoute.shift.toUpperCase()} • ${currentRoute.status.toUpperCase()}',
                          style: const TextStyle(
                            color: AppTheme.primaryNavy,
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      Text(
                        'Bus: ${currentRoute.busPlateNumber}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    currentRoute.routeName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Divider(color: Colors.white24),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.person_pin,
                        color: AppTheme.accentTeal,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Driver: ${currentRoute.driverName} (${currentRoute.driverPhone})',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (currentRoute.status == 'Delayed')
              Text('Delay: ${currentRoute.delayMinutes} minutes'),
            if (Reminders.supported) RideReminder(currentRoute),
            const SizedBox(height: 24),
            const Text(
              'Pickup Points & Timings (Tap stop for distance)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: currentRoute.stops.length,
              itemBuilder: (context, index) {
                final stop = currentRoute.stops[index];
                final isLast = index == currentRoute.stops.length - 1;
                final isExpanded = _expandedStopIndex == index;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _expandedStopIndex = isExpanded ? null : index;
                    });
                  },
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: isLast
                                  ? AppTheme.accentAmber
                                  : AppTheme.accentTeal,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                            ),
                          ),
                          if (!isLast)
                            Container(
                              width: 2,
                              height: isExpanded ? 74 : 46,
                              color: Colors.grey.shade300,
                            ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isExpanded
                                  ? AppTheme.accentTeal
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      stop.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    stop.arrivalTime,
                                    style: const TextStyle(
                                      color: AppTheme.primaryNavy,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                              if (isExpanded) ...[
                                const SizedBox(height: 8),
                                Text(
                                  stop.distanceFromCampusKm == 0
                                      ? 'Destination: Namal University Mianwali Campus'
                                      : 'Distance to Campus: ${stop.distanceFromCampusKm} km • Arrive 5 mins early',
                                  style: TextStyle(
                                    color: Colors.grey.shade700,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
