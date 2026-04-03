import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class NoRouteYetException implements Exception {
  const NoRouteYetException();

  @override
  String toString() => 'No route yet. Refresh first.';
}

class RouteApi {
  static const String _defaultBaseUrl = 'http://10.10.28.137:8000';
  static const String _envBaseUrl = String.fromEnvironment(
    'ROUTE_API_BASE_URL',
    defaultValue: '',
  );

  Uri? _resolvedBaseUri;

  List<Uri> get _candidateBaseUris {
    final candidates = <String>[
      if (_envBaseUrl.isNotEmpty) _envBaseUrl,
      _defaultBaseUrl,
      'http://10.0.2.2:8000',
      'http://localhost:8000',
      'http://127.0.0.1:8000',
    ];

    final seen = <String>{};
    return candidates
        .where((candidate) => seen.add(candidate))
        .map(Uri.parse)
        .toList(growable: false);
  }

  Future<Uri> _resolveBaseUri() async {
    final cached = _resolvedBaseUri;
    if (cached != null) {
      return cached;
    }

    for (final candidate in _candidateBaseUris) {
      try {
        final response = await http
            .get(Uri.parse('${candidate.toString()}/driver-route/latest'))
            .timeout(const Duration(seconds: 4));
        if (response.statusCode == 200 || response.statusCode == 404) {
          _resolvedBaseUri = candidate;
          return candidate;
        }
      } on TimeoutException {
        continue;
      } catch (_) {
        continue;
      }
    }

    throw Exception(
      'Could not reach the route backend. Set ROUTE_API_BASE_URL to your server.',
    );
  }

  Future<Map<String, dynamic>> refreshOptimizedRoute() async {
    final baseUri = await _resolveBaseUri();
    final res = await http.post(
      Uri.parse('${baseUri.toString()}/optimize-route'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({}),
    );
    if (res.statusCode != 200) {
      throw Exception('Refresh failed: ${res.statusCode} ${res.body}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getLatestRoute() async {
    final baseUri = await _resolveBaseUri();
    final res = await http.get(
      Uri.parse('${baseUri.toString()}/driver-route/latest'),
    );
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
