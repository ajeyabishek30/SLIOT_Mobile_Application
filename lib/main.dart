import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'firebase_options.dart';

const String _firebaseProjectId = 'smart-waste-management-s-87aa6';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initializeFirebase();
  runApp(const SmartWasteDriverApp());
}

Future<void> _initializeFirebase() async {
  try {
    if (kIsWeb) {
      final app = await Firebase.initializeApp(options: DefaultFirebaseOptions.web);
      FirebaseDatabase.instanceFor(
        app: app,
        databaseURL: 'https://$_firebaseProjectId-default-rtdb.firebaseio.com',
      );
      debugPrint('Firebase connected for project $_firebaseProjectId (web)');
      return;
    }

    final app = await Firebase.initializeApp();
    if (defaultTargetPlatform == TargetPlatform.linux) {
      debugPrint(
        'Linux desktop run detected: Firebase Realtime Database is not configured for Linux in this app.',
      );
      debugPrint('Use Android/iOS device, or run on Chrome with web Firebase options.');
      return;
    }

    FirebaseDatabase.instanceFor(
      app: app,
      databaseURL: 'https://$_firebaseProjectId-default-rtdb.firebaseio.com',
    );
    debugPrint('Firebase connected for project $_firebaseProjectId');
  } on FirebaseException catch (error) {
    debugPrint('Firebase initialization failed: ${error.message}');
    debugPrint('Add platform Firebase config files (google-services.json / GoogleService-Info.plist).');
  } catch (error) {
    debugPrint('Firebase initialization failed: $error');
  }
}

enum BinStatus { empty, almostFull, full, collected }

enum BinIssueType { damaged, roadBlocked, notAccessible }

class RouteNotification {
  const RouteNotification({required this.title, required this.message, required this.time});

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
      _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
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
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green, brightness: Brightness.dark),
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
    if (username != widget.defaultUsername || password != widget.defaultPassword) {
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
            tooltip: widget.isDarkMode ? 'Switch to Light Mode' : 'Switch to Dark Mode',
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
                    SvgPicture.asset('assets/images/smart_waste_logo.svg', width: 110, height: 110),
                    const SizedBox(height: 16),
                    Text('Driver Login', style: Theme.of(context).textTheme.titleLarge),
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

class _DriverHomePageState extends State<DriverHomePage> {
  final List<BinStop> _bins = [
    BinStop(id: 'B-01', name: 'Colombo Fort', position: const LatLng(6.9344, 79.8428), status: BinStatus.full),
    BinStop(
      id: 'B-02',
      name: 'Pettah Market',
      position: const LatLng(6.9398, 79.8529),
      status: BinStatus.almostFull,
    ),
    BinStop(id: 'B-03', name: 'Maradana', position: const LatLng(6.9271, 79.8649), status: BinStatus.empty),
    BinStop(
      id: 'B-04',
      name: 'Bambalapitiya',
      position: const LatLng(6.8939, 79.8553),
      status: BinStatus.almostFull,
    ),
    BinStop(id: 'B-05', name: 'Wellawatte', position: const LatLng(6.8741, 79.8604), status: BinStatus.full),
  ];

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
  final LatLng _depot = const LatLng(6.9271, 79.8612);

  LatLng? _truckLocation;
  int _tabIndex = 0;

  List<BinStop> get _pendingBins =>
      _bins.where((b) => b.status == BinStatus.full || b.status == BinStatus.almostFull).toList();

  BinStop? get _nextBin => _pendingBins.isEmpty ? null : _pendingBins.first;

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
        const SnackBar(content: Text('Enable location service to track truck GPS.')),
      );
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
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

  void _markCollected(BinStop bin) {
    setState(() {
      bin.status = BinStatus.collected;
      bin.collectedAt = DateTime.now();
    });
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
              final photo = await _imagePicker.pickImage(source: ImageSource.camera);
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
                  Text('Report Issue - ${bin.id}', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<BinIssueType>(
                    initialValue: selectedIssue,
                    decoration: const InputDecoration(
                      labelText: 'Issue Type',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: BinIssueType.damaged, child: Text('Bin damaged')),
                      DropdownMenuItem(value: BinIssueType.roadBlocked, child: Text('Road blocked')),
                      DropdownMenuItem(
                        value: BinIssueType.notAccessible,
                        child: Text('Bin not accessible'),
                      ),
                    ],
                    onChanged: (value) => setModalState(() => selectedIssue = value),
                  ),
                  const SizedBox(height: 4),
                  OutlinedButton.icon(
                    onPressed: pickPhoto,
                    icon: const Icon(Icons.camera_alt),
                    label: Text(photoPath == null ? 'Upload Photo' : 'Photo Added'),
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
            tooltip: widget.isDarkMode ? 'Switch to Light Mode' : 'Switch to Dark Mode',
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
          NavigationDestination(icon: Icon(Icons.notifications), label: 'Alerts'),
        ],
      ),
    );
  }

  Widget _buildRouteTab(BuildContext context) {
    final truckPoint = _truckLocation ?? _depot;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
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
              options: MapOptions(initialCenter: truckPoint, initialZoom: 12.8),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.sliot_mobile',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: truckPoint,
                      width: 52,
                      height: 52,
                      child: const Icon(Icons.local_shipping, size: 34, color: Colors.indigo),
                    ),
                    ..._bins.map(
                      (bin) => Marker(
                        point: bin.position,
                        width: 52,
                        height: 52,
                        child: Tooltip(
                          message: '${bin.id} • ${bin.name} (${_statusLabel(bin.status)})',
                          child: Icon(Icons.delete, color: _statusColor(bin.status), size: 30),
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
        ..._bins.map(_buildBinTile),
      ],
    );
  }

  Widget _buildBinTile(BinStop bin) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: _statusColor(bin.status), child: Text(bin.id.split('-').last)),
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
    final collected = _bins.where((b) => b.status == BinStatus.collected).length;
    final full = _bins.where((b) => b.status == BinStatus.full).length;
    final almostFull = _bins.where((b) => b.status == BinStatus.almostFull).length;
    final empty = _bins.where((b) => b.status == BinStatus.empty).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Daily Collection Summary', style: Theme.of(context).textTheme.titleLarge),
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
        trailing: Text('$value', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildNotificationsTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Text('Notifications', style: Theme.of(context).textTheme.titleLarge),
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
              subtitle: Text('${notice.message}\n${notice.time.hour.toString().padLeft(2, '0')}:${notice.time.minute.toString().padLeft(2, '0')}'),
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
