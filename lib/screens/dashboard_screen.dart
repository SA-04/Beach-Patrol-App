import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import '../models/patrol.dart';
import '../services/database_helper.dart';
import '../services/connectivity_service.dart';
import '../services/sync_service.dart';
import 'active_patrol_screen.dart';
import 'patrol_detail_screen.dart';
import 'offline_maps_screen.dart';
import 'leaderboard_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Patrol> _patrols = [];
  bool _isLoading = true;
  bool _isSyncing = false;
  bool _isConnected = true;

  // Map state
  LatLng? _currentLocation;
  final MapController _mapController = MapController();
  bool _isLoadingLocation = true;

  @override
  void initState() {
    super.initState();
    _loadPatrols();
    _initConnectivityMonitoring();
    _getCurrentLocation();
  }

  void _initConnectivityMonitoring() {
    ConnectivityService.instance.checkConnectivity().then((isConnected) {
      setState(() => _isConnected = isConnected);
    });

    ConnectivityService.instance.startMonitoring((isConnected) {
      setState(() => _isConnected = isConnected);

      if (isConnected) {
        _autoSyncOnConnectionRestore();
      }
    });
  }

  Future<void> _autoSyncOnConnectionRestore() async {
    final pendingCount = _patrols.where((p) => p.syncStatus == 'pending').length;

    if (pendingCount == 0) {
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Internet connected. Auto-syncing $pendingCount patrol(s)...'),
          backgroundColor: Colors.blue,
          duration: const Duration(seconds: 2),
        ),
      );
    }

    await _syncAllPatrols();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _isLoadingLocation = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() => _isLoadingLocation = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() => _isLoadingLocation = false);
        return;
      }

      Position position = await Geolocator.getCurrentPosition();
      setState(() {
        _currentLocation = LatLng(position.latitude, position.longitude);
        _isLoadingLocation = false;
      });

      // Move map to current location (wait a bit for map to initialize)
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted && _currentLocation != null) {
          try {
            _mapController.move(_currentLocation!, 15.0);
          } catch (e) {
            // Map controller not ready yet, ignore
          }
        }
      });
    } catch (e) {
      print('Error getting location: $e');
      setState(() => _isLoadingLocation = false);
    }
  }

  @override
  void dispose() {
    ConnectivityService.instance.stopMonitoring();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _loadPatrols() async {
    setState(() => _isLoading = true);
    try {
      final patrols = await DatabaseHelper.instance.getAllPatrols();
      setState(() {
        _patrols = patrols;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading patrols: $e')),
        );
      }
    }
  }

  Future<void> _startNewPatrol() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const ActivePatrolScreen()),
    );

    if (result == true) {
      _loadPatrols();
    }
  }

  Future<void> _syncAllPatrols() async {
    setState(() => _isSyncing = true);

    try {
      final result = await SyncService.instance.syncAllPendingPatrols();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: result.failedPatrols == 0 ? Colors.green : Colors.orange,
            duration: const Duration(seconds: 4),
          ),
        );
      }

      await _loadPatrols();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sync failed: $e')),
        );
      }
    } finally {
      setState(() => _isSyncing = false);
    }
  }

  void _showPatrolsList() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Previous Patrols',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _patrols.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                            controller: scrollController,
                            padding: const EdgeInsets.all(16),
                            itemCount: _patrols.length + 1,
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                return _buildStatsCard();
                              }
                              final patrol = _patrols[index - 1];
                              return _buildPatrolCard(patrol);
                            },
                          ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: _buildDrawer(),
      body: Stack(
        children: [
          // Map background
          _buildMap(),

          // Top app bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withOpacity(0.95),
                      Colors.white.withOpacity(0.0),
                    ],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Builder(
                          builder: (context) => IconButton(
                            icon: const Icon(Icons.menu, color: Color(0xFF2196F3)),
                            onPressed: () {
                              Scaffold.of(context).openDrawer();
                            },
                          ),
                        ),
                        const Text(
                          'Beach Patrol',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2196F3),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          _isConnected ? Icons.wifi : Icons.wifi_off,
                          size: 16,
                          color: _isConnected ? Colors.green : Colors.orange,
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        if (_isSyncing)
                          const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          IconButton(
                            icon: const Icon(Icons.cloud_upload),
                            onPressed: _syncAllPatrols,
                            tooltip: 'Sync to server',
                          ),
                        IconButton(
                          icon: const Icon(Icons.list),
                          onPressed: _showPatrolsList,
                          tooltip: 'Previous Patrols',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Start Patrol button at bottom
          Positioned(
            bottom: 32,
            left: 20,
            right: 20,
            child: SafeArea(
              child: ElevatedButton(
                onPressed: _startNewPatrol,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2196F3),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 8,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_location, size: 28),
                    SizedBox(width: 12),
                    Text(
                      'Start Patrol',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap() {
    if (_isLoadingLocation || _currentLocation == null) {
      return Container(
        color: Colors.grey[300],
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _currentLocation!,
        initialZoom: 15.0,
        minZoom: 5.0,
        maxZoom: 18.0,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all,
          enableMultiFingerGestureRace: true,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.beach_patrol_app',
          maxNativeZoom: 19,
          maxZoom: 18,
          tileProvider: FMTCStore('mapCache').getTileProvider(
            settings: FMTCTileProviderSettings(
              behavior: CacheBehavior.cacheFirst,
            ),
          ),
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: _currentLocation!,
              width: 25,
              height: 25,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF2196F3),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.beach_access, size: 100, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'No patrols yet',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap "Start Patrol" to begin',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard() {
    final totalPatrols = _patrols.length;
    final completedPatrols = _patrols.where((p) => p.endTime != null).length;
    final totalDistance = _patrols
        .where((p) => p.totalDistance != null)
        .fold<double>(0, (sum, p) => sum + p.totalDistance!);
    final pendingSync = _patrols.where((p) => p.syncStatus == 'pending').length;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Overview',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(Icons.list_alt, totalPatrols.toString(), 'Total'),
                _buildStatItem(Icons.check_circle, completedPatrols.toString(), 'Done'),
                _buildStatItem(Icons.straighten, '${totalDistance.toStringAsFixed(1)} km', 'Distance'),
                _buildStatItem(
                  Icons.cloud_upload,
                  pendingSync.toString(),
                  'Pending',
                  color: pendingSync > 0 ? Colors.orange : Colors.green,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label, {Color? color}) {
    return Column(
      children: [
        Icon(icon, color: color ?? Theme.of(context).primaryColor, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildPatrolCard(Patrol patrol) {
    final dateFormat = DateFormat('MMM dd, yyyy');
    final timeFormat = DateFormat('HH:mm');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: patrol.syncStatus == 'synced' ? Colors.green : Colors.orange,
          child: Icon(
            patrol.syncStatus == 'synced' ? Icons.cloud_done : Icons.cloud_upload,
            color: Colors.white,
            size: 20,
          ),
        ),
        title: Text(
          dateFormat.format(patrol.startTime),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.access_time, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  '${timeFormat.format(patrol.startTime)} - ${patrol.endTime != null ? timeFormat.format(patrol.endTime!) : "In progress"}',
                ),
              ],
            ),
            if (patrol.totalDistance != null) ...[
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(Icons.straighten, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text('${patrol.totalDistance!.toStringAsFixed(2)} km'),
                ],
              ),
            ],
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          Navigator.pop(context); // Close bottom sheet
          final result = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (context) => PatrolDetailScreen(patrol: patrol),
            ),
          );

          if (result == true) {
            _loadPatrols();
          }
        },
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(
              color: Color(0xFF2196F3),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Icon(
                  Icons.beach_access,
                  size: 48,
                  color: Colors.white,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Beach Patrol',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.list, color: Color(0xFF2196F3)),
            title: const Text('Previous Patrols'),
            onTap: () {
              Navigator.pop(context);
              _showPatrolsList();
            },
          ),
          ListTile(
            leading: const Icon(Icons.download, color: Color(0xFF2196F3)),
            title: const Text('Download Offline Maps'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const OfflineMapsScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.leaderboard, color: Color(0xFF2196F3)),
            title: const Text('Leaderboard'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const LeaderboardScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
