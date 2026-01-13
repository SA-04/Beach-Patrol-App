import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/patrol.dart';
import '../services/database_helper.dart';
import '../services/sync_service.dart';
import '../services/connectivity_service.dart';
import 'active_patrol_screen.dart';
import 'patrol_detail_screen.dart';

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

  @override
  void initState() {
    super.initState();
    _loadPatrols();
    _initConnectivityMonitoring();
  }

  void _initConnectivityMonitoring() {
    // Check initial connectivity status
    ConnectivityService.instance.checkConnectivity().then((isConnected) {
      setState(() => _isConnected = isConnected);
    });

    // Start monitoring connectivity changes
    ConnectivityService.instance.startMonitoring((isConnected) {
      setState(() => _isConnected = isConnected);

      // Auto-sync when connection is restored
      if (isConnected) {
        _autoSyncOnConnectionRestore();
      }
    });
  }

  Future<void> _autoSyncOnConnectionRestore() async {
    // Check if there are pending patrols to sync
    final pendingCount = _patrols.where((p) => p.syncStatus == 'pending').length;

    if (pendingCount == 0) {
      // No pending patrols, nothing to sync
      return;
    }

    // Show notification that auto-sync is starting
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Internet connected. Auto-syncing $pendingCount patrol(s)...'),
          backgroundColor: Colors.blue,
          duration: const Duration(seconds: 2),
        ),
      );
    }

    // Trigger sync automatically
    await _syncAllPatrols();
  }

  @override
  void dispose() {
    ConnectivityService.instance.stopMonitoring();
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
      _loadPatrols(); // Refresh the list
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

      // Refresh patrol list after sync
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

  String _formatDuration(DateTime start, DateTime? end) {
    if (end == null) return 'In progress...';
    final duration = end.difference(start);
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    return '${hours}h ${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('Beach Patrol'),
            const SizedBox(width: 8),
            Icon(
              _isConnected ? Icons.wifi : Icons.wifi_off,
              size: 16,
              color: _isConnected ? Colors.white70 : Colors.orange,
            ),
          ],
        ),
        actions: [
          if (_isSyncing)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.cloud_upload),
              onPressed: _syncAllPatrols,
              tooltip: 'Sync to server',
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPatrols,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _patrols.isEmpty
              ? _buildEmptyState()
              : _buildPatrolList(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _startNewPatrol,
        icon: const Icon(Icons.add_location),
        label: const Text('Start Patrol'),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.beach_access,
            size: 100,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            'No patrols yet',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the button below to start your first patrol',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildPatrolList() {
    return RefreshIndicator(
      onRefresh: _loadPatrols,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _patrols.length + 1, // +1 for stats card
        itemBuilder: (context, index) {
          if (index == 0) {
            return _buildStatsCard();
          }
          final patrol = _patrols[index - 1];
          return _buildPatrolCard(patrol);
        },
      ),
    );
  }

  Widget _buildStatsCard() {
    final totalPatrols = _patrols.length;
    final completedPatrols =
        _patrols.where((p) => p.endTime != null).length;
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
                _buildStatItem(
                  Icons.list_alt,
                  totalPatrols.toString(),
                  'Total Patrols',
                ),
                _buildStatItem(
                  Icons.check_circle,
                  completedPatrols.toString(),
                  'Completed',
                ),
                _buildStatItem(
                  Icons.straighten,
                  '${totalDistance.toStringAsFixed(1)} km',
                  'Distance',
                ),
                _buildStatItem(
                  Icons.cloud_upload,
                  pendingSync.toString(),
                  'Pending Sync',
                  color: pendingSync > 0 ? Colors.orange : Colors.green,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label,
      {Color? color}) {
    return Column(
      children: [
        Icon(icon, color: color ?? Theme.of(context).primaryColor),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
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
          backgroundColor: patrol.syncStatus == 'synced'
              ? Colors.green
              : Colors.orange,
          child: Icon(
            patrol.syncStatus == 'synced'
                ? Icons.cloud_done
                : Icons.cloud_upload,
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
            if (patrol.endTime != null) ...[
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(Icons.timer, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(_formatDuration(patrol.startTime, patrol.endTime)),
                ],
              ),
            ],
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          final result = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (context) => PatrolDetailScreen(patrol: patrol),
            ),
          );

          // If patrol was deleted, refresh the list
          if (result == true) {
            _loadPatrols();
          }
        },
      ),
    );
  }
}
