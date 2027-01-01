import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/bus_route.dart';
import '../providers/transport_provider.dart';
import '../theme/app_theme.dart';

class AddRouteScreen extends StatefulWidget {
  const AddRouteScreen({super.key});

  @override
  State<AddRouteScreen> createState() => _AddRouteScreenState();
}

class _AddRouteScreenState extends State<AddRouteScreen> {
  final _formKey = GlobalKey<FormState>();

  // Route & Driver Controllers
  final _routeNumController = TextEditingController();
  final _routeNameController = TextEditingController();
  final _plateController = TextEditingController();
  final _driverNameController = TextEditingController();
  final _driverPhoneController = TextEditingController();

  // Dynamic Stop Input Controllers
  final _stopNameController = TextEditingController();
  final _stopTimeController = TextEditingController();
  final _stopDistanceController = TextEditingController();

  String _selectedShift = 'Morning';

  // List holding multiple stops added by the admin
  final List<BusStop> _addedStops = [
    BusStop(
      name: 'Namal University Main Gate',
      arrivalTime: '08:15 AM',
      distanceFromCampusKm: 0.0,
    ),
  ];

  @override
  void dispose() {
    _routeNumController.dispose();
    _routeNameController.dispose();
    _plateController.dispose();
    _driverNameController.dispose();
    _driverPhoneController.dispose();
    _stopNameController.dispose();
    _stopTimeController.dispose();
    _stopDistanceController.dispose();
    super.dispose();
  }

  void _addStopToList() {
    final stopName = _stopNameController.text.trim();
    final stopTime = _stopTimeController.text.trim();
    final distanceText = _stopDistanceController.text.trim();

    if (stopName.isEmpty || stopTime.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTheme.errorRose,
          content: Text('Please enter both Stop Name and Arrival Timing.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final distance = double.tryParse(distanceText) ?? 15.0;

    setState(() {
      // Insert before the final destination (Namal University) if Morning shift, or append
      if (_selectedShift == 'Morning' && _addedStops.isNotEmpty) {
        _addedStops.insert(
          _addedStops.length - 1,
          BusStop(
            name: stopName,
            arrivalTime: stopTime,
            distanceFromCampusKm: distance,
          ),
        );
      } else {
        _addedStops.add(
          BusStop(
            name: stopName,
            arrivalTime: stopTime,
            distanceFromCampusKm: distance,
          ),
        );
      }
      _stopNameController.clear();
      _stopTimeController.clear();
      _stopDistanceController.clear();
    });
  }

  void _removeStop(int index) {
    setState(() {
      _addedStops.removeAt(index);
    });
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (_addedStops.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTheme.errorRose,
          content: Text(
            'Please add at least 2 pickup stops before publishing.',
          ),
        ),
      );
      return;
    }

    final newRoute = BusRoute(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      routeNumber: _routeNumController.text.trim().toUpperCase(),
      routeName: _routeNameController.text.trim(),
      busPlateNumber: _plateController.text.trim().toUpperCase(),
      driverName: _driverNameController.text.trim(),
      driverPhone: _driverPhoneController.text.trim(),
      shift: _selectedShift,
      status: 'On Time',
      stops: List<BusStop>.from(_addedStops),
    );

    final saved = await context.read<TransportProvider>().addRoute(newRoute);
    if (!mounted) return;
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not publish route. Check access and retry.'),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.successEmerald,
        content: Text(
          'Route ${newRoute.routeNumber} with ${newRoute.stops.length} stops published!',
        ),
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (!context.watch<TransportProvider>().isAdmin) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Admin access required')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Admin: Add New Bus Route')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '1. Route & Driver Details',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),

                  // Route Code & Shift Row
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _routeNumController,
                          decoration: const InputDecoration(
                            labelText: 'Route Code (e.g., R-04)',
                            prefixIcon: Icon(Icons.tag),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Required';
                            }
                            if (!RegExp(
                              r'^R-\d{2}$',
                              caseSensitive: false,
                            ).hasMatch(value.trim())) {
                              return 'Use R-XX format';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedShift,
                          decoration: const InputDecoration(
                            labelText: 'Shift',
                            prefixIcon: Icon(Icons.wb_sunny_outlined),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Morning',
                              child: Text('Morning'),
                            ),
                            DropdownMenuItem(
                              value: 'Evening',
                              child: Text('Evening'),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedShift = val);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  TextFormField(
                    controller: _routeNameController,
                    decoration: const InputDecoration(
                      labelText: 'Route Name / Area Coverage',
                      prefixIcon: Icon(Icons.route),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().length < 5) {
                        return 'Enter a descriptive route name (min 5 characters)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  TextFormField(
                    controller: _plateController,
                    decoration: const InputDecoration(
                      labelText: 'Bus Registration Plate (e.g., MWI-9012)',
                      prefixIcon: Icon(Icons.directions_bus),
                    ),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                        ? 'Bus plate is required'
                        : null,
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _driverNameController,
                          decoration: const InputDecoration(
                            labelText: 'Driver Name',
                            prefixIcon: Icon(Icons.person),
                          ),
                          validator: (value) =>
                              (value == null || value.trim().length < 3)
                              ? 'Enter full name'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _driverPhoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Driver Phone',
                            prefixIcon: Icon(Icons.phone),
                          ),
                          validator: (value) {
                            if (value == null ||
                                value.replaceAll('-', '').length < 11) {
                              return '11-digit number required';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // Section 2: Dynamic Multi-Stop Builder
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '2. Pickup Stops & Timings',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Chip(
                        backgroundColor: AppTheme.accentTeal.withValues(
                          alpha: 0.15,
                        ),
                        label: Text(
                          '${_addedStops.length} Stops Added',
                          style: const TextStyle(
                            color: AppTheme.accentTeal,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Stop Input Box
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _stopNameController,
                          decoration: const InputDecoration(
                            labelText: 'Pickup Stop Name (e.g., Jahaz Chowk)',
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _stopTimeController,
                                decoration: const InputDecoration(
                                  labelText: 'Time (e.g., 07:20 AM)',
                                  prefixIcon: Icon(Icons.access_time),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _stopDistanceController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Dist. to Campus (km)',
                                  prefixIcon: Icon(Icons.straighten),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.primaryNavy,
                            side: const BorderSide(
                              color: AppTheme.primaryNavy,
                              width: 1.5,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: _addStopToList,
                          icon: const Icon(
                            Icons.add_location_alt,
                            color: AppTheme.accentTeal,
                          ),
                          label: const Text(
                            'Add Stop to Route',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Preview of Added Stops
                  if (_addedStops.isNotEmpty)
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _addedStops.length,
                      itemBuilder: (context, index) {
                        final stop = _addedStops[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppTheme.primaryNavy,
                              radius: 14,
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  color: AppTheme.accentAmber,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            title: Text(
                              stop.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              'Arrival: ${stop.arrivalTime} • ${stop.distanceFromCampusKm} km from campus',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: IconButton(
                              tooltip: 'Remove Stop',
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppTheme.errorRose,
                              ),
                              onPressed: () => _removeStop(index),
                            ),
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 24),

                  // Final Submit Button
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryNavy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _submitForm,
                    icon: const Icon(
                      Icons.check_circle_outline,
                      color: AppTheme.accentAmber,
                    ),
                    label: const Text(
                      'Save & Publish Route',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
