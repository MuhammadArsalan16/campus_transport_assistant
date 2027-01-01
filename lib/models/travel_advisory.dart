class TravelAdvisory {
  final String id;
  final String location;
  final double temperatureC;
  final double windSpeedKmh;
  final int weatherCode;
  final String conditionSummary;
  final String routeImpactNote;
  final String fetchedAt;

  TravelAdvisory({
    required this.id,
    required this.location,
    required this.temperatureC,
    required this.windSpeedKmh,
    required this.weatherCode,
    required this.conditionSummary,
    required this.routeImpactNote,
    required this.fetchedAt,
  });

  // Safe JSON parsing from Open-Meteo API response (Task 2)
  factory TravelAdvisory.fromOpenMeteoJson(Map<String, dynamic> json) {
    final current = (json['current_weather'] as Map<String, dynamic>?) ?? {};
    final temp = (current['temperature'] as num?)?.toDouble() ?? 0.0;
    final wind = (current['windspeed'] as num?)?.toDouble() ?? 0.0;
    final code = (current['weathercode'] as num?)?.toInt() ?? 0;
    final rawTime =
        current['time']?.toString() ?? DateTime.now().toIso8601String();

    final summary = _interpretWeatherCode(code);
    final impact = _buildRouteImpact(code, wind);

    return TravelAdvisory(
      id: 'adv_${rawTime.replaceAll(RegExp(r'[^0-9]'), '')}',
      location: 'Namal Campus / Mianwali',
      temperatureC: temp,
      windSpeedKmh: wind,
      weatherCode: code,
      conditionSummary: summary,
      routeImpactNote: impact,
      fetchedAt: rawTime,
    );
  }

  static String _interpretWeatherCode(int code) {
    if (code == 0) return 'Clear Sky';
    if (code <= 3) return 'Partly Cloudy';
    if (code == 45 || code == 48) return 'Dense Fog Advisory';
    if (code >= 51 && code <= 67) return 'Light to Moderate Rain';
    if (code >= 80 && code <= 99) return 'Heavy Rain / Thunderstorm';
    return 'Moderate Conditions';
  }

  static String _buildRouteImpact(int code, double wind) {
    if (code == 45 || code == 48) {
      return 'Low visibility on Mianwali-Talagang Rd. Buses may run 10-15 mins slower.';
    }
    if (code >= 61 || wind > 35) {
      return 'Wet road / gusty wind conditions. Arrive at pickup stops 5 mins early.';
    }
    return 'Normal road visibility. All campus buses expected on schedule.';
  }

  Map<String, dynamic> toDbMap() => {
    'id': id,
    'location': location,
    'temperatureC': temperatureC,
    'windSpeedKmh': windSpeedKmh,
    'weatherCode': weatherCode,
    'conditionSummary': conditionSummary,
    'routeImpactNote': routeImpactNote,
    'fetchedAt': fetchedAt,
  };

  factory TravelAdvisory.fromDbMap(Map<String, dynamic> map) => TravelAdvisory(
    id: map['id'].toString(),
    location: map['location']?.toString() ?? 'Mianwali',
    temperatureC: (map['temperatureC'] as num?)?.toDouble() ?? 0.0,
    windSpeedKmh: (map['windSpeedKmh'] as num?)?.toDouble() ?? 0.0,
    weatherCode: (map['weatherCode'] as num?)?.toInt() ?? 0,
    conditionSummary: map['conditionSummary']?.toString() ?? 'N/A',
    routeImpactNote: map['routeImpactNote']?.toString() ?? '',
    fetchedAt: map['fetchedAt']?.toString() ?? '',
  );
}
