import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/bus_route.dart';
import '../providers/transport_provider.dart';
import '../theme/app_theme.dart';

class EditRouteScreen extends StatefulWidget {
  final BusRoute route;

  const EditRouteScreen({super.key, required this.route});

  @override
  State<EditRouteScreen> createState() => _EditRouteScreenState();
}

class _EditRouteScreenState extends State<EditRouteScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _routeNumController;
  late TextEditingController _routeNameController;
  late TextEditingController _plateController;
  late TextEditingController _driverNameController;
  late TextEditingController _driverPhoneController;
  late TextEditingController _delayController;

  late String _selectedShift;
  late String _selectedStatus;
  late List<BusStop> _stops;

  @override
  void initState() {
    super.initState();
    _routeNumController = TextEditingController(text: widget.route.routeNumber);
    _routeNameController = TextEditingController(text: widget.route.routeName);
    _plateController = TextEditingController(text: widget.route.busPlateNumber);
    _driverNameController = TextEditingController(
      text: widget.route.driverName,
    );
    _driverPhoneController = TextEditingController(
      text: widget.route.driverPhone,
    );
    _delayController = TextEditingController(
      text: widget.route.delayMinutes.toString(),
    );
    _selectedShift = widget.route.shift;
    _selectedStatus = widget.route.status;
    _stops = List<BusStop>.from(widget.route.stops);
  }

  @override
  void dispose() {
    _routeNumController.dispose();
    _routeNameController.dispose();
    _plateController.dispose();
    _driverNameController.dispose();
    _driverPhoneController.dispose();
    _delayController.dispose();
    super.dispose();
  }

  Future<void> _editStop([int? index]) async {
    final old = index == null ? null : _stops[index];
    var name = old?.name ?? '';
    var time = old?.arrivalTime ?? '';
    double? distance = old?.distanceFromCampusKm;
    final key = GlobalKey<FormState>();
    final stop = await showDialog<BusStop>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(old == null ? 'Add stop' : 'Edit stop'),
        content: SingleChildScrollView(
          child: Form(
            key: key,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: name,
                  decoration: const InputDecoration(labelText: 'Stop name'),
                  onChanged: (v) => name = v.trim(),
                  validator: (_) => name.isEmpty ? 'Enter a name' : null,
                ),
                TextFormField(
                  initialValue: time,
                  decoration: const InputDecoration(labelText: 'Arrival time'),
                  onChanged: (v) => time = v.trim(),
                  validator: (_) => time.isEmpty ? 'Enter a time' : null,
                ),
                TextFormField(
                  initialValue: distance?.toString(),
                  decoration: const InputDecoration(
                    labelText: 'Distance from campus (km)',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (v) => distance = double.tryParse(v),
                  validator: (_) =>
                      distance == null || !distance!.isFinite || distance! < 0
                      ? 'Enter a valid distance'
                      : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) {
                Navigator.pop(
                  ctx,
                  BusStop(
                    name: name,
                    arrivalTime: time,
                    distanceFromCampusKm: distance!,
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (!mounted || stop == null) return;
    setState(() {
      if (index == null) {
        _stops.add(stop);
      } else {
        _stops[index] = stop;
      }
    });
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    final updated = BusRoute(
      id: widget.route.id,
      routeNumber: _routeNumController.text.trim().toUpperCase(),
      routeName: _routeNameController.text.trim(),
      busPlateNumber: _plateController.text.trim().toUpperCase(),
      driverName: _driverNameController.text.trim(),
      driverPhone: _driverPhoneController.text.trim(),
      shift: _selectedShift,
      status: _selectedStatus,
      delayMinutes: _selectedStatus == 'Delayed'
          ? (int.tryParse(_delayController.text.trim()) ?? 10)
          : 0,
      stops: _stops,
      isFavourite: widget.route.isFavourite,
    );

    final success = await context.read<TransportProvider>().updateRoute(
      updated,
    );

    if (!mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTheme.errorRose,
          content: Text('Could not update route. Check access and retry.'),
        ),
      );
      Navigator.pop(context);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.successEmerald,
        content: Text('Route ${updated.routeNumber} updated!'),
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
      appBar: AppBar(title: Text('Edit ${widget.route.routeNumber}')),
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
                  TextFormField(
                    controller: _routeNumController,
                    decoration: const InputDecoration(
                      labelText: 'Route Code',
                      prefixIcon: Icon(Icons.tag),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _routeNameController,
                    decoration: const InputDecoration(
                      labelText: 'Route Name / Area',
                      prefixIcon: Icon(Icons.route),
                    ),
                    validator: (v) => (v == null || v.trim().length < 5)
                        ? 'Min 5 characters'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _plateController,
                    decoration: const InputDecoration(
                      labelText: 'Bus Plate Number',
                      prefixIcon: Icon(Icons.directions_bus),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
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
                          validator: (v) => (v == null || v.trim().length < 3)
                              ? 'Required'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _driverPhoneController,
                          decoration: const InputDecoration(
                            labelText: 'Driver Phone',
                            prefixIcon: Icon(Icons.phone),
                          ),
                          validator: (v) =>
                              (v == null || v.replaceAll('-', '').length < 11)
                              ? '11 digits required'
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedShift,
                          decoration: const InputDecoration(labelText: 'Shift'),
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
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedShift = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedStatus,
                          decoration: const InputDecoration(
                            labelText: 'Status',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'On Time',
                              child: Text('On Time'),
                            ),
                            DropdownMenuItem(
                              value: 'Delayed',
                              child: Text('Delayed'),
                            ),
                            DropdownMenuItem(
                              value: 'Cancelled',
                              child: Text('Cancelled'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedStatus = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  if (_selectedStatus == 'Delayed') ...[
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _delayController,
                      validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0
                          ? 'Enter positive minutes'
                          : null,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Delay Duration (Minutes)',
                        prefixIcon: Icon(Icons.timer),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  for (var i = 0; i < _stops.length; i++)
                    ListTile(
                      title: Text(_stops[i].name),
                      subtitle: Text(_stops[i].arrivalTime),
                      leading: IconButton(
                        tooltip: 'Edit stop',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _editStop(i),
                      ),
                      trailing: IconButton(
                        tooltip: 'Remove stop',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: _stops.length <= 2
                            ? null
                            : () => setState(() => _stops.removeAt(i)),
                      ),
                    ),
                  TextButton.icon(
                    onPressed: () => _editStop(),
                    icon: const Icon(Icons.add),
                    label: const Text('Add stop'),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryNavy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _saveChanges,
                    icon: const Icon(Icons.save, color: AppTheme.accentAmber),
                    label: const Text(
                      'Update Route in Database',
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
