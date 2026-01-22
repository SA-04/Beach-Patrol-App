import '../models/patrol.dart';
import '../models/observation.dart';
import '../models/gps_point.dart';
import 'database_helper.dart';
import 'api_service.dart';

class SyncService {
  static final SyncService instance = SyncService._init();
  SyncService._init();

  final _db = DatabaseHelper.instance;
  final _api = ApiService.instance;

  bool _isSyncing = false;

  Future<SyncResult> syncPatrol(int patrolId) async {
    if (_isSyncing) {
      return SyncResult(
        success: false,
        message: 'Sync already in progress',
      );
    }

    _isSyncing = true;

    try {
      // Check API connection first
      final isConnected = await _api.checkConnection();
      if (!isConnected) {
        return SyncResult(
          success: false,
          message: 'Cannot connect to server. Please check your internet connection.',
        );
      }

      // Get patrol from local database
      final patrol = await _db.getPatrol(patrolId);
      if (patrol == null) {
        return SyncResult(
          success: false,
          message: 'Patrol not found',
        );
      }

      // Check if already synced
      if (patrol.syncStatus == 'synced') {
        return SyncResult(
          success: true,
          message: 'Patrol already synced',
        );
      }

      // 1. Upload patrol
      final serverPatrolId = await _api.uploadPatrol(patrol);
      if (serverPatrolId == null) {
        return SyncResult(
          success: false,
          message: 'Failed to upload patrol data',
        );
      }

      // 2. Upload GPS points
      final gpsPoints = await _db.getGpsPointsForPatrol(patrolId);
      if (gpsPoints.isNotEmpty) {
        final gpsSuccess = await _api.uploadGpsPoints(serverPatrolId, gpsPoints);
        if (!gpsSuccess) {
          return SyncResult(
            success: false,
            message: 'Failed to upload GPS points',
          );
        }
      }

      // 3. Upload observations
      final observations = await _db.getObservationsForPatrol(patrolId);
      if (observations.isNotEmpty) {
        // Upload photos first and update photo paths
        final updatedObservations = <Observation>[];
        for (var obs in observations) {
          if (obs.photoPath != null && obs.photoPath!.isNotEmpty && !obs.photoPath!.startsWith('uploads/')) {
            // Only upload if it's a local path (not already uploaded)
            print('Uploading photo: ${obs.photoPath}');
            final serverPhotoFilename = await _api.uploadPhoto(obs.photoPath!);
            if (serverPhotoFilename != null) {
              // Construct the server path (uploads/photos/filename)
              final serverPhotoPath = 'uploads/photos/$serverPhotoFilename';
              print('Photo uploaded successfully. Server path: $serverPhotoPath');

              // Update observation with server photo path
              obs = Observation(
                id: obs.id,
                patrolId: obs.patrolId,
                species: obs.species,
                count: obs.count,
                condition: obs.condition,
                notes: obs.notes,
                latitude: obs.latitude,
                longitude: obs.longitude,
                timestamp: obs.timestamp,
                photoPath: serverPhotoPath,
              );

              // Also update the local database with server path
              await _db.updateObservation(obs);
            } else {
              print('Failed to upload photo: ${obs.photoPath}');
            }
          }
          updatedObservations.add(obs);
        }

        final obsSuccess = await _api.uploadObservations(updatedObservations, serverPatrolId);
        if (!obsSuccess) {
          return SyncResult(
            success: false,
            message: 'Failed to upload observations',
          );
        }
      }

      // 4. Update local patrol sync status and store server ID
      await _db.updatePatrol(
        patrol.copyWith(
          syncStatus: 'synced',
          serverId: serverPatrolId,
        ),
      );

      return SyncResult(
        success: true,
        message: 'Successfully synced patrol with ${observations.length} observations and ${gpsPoints.length} GPS points',
      );

    } catch (e) {
      print('Sync error: $e');
      return SyncResult(
        success: false,
        message: 'Sync failed: ${e.toString()}',
      );
    } finally {
      _isSyncing = false;
    }
  }

  Future<SyncAllResult> syncAllPendingPatrols() async {
    final patrols = await _db.getAllPatrols();
    final pendingPatrols = patrols.where((p) => p.syncStatus == 'pending').toList();

    if (pendingPatrols.isEmpty) {
      return SyncAllResult(
        totalPatrols: 0,
        syncedPatrols: 0,
        failedPatrols: 0,
        message: 'No patrols to sync',
      );
    }

    int synced = 0;
    int failed = 0;
    final List<String> errors = [];

    for (final patrol in pendingPatrols) {
      final result = await syncPatrol(patrol.id!);
      if (result.success) {
        synced++;
      } else {
        failed++;
        errors.add('Patrol ${patrol.id}: ${result.message}');
      }
    }

    return SyncAllResult(
      totalPatrols: pendingPatrols.length,
      syncedPatrols: synced,
      failedPatrols: failed,
      message: synced == pendingPatrols.length
          ? 'All patrols synced successfully'
          : 'Synced $synced of ${pendingPatrols.length} patrols',
      errors: errors.isEmpty ? null : errors,
    );
  }
}

class SyncResult {
  final bool success;
  final String message;

  SyncResult({
    required this.success,
    required this.message,
  });
}

class SyncAllResult {
  final int totalPatrols;
  final int syncedPatrols;
  final int failedPatrols;
  final String message;
  final List<String>? errors;

  SyncAllResult({
    required this.totalPatrols,
    required this.syncedPatrols,
    required this.failedPatrols,
    required this.message,
    this.errors,
  });
}

