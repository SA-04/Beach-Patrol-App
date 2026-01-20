import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../models/gps_point.dart';
import 'database_helper.dart';

class GpsService {
  StreamSubscription<Position>? _positionStreamSubscription;
  final List<GpsPoint> _routePoints = [];
  int? _currentPatrolId;
  double _totalDistance = 0.0;
  Position? _lastPosition;

  bool get isTracking => _positionStreamSubscription != null;
  double get totalDistance => _totalDistance;
  List<GpsPoint> get routePoints => List.unmodifiable(_routePoints);

  // Check and request location permissions
  Future<bool> checkPermissions() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  // Get current location
  Future<Position?> getCurrentLocation() async {
    final hasPermission = await checkPermissions();
    if (!hasPermission) return null;

    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (e) {
      print('Error getting current location: $e');
      return null;
    }
  }

  // Start tracking GPS for a patrol
  Future<void> startTracking(int patrolId) async {
    if (isTracking) {
      print('GPS tracking already started');
      return;
    }

    final hasPermission = await checkPermissions();
    if (!hasPermission) {
      throw Exception('Location permissions not granted');
    }

    _currentPatrolId = patrolId;
    _routePoints.clear();
    _totalDistance = 0.0;
    _lastPosition = null;

    // Configure location settings
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // Update every 10 meters
    );

    // Start listening to position stream
    _positionStreamSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      (Position position) {
        _onLocationUpdate(position);
      },
      onError: (error) {
        print('GPS tracking error: $error');
      },
    );

    print('GPS tracking started for patrol $patrolId');
  }

  // Handle location updates
  void _onLocationUpdate(Position position) async {
    if (_currentPatrolId == null) return;

    // Filter out poor accuracy GPS points (> 30 meters) to reduce indoor GPS drift
    if (position.accuracy > 30.0) {
      print('GPS accuracy too low (${position.accuracy}m), skipping point');
      return;
    }

    // Create GPS point
    final gpsPoint = GpsPoint(
      patrolId: _currentPatrolId!,
      latitude: position.latitude,
      longitude: position.longitude,
      timestamp: DateTime.now(),
      accuracy: position.accuracy,
      altitude: position.altitude,
      speed: position.speed,
    );

    // Save to database
    try {
      await DatabaseHelper.instance.createGpsPoint(gpsPoint);
      _routePoints.add(gpsPoint);

      // Calculate distance from last point
      if (_lastPosition != null) {
        final distance = Geolocator.distanceBetween(
          _lastPosition!.latitude,
          _lastPosition!.longitude,
          position.latitude,
          position.longitude,
        );
        _totalDistance += distance;
      }

      _lastPosition = position;
    } catch (e) {
      print('Error saving GPS point: $e');
    }
  }

  // Stop tracking
  Future<double> stopTracking() async {
    if (_positionStreamSubscription != null) {
      await _positionStreamSubscription!.cancel();
      _positionStreamSubscription = null;
    }

    final distance = _totalDistance / 1000; // Convert to kilometers
    _currentPatrolId = null;
    _routePoints.clear();
    _totalDistance = 0.0;
    _lastPosition = null;

    print('GPS tracking stopped. Total distance: ${distance.toStringAsFixed(2)} km');
    return distance;
  }

  // Calculate distance between two points (in meters)
  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }

  // Dispose resources
  void dispose() {
    _positionStreamSubscription?.cancel();
  }
}
