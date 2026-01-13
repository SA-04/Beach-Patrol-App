import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  static final ConnectivityService instance = ConnectivityService._init();
  ConnectivityService._init();

  final Connectivity _connectivity = Connectivity();
  StreamController<bool>? _connectionStatusController;

  Stream<bool> get onConnectivityChanged {
    _connectionStatusController ??= StreamController<bool>.broadcast();
    return _connectionStatusController!.stream;
  }

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _wasConnected = false;

  /// Initialize connectivity monitoring
  /// Returns a stream that emits true when connection is restored from offline state
  void startMonitoring(Function(bool isConnected) onConnectionChange) {
    _subscription = _connectivity.onConnectivityChanged.listen(
      (List<ConnectivityResult> results) async {
        final isConnected = await hasInternetConnection(results);

        // Only trigger callback when transitioning from offline to online
        if (isConnected && !_wasConnected) {
          print('Internet connection restored');
          _connectionStatusController?.add(true);
          onConnectionChange(true);
        } else if (!isConnected && _wasConnected) {
          print('Internet connection lost');
          _connectionStatusController?.add(false);
          onConnectionChange(false);
        }

        _wasConnected = isConnected;
      },
    );

    // Check initial connectivity status
    checkConnectivity().then((isConnected) {
      _wasConnected = isConnected;
    });
  }

  /// Stop monitoring connectivity
  void stopMonitoring() {
    _subscription?.cancel();
    _subscription = null;
  }

  /// Check current connectivity status
  Future<bool> checkConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return await hasInternetConnection(results);
    } catch (e) {
      print('Error checking connectivity: $e');
      return false;
    }
  }

  /// Determine if there's internet connection based on connectivity results
  Future<bool> hasInternetConnection(List<ConnectivityResult> results) async {
    // No connection if list is empty or contains only none
    if (results.isEmpty ||
        (results.length == 1 && results.first == ConnectivityResult.none)) {
      return false;
    }

    // Has connection if any result is not none
    return results.any((result) => result != ConnectivityResult.none);
  }

  void dispose() {
    stopMonitoring();
    _connectionStatusController?.close();
    _connectionStatusController = null;
  }
}
