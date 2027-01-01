import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/travel_advisory.dart';

class ApiException implements Exception {
  final String message;
  final String errorType; // 'Network', 'Timeout', 'Server', 'Parsing'
  ApiException(this.message, this.errorType);

  @override
  String toString() => '[$errorType Error] $message';
}

class ApiService {
  static final weatherUri = Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': '32.5741',
    'longitude': '71.5264',
    'current_weather': 'true',
    'timezone': 'Asia/Karachi',
  });
  static bool retryable(int status) =>
      const {500, 502, 503, 504}.contains(status);

  static TravelAdvisory parse(String body) {
    final json = jsonDecode(body);
    if (json is! Map<String, dynamic>) throw const FormatException();
    final current = json['current_weather'];
    if (current is! Map ||
        current['temperature'] is! num ||
        current['windspeed'] is! num ||
        current['weathercode'] is! int ||
        current['time'] is! String ||
        DateTime.tryParse(current['time']) == null) {
      throw const FormatException();
    }
    return TravelAdvisory.fromOpenMeteoJson(json);
  }

  Future<TravelAdvisory> fetchCampusRoadAdvisory() async {
    for (var attempt = 0; ; attempt++) {
      final client = http.Client();
      try {
        final response = await client
            .get(weatherUri, headers: {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 8));
        if (response.statusCode == 200) return parse(response.body);
        if (attempt > 0 || !retryable(response.statusCode)) {
          throw ApiException(
            'Weather unavailable (HTTP ${response.statusCode}). Try later.',
            'Server',
          );
        }
      } on TimeoutException {
        if (attempt > 0) {
          throw ApiException(
            'Weather request timed out. Try again.',
            'Timeout',
          );
        }
      } on http.ClientException {
        if (attempt > 0) {
          throw ApiException(
            'Check the connection or open saved advisories.',
            'Network',
          );
        }
      } on FormatException {
        throw ApiException(
          'Incomplete weather data. Try again later.',
          'Parsing',
        );
      } finally {
        client.close();
      }
      await Future<void>.delayed(const Duration(milliseconds: 750));
    }
  }
}
