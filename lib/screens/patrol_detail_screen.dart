import 'dart:io';
import 'package:flutter/material.dart';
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
                  _buildStatsCard(),
                  const SizedBox(height: 16),
                  _buildObservationsSection(),
                  const SizedBox(height: 16),
                  _buildRouteInfoCard(),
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
                if (obs.photoPath != null && File(obs.photoPath!).existsSync())
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(obs.photoPath!),
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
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

  Widget _buildRouteInfoCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Route Information',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.my_location),
                const SizedBox(width: 8),
                Text('GPS Points Recorded: ${_gpsPoints.length}'),
              ],
            ),
            if (_gpsPoints.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Start: ${_gpsPoints.first.latitude.toStringAsFixed(6)}, '
                      '${_gpsPoints.first.longitude.toStringAsFixed(6)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.flag),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'End: ${_gpsPoints.last.latitude.toStringAsFixed(6)}, '
                      '${_gpsPoints.last.longitude.toStringAsFixed(6)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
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
}
