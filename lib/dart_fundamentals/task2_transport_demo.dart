import "dart:io";

// Assignment 1 - Task 2: Dart Programming Fundamentals
// Domain: Campus Transport Assistant (Namal University Mianwali)

// 7. Object-Oriented Programming: Class, Constructor, Properties, and Methods
class CampusBus {
  final String routeCode;
  final String originArea;
  final int totalSeats;
  int occupiedSeats;
  double distanceKm;
  String status;

  // Constructor
  CampusBus({
    required this.routeCode,
    required this.originArea,
    required this.totalSeats,
    required this.occupiedSeats,
    required this.distanceKm,
    this.status = 'On Time',
  });

  // Method using arithmetic and relational operators
  int getAvailableSeats() {
    return totalSeats - occupiedSeats;
  }

  // Method estimating travel time in minutes (assuming average speed 45 km/h)
  double calculateEstimatedMinutes({double averageSpeedKmh = 45.0}) {
    return (distanceKm / averageSpeedKmh) * 60;
  }

  // Method using switch statement for status alerts
  String getStatusAdvisory() {
    switch (status.toLowerCase()) {
      case 'on time':
        return 'Bus $routeCode is running on schedule.';
      case 'delayed':
        return 'Alert: Bus $routeCode is delayed due to traffic/weather.';
      case 'cancelled':
        return 'Urgent: Bus $routeCode has been cancelled for today.';
      default:
        return 'Status unknown. Contact Namal Transport Office.';
    }
  }
}

// 5. Function with parameters and return value
String checkBoardingEligibility(int availableSeats, bool hasUniversityCard) {
  // 2 & 3. Logical operators (&&), relational operators (>), and if-else
  if (availableSeats > 0 && hasUniversityCard) {
    return 'Allowed to board ($availableSeats seats left).';
  } else if (availableSeats <= 0) {
    return 'Bus is at full capacity. Please wait for the backup shuttle.';
  } else {
    return 'Denied: Valid Namal University ID card required.';
  }
}

void main() {
  stdout.writeln(
    '=== NAMAL CAMPUS TRANSPORT ASSISTANT: DART FUNDAMENTALS ===\n',
  );

  // 1. Variables and Data Types (String, int, double, bool)
  const String universityName = 'Namal University Mianwali';
  int activeBusCount = 3;
  double fuelSurchargePerKm = 12.5;
  bool isSemesterActive = true;

  stdout.writeln(
    'Institution: $universityName | Active Buses: $activeBusCount | Active: $isSemesterActive\n',
  );

  // Creating OOP Objects
  CampusBus route1 = CampusBus(
    routeCode: 'R-01',
    originArea: 'Mianwali City (Ballo Khel Road)',
    totalSeats: 45,
    occupiedSeats: 38,
    distanceKm: 32.0,
    status: 'On Time',
  );

  CampusBus route2 = CampusBus(
    routeCode: 'R-02',
    originArea: 'Kamar Mushani',
    totalSeats: 40,
    occupiedSeats: 40,
    distanceKm: 48.5,
    status: 'Delayed',
  );

  // 6. Collections: List of Objects and Map of Stop Timings
  List<CampusBus> dailyBuses = [route1, route2];

  Map<String, String> route1Schedule = {
    'Ballo Khel Road': '07:15 AM',
    'Jahaz Chowk': '07:25 AM',
    'Mianwali Bypass': '07:35 AM',
    'Namal Campus Gate': '08:15 AM',
  };

  // 4a. For Loop iterating over List of Buses
  stdout.writeln('--- Fleet Status Report (For Loop) ---');
  for (int i = 0; i < dailyBuses.length; i++) {
    CampusBus bus = dailyBuses[i];
    int freeSeats = bus.getAvailableSeats();
    double eta = bus.calculateEstimatedMinutes();
    double tripFuelCost = bus.distanceKm * fuelSurchargePerKm;

    stdout.writeln('Route ${bus.routeCode} (${bus.originArea}):');
    stdout.writeln(
      '  ETA: ${eta.toStringAsFixed(1)} mins | Est. Fuel Index: Rs. ${tripFuelCost.toStringAsFixed(0)}',
    );
    stdout.writeln('  ${bus.getStatusAdvisory()}');
    stdout.writeln(
      '  Boarding Check: ${checkBoardingEligibility(freeSeats, true)}\n',
    );
  }

  // Iterating over Map collection
  stdout.writeln('--- Route R-01 Stop Timings (Map Collection) ---');
  route1Schedule.forEach((stop, time) {
    stdout.writeln('  Stop: $stop -> Arrival: $time');
  });

  // 4b. While Loop simulating countdown timer until bus departure
  stdout.writeln('\n--- Departure Countdown Simulation (While Loop) ---');
  int minutesRemaining = 3;
  while (minutesRemaining > 0) {
    stdout.writeln('  Bus R-01 departing in $minutesRemaining minute(s)...');
    minutesRemaining--;
  }
  stdout.writeln('  Bus R-01 has departed for Namal Campus!');
}
