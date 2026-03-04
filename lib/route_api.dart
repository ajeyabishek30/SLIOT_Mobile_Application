import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

const String baseUrl = 'http://10.10.28.137:8000';

class NoRouteYetException implements Exception {
  const NoRouteYetException();

  @override
  String toString() => 'No route yet. Refresh first.';
}

class RouteApi {
  static const String baseUrl = 'http://10.10.28.137:8000';

  Future<Map<String, dynamic>> refreshOptimizedRoute() async {
    final res = await http.post(
      Uri.parse('$baseUrl/optimize-route'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({}),
    );
    if (res.statusCode != 200) {
      throw Exception('Refresh failed: ${res.statusCode} ${res.body}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getLatestRoute() async {
    final res = await http.get(Uri.parse('$baseUrl/driver-route/latest'));
    if (res.statusCode == 404) {
      throw const NoRouteYetException();
    }
    if (res.statusCode != 200) {
      throw Exception('Latest route failed: ${res.statusCode} ${res.body}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<void> openOptimizedRoute() async {
    final latest = await getLatestRoute();
    final mapLink = latest['google_maps_link'] as String?;
    if (mapLink == null || mapLink.isEmpty) {
      throw Exception('No google_maps_link in response');
    }

    final ok = await launchUrl(
      Uri.parse(mapLink),
      mode: LaunchMode.externalApplication,
    );
    if (!ok) throw Exception('Could not open map link');
  }
}
