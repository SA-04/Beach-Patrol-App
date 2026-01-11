import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../models/patrol.dart';
import '../models/observation.dart';
import '../services/database_helper.dart';
import '../services/gps_service.dart';
import 'add_observation_screen.dart';

class ActivePatrolScreen extends StatefulWidget {
  const ActivePatrolScreen({super.key});

  @override
  State<ActivePatrolScreen> createState() => _ActivePatrolScreenState();
}

class _ActivePatrolScreenState extends State<ActivePatrolScreen> {
  Patrol? _currentPatrol;
  List<Observation> _observations = [];
  bool _isTracking = false;
  String _elapsedTime = '00:00:00';
  Timer? _timer;
  double _currentDistance = 0.0;

  @override
  void initState() {
    super.initState();
    _startPatrol();
  }

  @override
  void dispose() {
    _timer?.cancel();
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

      // Start timer
      _startTimer();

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
            return false; // We handle navigation in _endPatrol
          }
          return false;
        }
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Active Patrol'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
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
        body: _currentPatrol == null
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  _buildTrackingInfo(),
                  const Divider(height: 1),
                  _buildObservationsList(),
                ],
              ),
        floatingActionButton: _isTracking
            ? Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FloatingActionButton(
                    heroTag: 'add_observation',
                    onPressed: _addObservation,
                    child: const Icon(Icons.add_a_photo),
                  ),
                  const SizedBox(height: 16),
                  FloatingActionButton.extended(
                    heroTag: 'end_patrol',
                    onPressed: _endPatrol,
                    backgroundColor: Colors.red,
                    icon: const Icon(Icons.stop),
                    label: const Text('End Patrol'),
                  ),
                ],
              )
            : null,
      ),
    );
  }

  Widget _buildTrackingInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).primaryColor,
            Theme.of(context).primaryColor.withOpacity(0.8),
          ],
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'TRACKING',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            _elapsedTime,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 48,
              fontWeight: FontWeight.bold,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildInfoItem(
                Icons.straighten,
                '${_currentDistance.toStringAsFixed(2)} km',
                'Distance',
              ),
              _buildInfoItem(
                Icons.visibility,
                '${_observations.length}',
                'Observations',
              ),
              _buildInfoItem(
                Icons.gps_fixed,
                'Active',
                'GPS Status',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildObservationsList() {
    return Expanded(
      child: _observations.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.camera_alt,
                    size: 80,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No observations yet',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap the camera button to add a bird observation',
                    style: TextStyle(color: Colors.grey[500]),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _observations.length,
              itemBuilder: (context, index) {
                final obs = _observations[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.photo_camera),
                    ),
                    title: Text(
                      obs.species,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Count: ${obs.count}\n${obs.notes ?? "No notes"}',
                    ),
                    isThreeLine: true,
                    trailing: obs.photoPath != null
                        ? const Icon(Icons.photo, color: Colors.green)
                        : null,
                  ),
                );
              },
            ),
    );
  }
}
