import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';
import 'package:http_parser/http_parser.dart';
import '../models/patrol.dart';
import '../models/observation.dart';
import '../models/gps_point.dart';

class ApiService {
  static final ApiService instance = ApiService._init();
  ApiService._init();

  // Base URL - automatically configured based on environment
  // For iOS simulator: use http://localhost:8000
  // For Android emulator: use http://10.0.2.2:8000
  // For real device: uses IP address passed via --dart-define=API_HOST
  static const String baseUrl = const String.fromEnvironment(
    'API_HOST',
    defaultValue: 'localhost',
  ) == 'localhost'
      ? 'http://localhost:8000/api/v1'
      : 'http://${const String.fromEnvironment('API_HOST')}:8000/api/v1';

  // Device ID - can be set based on device info
  String get deviceId => Platform.isIOS ? 'ios-device' : 'android-device';

  Future<int?> uploadPatrol(Patrol patrol) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/patrols/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'device_id': deviceId,
          'start_time': patrol.startTime.toIso8601String(),
          'end_time': patrol.endTime?.toIso8601String(),
          'total_distance': patrol.totalDistance,
          'weather': patrol.weather,
          'notes': patrol.notes,
        }),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return data['id'] as int;
      } else {
        print('Failed to upload patrol: ${response.statusCode}');
        print('Response: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error uploading patrol: $e');
      return null;
    }
  }

  Future<bool> uploadGpsPoints(int patrolId, List<GpsPoint> gpsPoints) async {
    try {
      final pointsData = gpsPoints.map((point) => {
        'patrol_id': patrolId,
        'latitude': point.latitude,
        'longitude': point.longitude,
        'accuracy': point.accuracy,
        'altitude': point.altitude,
        'speed': point.speed,
        'timestamp': point.timestamp.toIso8601String(),
      }).toList();

      final response = await http.post(
        Uri.parse('$baseUrl/patrols/$patrolId/gps'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(pointsData),
      );

      if (response.statusCode == 201) {
        print('Successfully uploaded ${gpsPoints.length} GPS points');
        return true;
      } else {
        print('Failed to upload GPS points: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('Error uploading GPS points: $e');
      return false;
    }
  }

  Future<bool> uploadObservations(List<Observation> observations, int serverPatrolId) async {
    try {
      final observationsData = observations.map((obs) => {
        'patrol_id': serverPatrolId,
        'species': obs.species,
        'count': obs.count,
        'condition': obs.condition,
        'notes': obs.notes,
        'latitude': obs.latitude,
        'longitude': obs.longitude,
        'timestamp': obs.timestamp.toIso8601String(),
        'photo_path': obs.photoPath,
      }).toList();

      final response = await http.post(
        Uri.parse('$baseUrl/observations/bulk'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(observationsData),
      );

      if (response.statusCode == 201) {
        print('Successfully uploaded ${observations.length} observations');
        return true;
      } else {
        print('Failed to upload observations: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('Error uploading observations: $e');
      return false;
    }
  }

  Future<String?> uploadPhoto(String filePath) async {
    try {
      print('Attempting to upload photo: $filePath');

      final file = File(filePath);
      if (!await file.exists()) {
        print('ERROR: Photo file does not exist: $filePath');
        return null;
      }

      print('File exists, size: ${await file.length()} bytes');

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/photos/upload'),
      );

      // Detect MIME type from file extension
      final mimeType = lookupMimeType(filePath) ?? 'image/jpeg';
      print('Detected MIME type: $mimeType');

      // Parse MIME type into type and subtype
      final mimeTypeParts = mimeType.split('/');

      // Add file with explicit content type
      final multipartFile = await http.MultipartFile.fromPath(
        'file',
        filePath,
        contentType: MediaType(mimeTypeParts[0], mimeTypeParts[1]),
      );

      print('Uploading file: ${multipartFile.filename}, type: ${multipartFile.contentType}');
      request.files.add(multipartFile);

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      print('Photo upload response: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('Photo uploaded successfully: ${data['filename']}');
        return data['filename'] as String;
      } else {
        print('Failed to upload photo: ${response.statusCode}');
        print('Error response: ${response.body}');
        return null;
      }
    } catch (e, stackTrace) {
      print('Error uploading photo: $e');
      print('Stack trace: $stackTrace');
      return null;
    }
  }

  Future<bool> checkConnection() async {
    try {
      final response = await http.get(
        Uri.parse('${baseUrl.replaceAll('/api/v1', '')}/health'),
      ).timeout(const Duration(seconds: 5));

      return response.statusCode == 200;
    } catch (e) {
      print('API connection check failed: $e');
      return false;
    }
  }

  Future<bool> deletePatrol(int serverPatrolId) async {
    try {
      print('Deleting patrol from server: $serverPatrolId');

      final response = await http.delete(
        Uri.parse('$baseUrl/patrols/$serverPatrolId'),
      );

      print('Delete patrol response: ${response.statusCode}');

      if (response.statusCode == 204 || response.statusCode == 200) {
        print('Patrol deleted successfully from server');
        return true;
      } else {
        print('Failed to delete patrol: ${response.statusCode}');
        print('Response: ${response.body}');
        return false;
      }
    } catch (e) {
      print('Error deleting patrol from server: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>?> getLeaderboard() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/patrols/stats/leaderboard'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        print('Failed to get leaderboard: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Error getting leaderboard: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getDeviceStats(String deviceId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/patrols/stats/device/$deviceId'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        print('Failed to get device stats: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Error getting device stats: $e');
      return null;
    }
  }
}
