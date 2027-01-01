import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transport_provider.dart';
import '../widgets/route_card.dart';
import 'route_details_screen.dart';

class RouteSearchScreen extends StatefulWidget {
  const RouteSearchScreen({super.key});

  @override
  State<RouteSearchScreen> createState() => _RouteSearchScreenState();
}

class _RouteSearchScreenState extends State<RouteSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allRoutes = context.watch<TransportProvider>().routes;
    final filteredRoutes = allRoutes.where((route) {
      final q = _query.toLowerCase();
      final matchesName =
          route.routeName.toLowerCase().contains(q) ||
          route.routeNumber.toLowerCase().contains(q);
      final matchesStop = route.stops.any(
        (s) => s.name.toLowerCase().contains(q),
      );
      return matchesName || matchesStop;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Search Bus Routes')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText:
                    'Search by route, area, or stop (e.g. Jahaz Chowk)...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
              onChanged: (val) => setState(() => _query = val),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: filteredRoutes.isEmpty
                  ? Center(
                      child: Text(
                        'No routes found matching "$_query"',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 15,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filteredRoutes.length,
                      itemBuilder: (context, index) {
                        final route = filteredRoutes[index];
                        return RouteCard(
                          route: route,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    RouteDetailsScreen(route: route),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
