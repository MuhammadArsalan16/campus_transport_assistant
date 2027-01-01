import 'dart:convert';

class BusStop {
  final String name;
  final String arrivalTime;
  final double distanceFromCampusKm;

  BusStop({
    required this.name,
    required this.arrivalTime,
    required this.distanceFromCampusKm,
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'arrivalTime': arrivalTime,
    'distanceFromCampusKm': distanceFromCampusKm,
  };

  factory BusStop.fromMap(Map<String, dynamic> map) => BusStop(
    name: map['name']?.toString() ?? 'Unknown Stop',
    arrivalTime: map['arrivalTime']?.toString() ?? '--:--',
    distanceFromCampusKm:
        (map['distanceFromCampusKm'] as num?)?.toDouble() ?? 0.0,
  );
}

class BusRoute {
  final String id;
  final String routeNumber;
  final String routeName;
  final String busPlateNumber;
  final String driverName;
  final String driverPhone;
  final String shift;
  final String status;
  final int delayMinutes;
  final List<BusStop> stops;
  bool isFavourite;

  BusRoute({
    required this.id,
    required this.routeNumber,
    required this.routeName,
    required this.busPlateNumber,
    required this.driverName,
    required this.driverPhone,
    required this.shift,
    this.status = 'On Time',
    this.delayMinutes = 0,
    required this.stops,
    this.isFavourite = false,
  });

  Map<String, dynamic> toDbMap() {
    return {
      'id': id,
      'routeNumber': routeNumber,
      'routeName': routeName,
      'busPlateNumber': busPlateNumber,
      'driverName': driverName,
      'driverPhone': driverPhone,
      'shift': shift,
      'status': status,
      'delayMinutes': delayMinutes,
      'stopsJson': jsonEncode(stops.map((s) => s.toMap()).toList()),
      'isFavourite': isFavourite ? 1 : 0,
    };
  }

  factory BusRoute.fromDbMap(Map<String, dynamic> map) {
    final rawStops = map['stopsJson'] != null
        ? jsonDecode(map['stopsJson'] as String) as List<dynamic>
        : <dynamic>[];
    return BusRoute(
      id: map['id'].toString(),
      routeNumber: map['routeNumber']?.toString() ?? 'R-00',
      routeName: map['routeName']?.toString() ?? 'Unnamed Route',
      busPlateNumber: map['busPlateNumber']?.toString() ?? 'N/A',
      driverName: map['driverName']?.toString() ?? 'Unassigned',
      driverPhone: map['driverPhone']?.toString() ?? 'N/A',
      shift: map['shift']?.toString() ?? 'Morning',
      status: map['status']?.toString() ?? 'On Time',
      delayMinutes: (map['delayMinutes'] as num?)?.toInt() ?? 0,
      stops: rawStops
          .map((item) => BusStop.fromMap(item as Map<String, dynamic>))
          .toList(),
      isFavourite: (map['isFavourite'] ?? 0) == 1,
    );
  }
}
