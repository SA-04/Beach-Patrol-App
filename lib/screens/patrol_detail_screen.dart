import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';
import '../models/patrol.dart';
import '../models/observation.dart';
import '../models/gps_point.dart';
import '../services/database_helper.dart';
import '../services/api_service.dart';

class PatrolDetailScreen extends StatefulWidget {
  final Patrol patrol;

  const PatrolDetailScreen({super.key, required this.patrol});

  @override
  State<PatrolDetailScreen> createState() => _PatrolDetailScreenState();
}

class _PatrolDetailScreenState extends State<PatrolDetailScreen> {
  List<Observation> _observations = [];
  List<GpsPoint> _gpsPoints = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPatrolData();
  }

  Future<void> _loadPatrolData() async {
    setState(() => _isLoading = true);
    try {
      final observations = await DatabaseHelper.instance
          .getObservationsForPatrol(widget.patrol.id!);
      final gpsPoints =
          await DatabaseHelper.instance.getGpsPointsForPatrol(widget.patrol.id!);

      setState(() {
        _observations = observations;
        _gpsPoints = gpsPoints;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading patrol data: $e')),
        );
      }
    }
  }

  // Helper to check if photo is available (local or remote)
  bool _isPhotoAvailable(String? photoPath) {
    if (photoPath == null || photoPath.isEmpty) return false;

    // Check if it's a server path (starts with 'uploads/')
    if (photoPath.startsWith('uploads/')) return true;

    // Check if it's a full URL
    if (photoPath.startsWith('http://') || photoPath.startsWith('https://')) return true;

    // Check if local file exists
    return File(photoPath).existsSync();
  }

  // Helper to build the correct image widget based on photo path type
  Widget _buildPhotoImage(String photoPath, {double? width, double? height, BoxFit? fit}) {
    // Server path (relative)
    if (photoPath.startsWith('uploads/')) {
      // Extract filename from path like 'uploads/photos/filename.jpg'
      final filename = photoPath.split('/').last;
      // Use the correct API endpoint
      final photoUrl = '${ApiService.baseUrl}/photos/$filename';
      return Image.network(
        photoUrl,
        width: width,
        height: height,
        fit: fit ?? BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: width,
            height: height,
            color: Colors.grey[300],
            child: const Icon(Icons.broken_image, color: Colors.grey),
          );
        },
      );
    }

    // Full URL
    if (photoPath.startsWith('http://') || photoPath.startsWith('https://')) {
      return Image.network(
        photoPath,
        width: width,
        height: height,
        fit: fit ?? BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: width,
            height: height,
            color: Colors.grey[300],
            child: const Icon(Icons.broken_image, color: Colors.grey),
          );
        },
      );
    }

    // Local file
    return Image.file(
      File(photoPath),
      width: width,
      height: height,
      fit: fit ?? BoxFit.cover,
    );
  }

  Future<void> _deletePatrol() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Patrol'),
        content: Text(
          widget.patrol.serverId != null
              ? 'This will delete the patrol from both your device and the server. This action cannot be undone.'
              : 'This will permanently delete this patrol from your device. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      // If patrol was synced and has a server ID, delete from server first
      if (widget.patrol.syncStatus == 'synced' && widget.patrol.serverId != null) {
        final serverDeleteSuccess = await ApiService.instance.deletePatrol(widget.patrol.serverId!);

        if (!serverDeleteSuccess) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Failed to delete from server. Patrol will be deleted locally only.'),
                duration: Duration(seconds: 3),
              ),
            );
          }
        }
      }

      // Delete from local database
      await DatabaseHelper.instance.deletePatrol(widget.patrol.id!);

      // Navigate back to dashboard
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.patrol.serverId != null
                  ? 'Patrol deleted from device and server'
                  : 'Patrol deleted from device',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
        Navigator.pop(context, true); // true indicates patrol was deleted
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting patrol: $e')),
        );
      }
    }
  }

  String _formatDuration(DateTime start, DateTime? end) {
    if (end == null) return 'In progress...';
    final duration = end.difference(start);
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    return '${hours}h ${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('EEEE, MMM dd, yyyy');
    final timeFormat = DateFormat('HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Patrol Details'),
        actions: [
          IconButton(
            icon: Icon(
              widget.patrol.syncStatus == 'synced'
                  ? Icons.cloud_done
                  : Icons.cloud_upload,
              color: widget.patrol.syncStatus == 'synced'
                  ? Colors.white
                  : Colors.orange,
            ),
            onPressed: () {},
            tooltip: widget.patrol.syncStatus == 'synced' ? 'Synced' : 'Pending sync',
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _deletePatrol,
            tooltip: 'Delete Patrol',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadPatrolData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildHeaderCard(dateFormat, timeFormat),
                  const SizedBox(height: 16),
                  _buildRouteMapCard(),
                  const SizedBox(height: 16),
                  _buildStatsCard(),
                  const SizedBox(height: 16),
                  _buildObservationsSection(),
                  if (widget.patrol.notes != null && widget.patrol.notes!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildNotesCard(),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildHeaderCard(DateFormat dateFormat, DateFormat timeFormat) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dateFormat.format(widget.patrol.startTime),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.access_time, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Started: ${timeFormat.format(widget.patrol.startTime)}',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ),
            if (widget.patrol.endTime != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.flag, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Ended: ${timeFormat.format(widget.patrol.endTime!)}',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.timer, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Duration: ${_formatDuration(widget.patrol.startTime, widget.patrol.endTime)}',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ),
            if (widget.patrol.weather != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.cloud, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Weather: ${widget.patrol.weather}',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Statistics',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  Icons.straighten,
                  widget.patrol.totalDistance != null
                      ? '${widget.patrol.totalDistance!.toStringAsFixed(2)} km'
                      : 'N/A',
                  'Distance',
                ),
                _buildStatItem(
                  Icons.camera_alt,
                  '${_observations.length}',
                  'Observations',
                ),
                _buildStatItem(
                  Icons.location_on,
                  '${_gpsPoints.length}',
                  'GPS Points',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 32, color: Theme.of(context).primaryColor),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildObservationsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Bird Observations',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                '${_observations.length}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_observations.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.info_outline, size: 48, color: Colors.grey[400]),
                    const SizedBox(height: 8),
                    Text(
                      'No bird observations recorded',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          ..._observations.map((obs) => _buildObservationCard(obs)),
      ],
    );
  }

  Widget _buildObservationCard(Observation obs) {
    final timeFormat = DateFormat('HH:mm');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_isPhotoAvailable(obs.photoPath))
                  GestureDetector(
                    onTap: () => _showFullScreenPhoto(obs.photoPath!),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: _buildPhotoImage(
                        obs.photoPath!,
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                      ),
                    ),
                  )
                else
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.camera_alt, size: 40, color: Colors.grey),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        obs.species,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.tag, size: 16),
                          const SizedBox(width: 4),
                          Text('Count: ${obs.count}'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.access_time, size: 16),
                          const SizedBox(width: 4),
                          Text(timeFormat.format(obs.timestamp)),
                        ],
                      ),
                      if (obs.condition != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.info_outline, size: 16),
                            const SizedBox(width: 4),
                            Text(obs.condition!),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (obs.notes != null && obs.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  obs.notes!,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNotesCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notes',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(widget.patrol.notes!),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteMapCard() {
    if (_gpsPoints.isEmpty) {
      return Card(
        child: Container(
          height: 250,
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.map_outlined, size: 48, color: Colors.grey[400]),
              const SizedBox(height: 8),
              Text(
                'No route data available',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      );
    }

    // Convert GPS points to LatLng for the map
    final routePoints = _gpsPoints
        .map((gp) => LatLng(gp.latitude, gp.longitude))
        .toList();

    // Calculate map center (middle of route)
    final centerLat = _gpsPoints.map((p) => p.latitude).reduce((a, b) => a + b) / _gpsPoints.length;
    final centerLon = _gpsPoints.map((p) => p.longitude).reduce((a, b) => a + b) / _gpsPoints.length;
    final center = LatLng(centerLat, centerLon);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Route Map',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          SizedBox(
            height: 300,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: center,
                initialZoom: 14.0,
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
                        color: const Color(0xFFFF1744),
                        borderStrokeWidth: 2.0,
                        borderColor: Colors.white,
                      ),
                    ],
                  ),
                // Markers for start, end, and observations
                MarkerLayer(
                  markers: [
                    // Start marker (blue dot)
                    if (_gpsPoints.isNotEmpty)
                      Marker(
                        point: routePoints.first,
                        width: 30,
                        height: 30,
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF2196F3),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.play_arrow,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    // End marker (flag)
                    if (_gpsPoints.length > 1)
                      Marker(
                        point: routePoints.last,
                        width: 30,
                        height: 30,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.flag,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    // Observation photo markers
                    ..._observations.map(
                      (obs) => Marker(
                        point: LatLng(obs.latitude, obs.longitude),
                        width: 50,
                        height: 50,
                        child: GestureDetector(
                          onTap: () => _showObservationDetails(obs),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.4),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: _isPhotoAvailable(obs.photoPath)
                                  ? _buildPhotoImage(
                                      obs.photoPath!,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      color: Colors.green,
                                      child: const Icon(
                                        Icons.camera_alt,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showObservationDetails(Observation obs) {
    final timeFormat = DateFormat('HH:mm');

    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_isPhotoAvailable(obs.photoPath))
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  _showFullScreenPhoto(obs.photoPath!);
                },
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                  child: _buildPhotoImage(
                    obs.photoPath!,
                    width: double.infinity,
                    height: 250,
                    fit: BoxFit.cover,
                  ),
                ),
              )
            else
              Container(
                width: double.infinity,
                height: 200,
                color: Colors.grey[300],
                child: const Icon(Icons.camera_alt, size: 60, color: Colors.grey),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    obs.species,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.tag, size: 18),
                      const SizedBox(width: 4),
                      Text('Count: ${obs.count}'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 18),
                      const SizedBox(width: 4),
                      Text(timeFormat.format(obs.timestamp)),
                    ],
                  ),
                  if (obs.condition != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.info_outline, size: 18),
                        const SizedBox(width: 4),
                        Text(obs.condition!),
                      ],
                    ),
                  ],
                  if (obs.notes != null && obs.notes!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(obs.notes!),
                    ),
                  ],
                  const SizedBox(height: 12),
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
          ],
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
                child: _buildPhotoImage(photoPath),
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
