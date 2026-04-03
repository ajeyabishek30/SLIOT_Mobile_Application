import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'firebase_options.dart';
import 'route_api.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initializeFirebase();
  runApp(const SmartWasteDriverApp());
}

Future<void> _initializeFirebase() async {
  try {
    if (kIsWeb) {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.web);
      debugPrint('Firebase connected (web)');
    } else {
      await Firebase.initializeApp();
      debugPrint('Firebase connected');
    }
  } on FirebaseException catch (error) {
    debugPrint('Firebase initialization failed: ${error.message}');
  } catch (error) {
    debugPrint('Firebase initialization failed: $error');
  }
}

enum BinStatus { empty, almostFull, full, collected }

enum BinIssueType { damaged, roadBlocked, notAccessible }

class RouteNotification {
  const RouteNotification({
    required this.title,
    required this.message,
    required this.time,
  });

  final String title;
  final String message;
  final DateTime time;
}

class BinStop {
  BinStop({
    required this.id,
    required this.name,
    required this.position,
    required this.status,
    this.issue,
    this.photoPath,
    this.collectedAt,
  });

  final String id;
  final String name;
  final LatLng position;
  BinStatus status;
  BinIssueType? issue;
  String? photoPath;
  DateTime? collectedAt;
}

class SmartWasteDriverApp extends StatefulWidget {
  const SmartWasteDriverApp({super.key});

  @override
  State<SmartWasteDriverApp> createState() => _SmartWasteDriverAppState();
}

class _SmartWasteDriverAppState extends State<SmartWasteDriverApp> {
  static const String defaultUsername = '@driver1';
  static const String defaultPassword = 'driver30';

