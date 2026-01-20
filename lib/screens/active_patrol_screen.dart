import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:latlong2/latlong.dart';
import 'dart:async';
import 'dart:io';
import '../models/patrol.dart';
import '../models/observation.dart';
import '../models/gps_point.dart';
import '../services/database_helper.dart';
import '../services/gps_service.dart';
import '../services/species_service.dart';
import 'add_observation_screen.dart';

class ActivePatrolScreen extends StatefulWidget {
  const ActivePatrolScreen({super.key});

  @override
  State<ActivePatrolScreen> createState() => _ActivePatrolScreenState();
}

class _ActivePatrolScreenState extends State<ActivePatrolScreen> {
  Patrol? _currentPatrol;
  List<Observation> _observations = [];
  List<GpsPoint> _gpsPoints = [];
  bool _isTracking = false;
  String _elapsedTime = '00:00:00';
  Timer? _timer;
  Timer? _mapUpdateTimer;
  double _currentDistance = 0.0;

  // Map state
  final MapController _mapController = MapController();
  LatLng? _currentLocation;

  @override
  void initState() {
    super.initState();
    _startPatrol();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _mapUpdateTimer?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _startPatrol() async {
    final gpsService = context.read<GpsService>();

    // Check GPS permissions
    final hasPermission = await gpsService.checkPermissions();
    if (!hasPermission) {
      if (mounted) {
        _showPermissionDialog();
      }
      return;
    }

    // Create new patrol
    final patrol = Patrol(
      startTime: DateTime.now(),
      syncStatus: 'pending',
    );

    try {
      final patrolId = await DatabaseHelper.instance.createPatrol(patrol);
      setState(() {
        _currentPatrol = patrol.copyWith(id: patrolId);
        _isTracking = true;
      });

      // Start GPS tracking
      await gpsService.startTracking(patrolId);

      // Get initial location
      final location = await gpsService.getCurrentLocation();
      if (location != null) {
        setState(() {
          _currentLocation = LatLng(location.latitude, location.longitude);
        });
        // Wait for map to initialize before moving camera
        Future.delayed(const Duration(milliseconds: 500), () {
          if (_currentLocation != null) {
            _mapController.move(_currentLocation!, 17.0);
          }
        });
      }

      // Start timer
      _startTimer();

      // Start map update timer (updates every 10 seconds to reduce lag)
      _startMapUpdateTimer();

      // Preload species list in background to prevent freeze on first observation
      SpeciesService.instance.loadSpecies();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Patrol started! GPS tracking active.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error starting patrol: $e')),
        );
      }
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_currentPatrol != null) {
        final duration = DateTime.now().difference(_currentPatrol!.startTime);
        setState(() {
          _elapsedTime = _formatDuration(duration);
          _currentDistance = context.read<GpsService>().totalDistance / 1000;
        });
      }
    });
  }

  void _startMapUpdateTimer() {
    _mapUpdateTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      if (_currentPatrol != null) {
        await _updateMapData();
      }
    });
  }

  Future<void> _updateMapData() async {
    if (_currentPatrol == null) return;

    try {
      // Load GPS points from database
      final gpsPoints = await DatabaseHelper.instance
          .getGpsPointsForPatrol(_currentPatrol!.id!);

      // Get current location
      final gpsService = context.read<GpsService>();
      final location = await gpsService.getCurrentLocation();

      setState(() {
        _gpsPoints = gpsPoints;
        if (location != null) {
          _currentLocation = LatLng(location.latitude, location.longitude);
          // Only update map occasionally to reduce lag - don't recenter every time
        }
      });
    } catch (e) {
      print('Error updating map: $e');
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  Future<void> _addObservation() async {
    if (_currentPatrol == null) return;

    final gpsService = context.read<GpsService>();
    final currentLocation = await gpsService.getCurrentLocation();

    if (currentLocation == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to get current location. Please try again.'),
          ),
        );
      }
      return;
    }

    if (mounted) {
      final observation = await Navigator.push<Observation>(
        context,
        MaterialPageRoute(
          builder: (context) => AddObservationScreen(
            patrolId: _currentPatrol!.id!,
            latitude: currentLocation.latitude,
            longitude: currentLocation.longitude,
          ),
        ),
      );

      if (observation != null) {
        setState(() {
          _observations.add(observation);
        });
      }
    }
  }

  Future<void> _endPatrol() async {
    final confirmed = await _showEndPatrolDialog();
    if (confirmed != true) return;

    final gpsService = context.read<GpsService>();

    try {
      // Stop GPS tracking
      final totalDistance = await gpsService.stopTracking();

      // Update patrol
      if (_currentPatrol != null) {
        final updatedPatrol = _currentPatrol!.copyWith(
          endTime: DateTime.now(),
          totalDistance: totalDistance,
        );

        await DatabaseHelper.instance.updatePatrol(updatedPatrol);
      }

      _timer?.cancel();
      _mapUpdateTimer?.cancel();

      if (mounted) {
        Navigator.pop(context, true); // Return to dashboard
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error ending patrol: $e')),
        );
      }
    }
  }

  Future<bool?> _showEndPatrolDialog() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End Patrol?'),
        content: Text(
          'Are you sure you want to end this patrol?\n\n'
          'Duration: $_elapsedTime\n'
          'Distance: ${_currentDistance.toStringAsFixed(2)} km\n'
          'Observations: ${_observations.length}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('End Patrol'),
          ),
        ],
      ),
    );
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Location Permission Required'),
        content: const Text(
          'This app needs location permission to track your patrol route. '
          'Please enable location services in your device settings.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _startPatrol();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (_isTracking) {
          final result = await _showEndPatrolDialog();
          if (result == true) {
            await _endPatrol();
            return false;
          }
          return false;
        }
        return true;
      },
      child: Scaffold(
        body: _currentPatrol == null
            ? const Center(child: CircularProgressIndicator())
            : Stack(
                children: [
                  // Map showing route
                  _buildMap(),

                  // Stats overlay at top
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: SafeArea(
                      child: Container(
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2196F3),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'TRACKING',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _elapsedTime,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _buildCompactStat(
                                  Icons.straighten,
                                  '${_currentDistance.toStringAsFixed(2)} km',
                                ),
                                Container(
                                  width: 1,
                                  height: 20,
                                  color: Colors.white30,
                                ),
                                _buildCompactStat(
                                  Icons.visibility,
                                  '${_observations.length}',
                                ),
                                Container(
                                  width: 1,
                                  height: 20,
                                  color: Colors.white30,
                                ),
                                _buildCompactStat(
                                  Icons.my_location,
                                  '${_gpsPoints.length}',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Back button
                  Positioned(
                    top: 0,
                    left: 0,
                    child: SafeArea(
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () async {
                          if (_isTracking) {
                            final result = await _showEndPatrolDialog();
                            if (result == true) {
                              await _endPatrol();
                            }
                          } else {
                            Navigator.pop(context);
                          }
                        },
                      ),
                    ),
                  ),

                  // Add Observation button
                  Positioned(
                    bottom: 32,
                    left: 20,
                    right: 20,
                    child: SafeArea(
                      child: ElevatedButton(
                        onPressed: _addObservation,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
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
                            Icon(Icons.add_a_photo, size: 24),
                            SizedBox(width: 12),
                            Text(
                              'Add Observation',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // End Patrol button
                  Positioned(
                    bottom: 96,
                    right: 20,
                    child: SafeArea(
                      child: FloatingActionButton.extended(
                        onPressed: _endPatrol,
                        backgroundColor: Colors.red,
                        icon: const Icon(Icons.stop),
                        label: const Text('End'),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildMap() {
    if (_currentLocation == null) {
      return Container(
        color: Colors.grey[300],
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // Convert GPS points to LatLng for polyline
    final routePoints = _gpsPoints
        .map((point) => LatLng(point.latitude, point.longitude))
        .toList();

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _currentLocation!,
        initialZoom: 17.0,
        minZoom: 10.0,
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
        // Route polyline
        if (routePoints.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(
                points: routePoints,
                strokeWidth: 4.0,
                color: const Color(0xFFFF1744), // Bright red/pink like Flamingo
                borderStrokeWidth: 2.0,
                borderColor: Colors.white,
              ),
            ],
          ),
        // Observation markers
        if (_observations.isNotEmpty)
          MarkerLayer(
            markers: _observations.map((obs) {
              return Marker(
                point: LatLng(obs.latitude, obs.longitude),
                width: 50,
                height: 50,
                child: GestureDetector(
                  onTap: () {
                    _showObservationPopup(obs);
                  },
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: obs.photoPath != null && File(obs.photoPath!).existsSync()
                              ? Image.file(
                                  File(obs.photoPath!),
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  color: Colors.green,
                                  child: const Icon(
                                    Icons.camera_alt,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        // Start marker (first GPS point)
        if (_gpsPoints.isNotEmpty)
          MarkerLayer(
            markers: [
              Marker(
                point: LatLng(
                  _gpsPoints.first.latitude,
                  _gpsPoints.first.longitude,
                ),
                width: 40,
                height: 40,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                  child: const Icon(
                    Icons.play_arrow,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        // Current location marker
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

  Widget _buildCompactStat(IconData icon, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white, size: 16),
        const SizedBox(width: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  void _showObservationPopup(Observation obs) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                obs.species,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              if (obs.photoPath != null && File(obs.photoPath!).existsSync())
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    _showFullScreenPhoto(obs.photoPath!);
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(obs.photoPath!),
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Text('Count: ${obs.count}'),
              if (obs.condition != null) Text('Condition: ${obs.condition}'),
              if (obs.notes != null && obs.notes!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(obs.notes!, style: TextStyle(color: Colors.grey[700])),
              ],
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFullScreenPhoto(String photoPath) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: Image.file(File(photoPath)),
              ),
            ),
            Positioned(
              top: 40,
              right: 16,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
