import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:latlong2/latlong.dart';

void main() {
  runApp(const SmartWasteApp());
}

enum BinStatus { low, medium, high, full }

class WasteBin {
  const WasteBin({
    required this.id,
    required this.name,
    required this.position,
    required this.status,
  });

  final String id;
  final String name;
  final LatLng position;
  final BinStatus status;
}

class SmartWasteApp extends StatefulWidget {
  const SmartWasteApp({super.key});

  @override
  State<SmartWasteApp> createState() => _SmartWasteAppState();
}

class _SmartWasteAppState extends State<SmartWasteApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SLIOT Smart Waste',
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
      home: WelcomePage(
        isDarkMode: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

class WelcomePage extends StatelessWidget {
  const WelcomePage({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Waste Management System'),
        actions: [
          IconButton(
            onPressed: onToggleTheme,
            tooltip: isDarkMode ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            icon: Icon(isDarkMode ? Icons.light_mode : Icons.dark_mode),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgPicture.asset(
                'assets/images/smart_waste_logo.svg',
                width: 140,
                height: 140,
              ),
              const SizedBox(height: 20),
              Text(
                'Smart Waste Management System',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Text(
                'Monitor bin status and view optimized collection routes.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => WasteDashboardPage(
                        isDarkMode: isDarkMode,
                        onToggleTheme: onToggleTheme,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Open Dashboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WasteDashboardPage extends StatefulWidget {
  const WasteDashboardPage({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  @override
  State<WasteDashboardPage> createState() => _WasteDashboardPageState();
}

class _WasteDashboardPageState extends State<WasteDashboardPage> {
  final List<WasteBin> bins = const [
    WasteBin(
      id: 'B-01',
      name: 'Colombo Fort',
      position: LatLng(6.9344, 79.8428),
      status: BinStatus.full,
    ),
    WasteBin(
      id: 'B-02',
      name: 'Pettah Market',
      position: LatLng(6.9398, 79.8529),
      status: BinStatus.high,
    ),
    WasteBin(
      id: 'B-03',
      name: 'Maradana',
      position: LatLng(6.9271, 79.8649),
      status: BinStatus.medium,
    ),
    WasteBin(
      id: 'B-04',
      name: 'Bambalapitiya',
      position: LatLng(6.8939, 79.8553),
      status: BinStatus.low,
    ),
    WasteBin(
      id: 'B-05',
      name: 'Wellawatte',
      position: LatLng(6.8741, 79.8604),
      status: BinStatus.high,
    ),
  ];

  final LatLng depot = const LatLng(6.9271, 79.8612);

  bool includeMedium = true;
  bool includeHigh = true;
  bool includeFull = true;

  @override
  Widget build(BuildContext context) {
    final selectedBins = _selectedBins();
    final routePoints = _buildRoute(depot, selectedBins);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Waste Route Dashboard'),
        actions: [
          IconButton(
            onPressed: widget.onToggleTheme,
            tooltip: widget.isDarkMode ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            icon: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  selected: includeMedium,
                  label: const Text('Medium'),
                  onSelected: (value) => setState(() => includeMedium = value),
                ),
                FilterChip(
                  selected: includeHigh,
                  label: const Text('High'),
                  onSelected: (value) => setState(() => includeHigh = value),
                ),
                FilterChip(
                  selected: includeFull,
                  label: const Text('Full'),
                  onSelected: (value) => setState(() => includeFull = value),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _statusCountTile('Low', _countByStatus(BinStatus.low), Colors.green),
                    _statusCountTile('Medium', _countByStatus(BinStatus.medium), Colors.orange),
                    _statusCountTile('High', _countByStatus(BinStatus.high), Colors.deepOrange),
                    _statusCountTile('Full', _countByStatus(BinStatus.full), Colors.red),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: depot,
                    initialZoom: 13,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.sliot_mobile',
                    ),
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: routePoints,
                          color: Theme.of(context).colorScheme.primary,
                          strokeWidth: 4,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: depot,
                          width: 48,
                          height: 48,
                          child: const Icon(
                            Icons.local_shipping,
                            color: Colors.indigo,
                            size: 30,
                          ),
                        ),
                        ...bins.map(
                          (bin) => Marker(
                            point: bin.position,
                            width: 56,
                            height: 56,
                            child: Tooltip(
                              message: '${bin.id} • ${bin.name} (${_statusLabel(bin.status)})',
                              child: Icon(
                                Icons.delete,
                                color: _statusColor(bin.status),
                                size: 28,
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
          ),
          Expanded(
            child: ListView.builder(
              itemCount: selectedBins.length,
              itemBuilder: (context, index) {
                final bin = selectedBins[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _statusColor(bin.status),
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text('${bin.id} • ${bin.name}'),
                  subtitle: Text('Status: ${_statusLabel(bin.status)}'),
                  trailing: Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.primary),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<WasteBin> _selectedBins() {
    return bins.where((bin) {
      if (bin.status == BinStatus.full) return includeFull;
      if (bin.status == BinStatus.high) return includeHigh;
      if (bin.status == BinStatus.medium) return includeMedium;
      return false;
    }).toList();
  }

  List<LatLng> _buildRoute(LatLng start, List<WasteBin> selectedBins) {
    if (selectedBins.isEmpty) {
      return [start];
    }

    final route = <LatLng>[start];
    final remaining = [...selectedBins]..sort(_prioritySort);
    var currentPoint = start;

    while (remaining.isNotEmpty) {
      remaining.sort((a, b) {
        final distanceA = _distance(currentPoint, a.position);
        final distanceB = _distance(currentPoint, b.position);
        return distanceA.compareTo(distanceB);
      });
      final next = remaining.removeAt(0);
      route.add(next.position);
      currentPoint = next.position;
    }

    return route;
  }

  int _prioritySort(WasteBin a, WasteBin b) {
    final priorityA = _priority(a.status);
    final priorityB = _priority(b.status);
    if (priorityA != priorityB) {
      return priorityB.compareTo(priorityA);
    }
    return a.id.compareTo(b.id);
  }

  int _priority(BinStatus status) {
    switch (status) {
      case BinStatus.low:
        return 1;
      case BinStatus.medium:
        return 2;
      case BinStatus.high:
        return 3;
      case BinStatus.full:
        return 4;
    }
  }

  double _distance(LatLng a, LatLng b) {
    final dLat = _toRadians(b.latitude - a.latitude);
    final dLng = _toRadians(b.longitude - a.longitude);
    final originLat = _toRadians(a.latitude);
    final targetLat = _toRadians(b.latitude);

    final haversine =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(originLat) * cos(targetLat) * sin(dLng / 2) * sin(dLng / 2);

    final c = 2 * atan2(sqrt(haversine), sqrt(1 - haversine));
    return 6371 * c;
  }

  double _toRadians(double value) => value * pi / 180;

  int _countByStatus(BinStatus status) {
    return bins.where((bin) => bin.status == status).length;
  }

  String _statusLabel(BinStatus status) {
    switch (status) {
      case BinStatus.low:
        return 'Low';
      case BinStatus.medium:
        return 'Medium';
      case BinStatus.high:
        return 'High';
      case BinStatus.full:
        return 'Full';
    }
  }

  Color _statusColor(BinStatus status) {
    switch (status) {
      case BinStatus.low:
        return Colors.green;
      case BinStatus.medium:
        return Colors.orange;
      case BinStatus.high:
        return Colors.deepOrange;
      case BinStatus.full:
        return Colors.red;
    }
  }

  Widget _statusCountTile(String label, int count, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(color: color, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          '$count',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