  ThemeMode _themeMode = ThemeMode.light;
  bool _isLoggedIn = false;
  String _driverUsername = '';

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.light
          ? ThemeMode.dark
          : ThemeMode.light;
    });
  }

  void _login(String driverUsername) {
    setState(() {
      _isLoggedIn = true;
      _driverUsername = driverUsername;
    });
  }

  void _logout() {
    setState(() {
      _isLoggedIn = false;
      _driverUsername = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Waste Management System',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: _themeMode,
      home: _isLoggedIn
          ? DriverHomePage(
              driverUsername: _driverUsername,
              isDarkMode: _themeMode == ThemeMode.dark,
              onToggleTheme: _toggleTheme,
              onLogout: _logout,
            )
          : LoginPage(
              isDarkMode: _themeMode == ThemeMode.dark,
              onToggleTheme: _toggleTheme,
              onLogin: _login,
              defaultUsername: defaultUsername,
              defaultPassword: defaultPassword,
            ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
    required this.onLogin,
    required this.defaultUsername,
    required this.defaultPassword,
  });

  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  final ValueChanged<String> onLogin;
  final String defaultUsername;
  final String defaultPassword;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: widget.defaultUsername);
    _passwordController = TextEditingController(text: widget.defaultPassword);
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submitLogin() {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();
    if (username != widget.defaultUsername ||
        password != widget.defaultPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid username or password.')),
      );
      return;
    }
    widget.onLogin(username);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Waste Management System'),
        actions: [
          IconButton(
            onPressed: widget.onToggleTheme,
            icon: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            tooltip: widget.isDarkMode
                ? 'Switch to Light Mode'
                : 'Switch to Dark Mode',
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      'assets/images/smart_waste_logo.svg',
                      width: 110,
                      height: 110,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Driver Login',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _usernameController,
                      decoration: const InputDecoration(
                        labelText: 'Driver Username',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _submitLogin,
                        child: const Text('Login'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DriverHomePage extends StatefulWidget {
  const DriverHomePage({
    super.key,
    required this.driverUsername,
    required this.isDarkMode,
    required this.onToggleTheme,
    required this.onLogout,
  });

  final String driverUsername;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  final VoidCallback onLogout;

  @override
  State<DriverHomePage> createState() => _DriverHomePageState();
}

class _BinsSource {
  const _BinsSource({
    required this.label,
    required this.query,
    this.writableCollection,
  });

  final String label;
  final Query<Map<String, dynamic>> query;
  final CollectionReference<Map<String, dynamic>>? writableCollection;
}

class _DriverHomePageState extends State<DriverHomePage> {
  static const List<String> _candidateBinsCollections = [
    'bins',
    'bin',
    'wasteBins',
    'waste_bins',
    'garbageBins',
    'garbage_bins',
    'smartBins',
    'binStops',
  ];
  static const Set<String> _legacyHardcodedBinIds = {
    'B-01',
    'B-02',
    'B-03',
    'B-04',
    'B-05',
  };
  static const Set<String> _legacyHardcodedBinNames = {
    'Colombo Fort',
    'Pettah Market',
    'Maradana',
    'Bambalapitiya',
    'Wellawatte',
  };

  final List<BinStop> _bins = [];

  final List<RouteNotification> _notifications = [
    RouteNotification(
      title: 'New Route Assigned',
      message: 'Route CMB-2026-02 has been assigned for today.',
      time: DateTime.now(),
    ),
    RouteNotification(
      title: 'Emergency Pickup',
      message: 'Emergency pickup required at B-01 Colombo Fort.',
      time: DateTime.now(),
    ),
  ];

  final ImagePicker _imagePicker = ImagePicker();
  final MapController _mapController = MapController();
  final RouteApi _routeApi = RouteApi();
  final LatLng _depot = const LatLng(6.9271, 79.8612);
  final List<BinStop> _fallbackBins = [
    BinStop(
      id: 'B-01',
      name: 'Colombo Fort',
      position: const LatLng(6.9347, 79.8428),
      status: BinStatus.full,
    ),
    BinStop(
      id: 'B-02',
      name: 'Pettah Market',
      position: const LatLng(6.9340, 79.8530),
      status: BinStatus.almostFull,
    ),
    BinStop(
      id: 'B-03',
      name: 'Maradana',
      position: const LatLng(6.9285, 79.8636),
      status: BinStatus.empty,
    ),
  ];
  Query<Map<String, dynamic>>? _binsQuery;
  CollectionReference<Map<String, dynamic>>? _writableBinsCollection;
  String _activeBinsSource = 'bins';
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _binsSubscription;
  bool _isBinsLoading = true;
  String? _binsSyncMessage;
  bool _usingOfflineBins = false;
  bool _isRouteLoading = false;
  String? _optimizedRouteMessage;
  List<LatLng> _optimizedRoutePoints = [];
  bool _isMapReady = false;

  LatLng? _truckLocation;
  int _tabIndex = 0;

  List<BinStop> get _pendingBins => _bins
      .where(
        (b) => b.status == BinStatus.full || b.status == BinStatus.almostFull,
      )
      .toList();

  BinStop? get _nextBin => _pendingBins.isEmpty ? null : _pendingBins.first;

  @override
  void initState() {
    super.initState();
    _initializeBinsSync();
  }

  @override
  void dispose() {
    _binsSubscription?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _initializeBinsSync() async {
    try {
      final firestore = FirebaseFirestore.instance;
      final bestSource = await _findBestBinsSource(firestore);
      _activeBinsSource = bestSource.label;
      _binsQuery = bestSource.query;
      _writableBinsCollection = bestSource.writableCollection;

      await _cleanupLegacyHardcodedBins();

      final snapshot = await _binsQuery!.get();
      final parsed = _binsFromSnapshot(snapshot.docs);
      debugPrint(
        'Firestore bins source: $_activeBinsSource, docs: ${parsed.length}',
      );
      if (!mounted) return;
      setState(() {
        _bins
          ..clear()
          ..addAll(parsed);
        _isBinsLoading = false;
        _usingOfflineBins = false;
        _binsSyncMessage = parsed.isEmpty
            ? 'No bin documents found in Firestore source $_activeBinsSource.'
            : 'Live source: $_activeBinsSource';
      });

      _binsSubscription = _binsQuery!.snapshots().listen((event) {
        final loadedBins = _binsFromSnapshot(event.docs);
        if (!mounted) return;
        setState(() {
          _bins
            ..clear()
            ..addAll(loadedBins);
          _isBinsLoading = false;
          _usingOfflineBins = false;
          _binsSyncMessage = loadedBins.isEmpty
              ? 'No bin documents found in Firestore source $_activeBinsSource.'
              : 'Live source: $_activeBinsSource';
        });
      });

      unawaited(_loadOptimizedRoute());
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _bins.clear();
        _bins.addAll(_fallbackBins);
        _isBinsLoading = false;
        _usingOfflineBins = true;
        _binsSyncMessage = null;
      });
      unawaited(_loadOptimizedRoute());
    }
  }

  Future<_BinsSource> _findBestBinsSource(FirebaseFirestore firestore) async {
    final sources = <_BinsSource>[];

    for (final collectionName in _candidateBinsCollections) {
      final collection = firestore.collection(collectionName);
      sources.add(
        _BinsSource(
          label: 'collection:$collectionName',
          query: collection,
          writableCollection: collection,
        ),
      );
      sources.add(
        _BinsSource(
          label: 'collectionGroup:$collectionName',
          query: firestore.collectionGroup(collectionName),
        ),
      );
    }

    _BinsSource bestSource = sources.first;
    int bestCount = -1;

    for (final source in sources) {
      final snapshot = await source.query.limit(200).get();
      final count = _binsFromSnapshot(snapshot.docs).length;
      debugPrint('Firestore candidate ${source.label} -> $count docs');
      if (count > bestCount) {
        bestCount = count;
        bestSource = source;
      }
    }

    return bestSource;
  }

  Future<void> _cleanupLegacyHardcodedBins() async {
    final collection = _writableBinsCollection;
    if (collection == null) return;

    final snapshot = await collection.get();
    final batch = FirebaseFirestore.instance.batch();
    var deleteCount = 0;

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final id = doc.id;
      final name = data['name']?.toString();

      final isLegacyById = _legacyHardcodedBinIds.contains(id);
      final isLegacyByName =
          name != null && _legacyHardcodedBinNames.contains(name);

      if (isLegacyById || isLegacyByName) {
        batch.delete(doc.reference);
        deleteCount++;
      }
    }

    if (deleteCount > 0) {
      await batch.commit();
      debugPrint('Removed $deleteCount legacy hardcoded bins from Firestore.');
    }
  }

  List<BinStop> _binsFromSnapshot(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final bins = <BinStop>[];

    for (final doc in docs) {
      final mapped = _binFromMap(doc.id, doc.data());
      if (_isLegacyHardcodedBin(mapped.id, mapped.name)) {
        continue;
      }
      bins.add(mapped);
    }

    bins.sort((a, b) => a.id.compareTo(b.id));
    return bins;
  }

  BinStop _binFromMap(String fallbackId, Map<dynamic, dynamic> map) {
    final statusRaw = map['status']?.toString();
    final fillLevelRaw =
        map['fillLevel'] ?? map['filllevel'] ?? map['fill_level'];
    final issueRaw = map['issue']?.toString();
    final locationRaw = map['location'];
    final locationMap = locationRaw is Map
        ? Map<dynamic, dynamic>.from(locationRaw)
        : null;
    final locationGeoPoint = locationRaw is GeoPoint ? locationRaw : null;
    final geoPoint = map['geoPoint'] is GeoPoint
        ? map['geoPoint'] as GeoPoint
        : null;
    final lat =
        (map['lat'] as num?)?.toDouble() ??
        (map['latitude'] as num?)?.toDouble() ??
        (locationMap?['lat'] as num?)?.toDouble() ??
        (locationMap?['latitude'] as num?)?.toDouble() ??
        locationGeoPoint?.latitude ??
        geoPoint?.latitude ??
        0;
    final lng =
        (map['lng'] as num?)?.toDouble() ??
        (map['lon'] as num?)?.toDouble() ??
        (map['longitude'] as num?)?.toDouble() ??
        (locationMap?['lng'] as num?)?.toDouble() ??
        (locationMap?['lon'] as num?)?.toDouble() ??
        (locationMap?['longitude'] as num?)?.toDouble() ??
        locationGeoPoint?.longitude ??
        geoPoint?.longitude ??
        0;

    return BinStop(
      id: map['id']?.toString() ?? fallbackId,
      name: map['name']?.toString() ?? fallbackId,
      position: LatLng(lat, lng),
      status: _parseStatus(statusRaw, fillLevelRaw),
      issue: issueRaw == null ? null : _parseIssue(issueRaw),
      photoPath: map['photoPath']?.toString(),
      collectedAt: map['collectedAt'] == null
          ? null
          : DateTime.tryParse(map['collectedAt'].toString()),
    );
  }

  bool _isLegacyHardcodedBin(String id, String name) {
    return _legacyHardcodedBinIds.contains(id) ||
        _legacyHardcodedBinNames.contains(name);
  }

  BinStatus _parseStatus(String? raw, dynamic fillLevelRaw) {
    final normalized =
        raw?.trim().toLowerCase().replaceAll(' ', '').replaceAll('_', '') ?? '';
    switch (normalized) {
      case 'critical':
      case 'overflow':
      case 'full':
        return BinStatus.full;
      case 'almostfull':
      case 'nearfull':
      case 'warning':
        return BinStatus.almostFull;
      case 'collected':
      case 'done':
        return BinStatus.collected;
      case 'empty':
        return BinStatus.empty;
      default:
        return _statusFromFillLevel(fillLevelRaw);
    }
  }

  BinStatus _statusFromFillLevel(dynamic raw) {
    final fillLevel = raw is num
        ? raw.toDouble()
        : double.tryParse(raw?.toString() ?? '');
    if (fillLevel == null) {
      return BinStatus.empty;
    }
    if (fillLevel >= 90) {
      return BinStatus.full;
    }
    if (fillLevel >= 70) {
      return BinStatus.almostFull;
    }
    return BinStatus.empty;
  }

  BinIssueType _parseIssue(String raw) {
    final normalized = raw
        .trim()
        .toLowerCase()
        .replaceAll(' ', '')
        .replaceAll('_', '');
    switch (normalized) {
      case 'damaged':
      case 'bindamaged':
        return BinIssueType.damaged;
      case 'roadblocked':
      case 'blocked':
        return BinIssueType.roadBlocked;
      default:
        return BinIssueType.notAccessible;
    }
  }

  Map<String, dynamic> _binToMap(BinStop bin) {
    return {
      'id': bin.id,
      'name': bin.name,
      'location': {'lat': bin.position.latitude, 'lng': bin.position.longitude},
      'lat': bin.position.latitude,
      'lng': bin.position.longitude,
      'status': bin.status.name,
      'issue': bin.issue?.name,
      'photoPath': bin.photoPath,
      'collectedAt': bin.collectedAt?.toIso8601String(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Future<void> _saveBin(BinStop bin) async {
    final binsCollection = _writableBinsCollection;
    if (binsCollection == null) return;
    try {
      await binsCollection
          .doc(bin.id)
          .set(_binToMap(bin), SetOptions(merge: true));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to save bin update to Cloud Firestore source $_activeBinsSource.',
          ),
        ),
      );
    }
  }

  Future<void> _openNavigationToNextBin() async {
    final next = _nextBin;
    if (next == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No pending bins for navigation.')),
      );
      return;
    }

    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${next.position.latitude},${next.position.longitude}',
    );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open Google Maps.')),
    );
  }

  Future<void> _updateGpsLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enable location service to track truck GPS.'),
        ),
      );
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location permission denied.')),
      );
      return;
    }

    final position = await Geolocator.getCurrentPosition();
    setState(() {
      _truckLocation = LatLng(position.latitude, position.longitude);
    });
  }

  Future<void> _loadOptimizedRoute({bool refreshFirst = false}) async {
    setState(() {
      _isRouteLoading = true;
      _optimizedRouteMessage = null;
    });

    try {
      if (_usingOfflineBins) {
        final waypoints = _buildLocalOptimizedWaypoints();
        if (waypoints.length < 2) {
          throw Exception('Not enough bin points to draw a route.');
        }

        final roadPoints = await _fetchRoadRoute(waypoints);
        if (!mounted) return;
        setState(() {
          _optimizedRoutePoints = roadPoints;
          _optimizedRouteMessage =
              'Offline optimized path loaded (${roadPoints.length} points following roads).';
        });
        _fitMapToOptimizedRoute();
        return;
      }

      if (refreshFirst) {
        await _routeApi.refreshOptimizedRoute();
      }

      Map<String, dynamic> latest;
      try {
        latest = await _routeApi.getLatestRoute();
      } on NoRouteYetException {
        if (refreshFirst) {
          rethrow;
        }
        await _routeApi.refreshOptimizedRoute();
        latest = await _routeApi.getLatestRoute();
      }

      final mapLink = latest['google_maps_link']?.toString();
      if (mapLink == null || mapLink.isEmpty) {
        throw Exception('No google_maps_link in response.');
      }

      final routeUri = Uri.parse(mapLink);

      final waypoints = _parseGoogleMapsRoutePoints(routeUri);
      if (waypoints.length < 2) {
        throw Exception('Optimized route does not contain enough points.');
      }

      // Fetch actual road routing from OSRM
      final roadPoints = await _fetchRoadRoute(waypoints);

      if (!mounted) return;
      setState(() {
        _optimizedRoutePoints = roadPoints;
        _optimizedRouteMessage =
            'Optimized path loaded (${roadPoints.length} points following roads).';
      });
      _fitMapToOptimizedRoute();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _optimizedRouteMessage = _optimizedRoutePoints.length >= 2
            ? 'Could not refresh path. Showing last loaded route.'
            : 'Failed to load optimized path: $error';
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _isRouteLoading = false;
      });
    }
  }

  List<LatLng> _buildLocalOptimizedWaypoints() {
    final start = _truckLocation ?? _depot;
    final remaining = _pendingBins
        .map((b) => b.position)
        .toList(growable: true);
    final ordered = <LatLng>[start];
    final distance = const Distance();

    var current = start;
    while (remaining.isNotEmpty) {
      remaining.sort(
        (a, b) => distance
            .as(LengthUnit.Meter, current, a)
            .compareTo(distance.as(LengthUnit.Meter, current, b)),
      );
      final next = remaining.removeAt(0);
      ordered.add(next);
      current = next;
    }

    return ordered;
  }

  Future<List<LatLng>> _fetchRoadRoute(List<LatLng> waypoints) async {
    if (waypoints.length < 2) return waypoints;

    final cleanedWaypoints = <LatLng>[];
    for (final point in waypoints) {
      final isDuplicate =
          cleanedWaypoints.isNotEmpty &&
          cleanedWaypoints.last.latitude == point.latitude &&
          cleanedWaypoints.last.longitude == point.longitude;
      if (!isDuplicate) {
        cleanedWaypoints.add(point);
      }
    }

    if (cleanedWaypoints.length < 2) {
      return cleanedWaypoints;
    }

    try {
      final coordinates = cleanedWaypoints
          .map((p) => '${p.longitude},${p.latitude}')
          .join(';');
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/$coordinates?overview=full&geometries=geojson&steps=false&continue_straight=true',
      );

      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final routes = data['routes'] as List<dynamic>?;
        if (routes != null && routes.isNotEmpty) {
          final route = routes.first as Map<String, dynamic>;
          final geometry = route['geometry'] as Map<String, dynamic>?;
          final coords = geometry?['coordinates'] as List<dynamic>?;

          if (coords != null && coords.length >= 2) {
            return coords
                .map((coord) {
                  final pair = coord as List<dynamic>;
                  final lng = (pair[0] as num).toDouble();
                  final lat = (pair[1] as num).toDouble();
                  return LatLng(lat, lng);
                })
                .toList(growable: false);
          }
        }
      }
    } catch (e) {
      debugPrint('OSRM full-route error: $e');
    }

    return _fetchRoadRouteBySegments(cleanedWaypoints);
  }

  Future<List<LatLng>> _fetchRoadRouteBySegments(List<LatLng> waypoints) async {
    if (waypoints.length < 2) return waypoints;

    final allRoutePoints = <LatLng>[];

    // Fallback: fetch route between each pair when full route is unavailable.
    for (int i = 0; i < waypoints.length - 1; i++) {
      final start = waypoints[i];
      final end = waypoints[i + 1];

      try {
        final coordinates =
            '${start.longitude},${start.latitude};${end.longitude},${end.latitude}';
        final url = Uri.parse(
          'https://router.project-osrm.org/route/v1/driving/$coordinates?overview=full&geometries=geojson',
        );

        final response = await http.get(url);
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          final routes = data['routes'] as List<dynamic>?;
          if (routes != null && routes.isNotEmpty) {
            final route = routes[0] as Map<String, dynamic>;
            final geometry = route['geometry'] as Map<String, dynamic>?;
            final coords = geometry?['coordinates'] as List<dynamic>?;

            if (coords != null) {
              // Skip first point if not the first segment to avoid duplicates.
              final startIdx = i == 0 ? 0 : 1;
              for (int j = startIdx; j < coords.length; j++) {
                final coord = coords[j] as List<dynamic>;
                // OSRM returns [longitude, latitude].
                allRoutePoints.add(
                  LatLng(
                    (coord[1] as num).toDouble(),
                    (coord[0] as num).toDouble(),
                  ),
                );
              }
            }
          }
        } else {
          // If OSRM fails, fall back to straight line.
          if (i == 0) allRoutePoints.add(start);
          allRoutePoints.add(end);
        }
      } catch (e) {
        // On error, fall back to straight line.
        debugPrint('OSRM routing error: $e');
        if (i == 0) allRoutePoints.add(start);
        allRoutePoints.add(end);
      }
    }

    return allRoutePoints.isEmpty ? waypoints : allRoutePoints;
  }

  void _fitMapToOptimizedRoute() {
    if (kIsWeb) {
      return;
    }
    if (!_isMapReady || _optimizedRoutePoints.length < 2) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isMapReady || _optimizedRoutePoints.length < 2) {
        return;
      }
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: _optimizedRoutePoints,
          padding: const EdgeInsets.all(32),
          maxZoom: 16,
        ),
      );
    });
  }

  List<LatLng> _parseGoogleMapsRoutePoints(Uri routeUri) {
    final origin = _parseLatLng(routeUri.queryParameters['origin']);
    final destination = _parseLatLng(routeUri.queryParameters['destination']);
    final waypointsRaw = routeUri.queryParameters['waypoints'];

    if (origin == null || destination == null) {
      return const [];
    }

    final points = <LatLng>[origin];

    if (waypointsRaw != null && waypointsRaw.trim().isNotEmpty) {
      final waypointEntries = waypointsRaw
          .split('|')
          .where((entry) => entry.trim().isNotEmpty);
      for (final entry in waypointEntries) {
        final parsed = _parseLatLng(entry);
        if (parsed != null) {
          points.add(parsed);
        }
      }
    }

    points.add(destination);
    return points;
  }

  LatLng? _parseLatLng(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    final parts = value.split(',');
    if (parts.length != 2) {
      return null;
    }

    final lat = double.tryParse(parts[0].trim());
    final lng = double.tryParse(parts[1].trim());
    if (lat == null || lng == null) {
      return null;
    }

    return LatLng(lat, lng);
  }

  Future<void> _openOptimizedPathInMaps() async {
    try {
      await _routeApi.openOptimizedRoute();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open optimized route URL: $error')),
      );
    }
  }

  void _markCollected(BinStop bin) {
    setState(() {
      bin.status = BinStatus.collected;
      bin.collectedAt = DateTime.now();
    });
    _saveBin(bin);
  }

  Future<void> _showReportIssueSheet(BinStop bin) async {
    BinIssueType? selectedIssue = bin.issue;
    String? photoPath = bin.photoPath;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> pickPhoto() async {
              final photo = await _imagePicker.pickImage(
                source: ImageSource.camera,
              );
              if (photo == null) return;
              setModalState(() {
                photoPath = photo.path;
              });
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Report Issue - ${bin.id}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<BinIssueType>(
                    initialValue: selectedIssue,
                    decoration: const InputDecoration(
                      labelText: 'Issue Type',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: BinIssueType.damaged,
                        child: Text('Bin damaged'),
                      ),
                      DropdownMenuItem(
                        value: BinIssueType.roadBlocked,
                        child: Text('Road blocked'),
                      ),
                      DropdownMenuItem(
                        value: BinIssueType.notAccessible,
                        child: Text('Bin not accessible'),
                      ),
                    ],
                    onChanged: (value) =>
                        setModalState(() => selectedIssue = value),
                  ),
                  const SizedBox(height: 4),
                  OutlinedButton.icon(
                    onPressed: pickPhoto,
                    icon: const Icon(Icons.camera_alt),
                    label: Text(
                      photoPath == null ? 'Upload Photo' : 'Photo Added',
                    ),
                  ),
                  if (photoPath != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: FutureBuilder<Uint8List>(
                          future: XFile(photoPath!).readAsBytes(),
                          builder: (context, snapshot) {
                            if (snapshot.hasData) {
                              return Image.memory(
                                snapshot.data!,
                                width: double.infinity,
                                height: 140,
                                fit: BoxFit.cover,
                              );
                            }
                            return const SizedBox(
                              width: double.infinity,
                              height: 140,
                              child: Center(child: CircularProgressIndicator()),
                            );
                          },
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        setState(() {
                          bin.issue = selectedIssue;
                          bin.photoPath = photoPath;
                        });
                        _saveBin(bin);
                        Navigator.of(context).pop();
                      },
                      child: const Text('Save Report'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _buildRouteTab(context),
      _buildSummaryTab(context),
      _buildNotificationsTab(context),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Waste Management System'),
        actions: [
          IconButton(
            onPressed: widget.onToggleTheme,
            icon: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            tooltip: widget.isDarkMode
                ? 'Switch to Light Mode'
                : 'Switch to Dark Mode',
          ),
          IconButton(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: tabs[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.route), label: 'Route'),
          NavigationDestination(icon: Icon(Icons.summarize), label: 'Summary'),
          NavigationDestination(
            icon: Icon(Icons.notifications),
            label: 'Alerts',
          ),
        ],
      ),
    );
  }

  Widget _buildRouteTab(BuildContext context) {
    final truckPoint = _truckLocation ?? _depot;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_isBinsLoading)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 12),
                    Text('Loading bin data...'),
                  ],
                ),
              ),
            ),
          ),
        if (_binsSyncMessage != null && !_usingOfflineBins)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(_binsSyncMessage!),
              ),
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Driver Username: ${widget.driverUsername}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                const Text('Assigned Route: CMB-2026-02 (Today)'),
                if (_optimizedRouteMessage != null) ...[
                  const SizedBox(height: 4),
                  Text(_optimizedRouteMessage!),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _openNavigationToNextBin,
                      icon: const Icon(Icons.navigation),
                      label: const Text('Navigate Next Bin'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _updateGpsLocation,
                      icon: const Icon(Icons.gps_fixed),
                      label: const Text('Update Truck GPS'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _isRouteLoading
                          ? null
                          : () => _loadOptimizedRoute(refreshFirst: true),
                      icon: const Icon(Icons.sync),
                      label: Text(
                        _isRouteLoading
                            ? 'Loading Path...'
                            : 'Refresh Optimized Path',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _openOptimizedPathInMaps,
                      icon: const Icon(Icons.map),
                      label: const Text('Open Optimized URL'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 300,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: truckPoint,
                initialZoom: 12.8,
                onMapReady: () {
                  _isMapReady = true;
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.sliot_mobile',
                ),
                if (_optimizedRoutePoints.length >= 2)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: _optimizedRoutePoints,
                        strokeWidth: 9,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                      Polyline(
                        points: _optimizedRoutePoints,
                        strokeWidth: 5,
                        color: Colors.blue.shade800,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: truckPoint,
                      width: 52,
                      height: 52,
                      child: const Icon(
                        Icons.local_shipping,
                        size: 34,
                        color: Colors.indigo,
                      ),
                    ),
                    ..._bins.map(
                      (bin) => Marker(
                        point: bin.position,
                        width: 52,
                        height: 52,
                        child: Tooltip(
                          message:
                              '${bin.id} • ${bin.name} (${_statusLabel(bin.status)})',
                          child: Icon(
                            Icons.delete,
                            color: _statusColor(bin.status),
                            size: 30,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text('Bins', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (_bins.isEmpty)
          const Card(
            child: ListTile(
              title: Text('No bins found in Cloud Firestore'),
              subtitle: Text(
                'Add bin documents to your Firestore collection to display them here.',
              ),
            ),
          ),
        ..._bins.map(_buildBinTile),
      ],
    );
  }

  Widget _buildBinTile(BinStop bin) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _statusColor(bin.status),
          child: Text(bin.id.split('-').last),
        ),
        title: Text('${bin.id} • ${bin.name}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Status: ${_statusLabel(bin.status)}'),
            if (bin.issue != null) Text('Issue: ${_issueLabel(bin.issue!)}'),
            if (bin.photoPath != null) const Text('Photo: Attached'),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'collected') _markCollected(bin);
            if (value == 'issue') _showReportIssueSheet(bin);
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'collected', child: Text('Mark Collected')),
            PopupMenuItem(value: 'issue', child: Text('Report Issue')),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryTab(BuildContext context) {
    final collected = _bins
        .where((b) => b.status == BinStatus.collected)
        .length;
    final full = _bins.where((b) => b.status == BinStatus.full).length;
    final almostFull = _bins
        .where((b) => b.status == BinStatus.almostFull)
        .length;
    final empty = _bins.where((b) => b.status == BinStatus.empty).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Daily Collection Summary',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        _summaryCard('Collected', collected, Colors.green),
        _summaryCard('Pending Full', full, Colors.red),
        _summaryCard('Pending Almost Full', almostFull, Colors.orange),
        _summaryCard('Empty', empty, Colors.blueGrey),
      ],
    );
  }

  Widget _summaryCard(String title, int value, Color color) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color),
        title: Text(title),
        trailing: Text(
          '$value',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildNotificationsTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Text(
              'Notifications',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: () {
                setState(() {
                  _notifications.insert(
                    0,
                    RouteNotification(
                      title: 'New Route',
                      message: 'Alternate route suggested due to traffic.',
                      time: DateTime.now(),
                    ),
                  );
                });
              },
              icon: const Icon(Icons.add_alert),
              label: const Text('Simulate'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ..._notifications.map(
          (notice) => Card(
            child: ListTile(
              leading: const Icon(Icons.notifications_active),
              title: Text(notice.title),
              subtitle: Text(
                '${notice.message}\n${notice.time.hour.toString().padLeft(2, '0')}:${notice.time.minute.toString().padLeft(2, '0')}',
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _statusLabel(BinStatus status) {
    switch (status) {
      case BinStatus.empty:
        return 'Empty';
      case BinStatus.almostFull:
        return 'Almost Full';
      case BinStatus.full:
        return 'Full';
      case BinStatus.collected:
        return 'Collected';
    }
  }

  String _issueLabel(BinIssueType issue) {
    switch (issue) {
      case BinIssueType.damaged:
        return 'Bin damaged';
      case BinIssueType.roadBlocked:
        return 'Road blocked';
      case BinIssueType.notAccessible:
        return 'Bin not accessible';
    }
  }

  Color _statusColor(BinStatus status) {
    switch (status) {
      case BinStatus.empty:
        return Colors.blueGrey;
      case BinStatus.almostFull:
        return Colors.orange;
      case BinStatus.full:
        return Colors.red;
      case BinStatus.collected:
        return Colors.green;
    }
  }
}
