import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transport_provider.dart';
import '../theme/app_theme.dart';

class SavedAdvisoriesScreen extends StatelessWidget {
  const SavedAdvisoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransportProvider>();
    final savedList = provider.savedAdvisories;

    return Scaffold(
      appBar: AppBar(title: const Text('Offline Saved Advisories')),
      body: savedList.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 56,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No Offline Advisories Saved Yet',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tap "Save Offline" on the live weather/road card on the Home Screen to store bulletins locally in SQLite.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: savedList.length,
              itemBuilder: (context, index) {
                final item = savedList[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.primaryNavy,
                      child: const Icon(
                        Icons.wb_cloudy_rounded,
                        color: AppTheme.accentAmber,
                      ),
                    ),
                    title: Text(
                      '${item.conditionSummary} • ${item.temperatureC.toStringAsFixed(1)}°C',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(item.routeImpactNote),
                        const SizedBox(height: 6),
                        Text(
                          'Wind: ${item.windSpeedKmh} km/h • Recorded: ${item.fetchedAt}',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    trailing: IconButton(
                      tooltip: 'Delete Saved Advisory',
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppTheme.errorRose,
                      ),
                      onPressed: () async {
                        await provider.deleteSavedAdvisory(item.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Saved advisory removed from SQLite.',
                              ),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }
}
