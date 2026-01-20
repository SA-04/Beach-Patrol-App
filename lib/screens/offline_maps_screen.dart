import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:math' as math;

class OfflineMapsScreen extends StatefulWidget {
  const OfflineMapsScreen({super.key});

  @override
  State<OfflineMapsScreen> createState() => _OfflineMapsScreenState();
}

class _OfflineMapsScreenState extends State<OfflineMapsScreen> {
  final MapController _mapController = MapController();
  LatLng? _currentLocation;
  LatLngBounds? _selectedBounds;
  bool _isSelecting = false;
  double _estimatedSizeMB = 0;
  bool _isDownloading = false;
  double _downloadProgress = 0;
  List<DownloadedRegion> _downloadedRegions = [];

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _loadDownloadedRegions();
  }

  Future<void> _checkCacheStats() async {
    try {
      final store = FMTCStore('mapCache');
      final length = await store.stats.length;
      final size = await store.stats.size;
      print('Cache stats - Tiles: $length, Size: ${(size / 1024 / 1024).toStringAsFixed(2)} MB');
    } catch (e) {
      print('Error checking cache stats: $e');
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition();
      setState(() {
        _currentLocation = LatLng(position.latitude, position.longitude);
      });
    } catch (e) {
      print('Error getting location: $e');
      // Default to Wellington, NZ if location fails
      setState(() {
        _currentLocation = LatLng(-41.2865, 174.7762);
      });
    }
  }

  Future<void> _loadDownloadedRegions() async {
    // TODO: Load saved regions from persistent storage
    setState(() {
      _downloadedRegions = [];
    });
  }

  void _startSelection() {
    if (_currentLocation == null) return;

    // Create initial selection area (5km x 5km around current location)
    final center = _currentLocation!;
    final distance = 0.025; // approximately 2.5 km

    setState(() {
      _selectedBounds = LatLngBounds(
        LatLng(center.latitude - distance, center.longitude - distance),
        LatLng(center.latitude + distance, center.longitude + distance),
      );
      _isSelecting = true;
      _calculateSize();
    });
  }

  void _calculateSize() {
    if (_selectedBounds == null) return;

    // Rough estimation: tiles at zoom 11-18
    final bounds = _selectedBounds!;
    final latDiff = (bounds.north - bounds.south).abs();
    final lngDiff = (bounds.east - bounds.west).abs();
    final area = latDiff * lngDiff;

    // Rough calculation: ~15KB per tile, zoom levels 11-18
    // This is a simplified estimate
    const zoomLevels = 8; // 11 to 18
    final tilesPerLevel = (area * 10000).toInt(); // rough estimate
    final totalTiles = tilesPerLevel * zoomLevels;
    final sizeMB = (totalTiles * 15) / 1024; // KB to MB

    setState(() {
      _estimatedSizeMB = sizeMB;
    });
  }

  Future<void> _downloadArea() async {
    if (_selectedBounds == null) return;

    setState(() {
      _isDownloading = true;
      _downloadProgress = 0;
    });

    try {
      print('Starting download for bounds: $_selectedBounds');

      final region = RectangleRegion(_selectedBounds!);
      final downloadableRegion = region.toDownloadable(
        minZoom: 11,
        maxZoom: 18,
        options: TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.beach_patrol_app',
          maxNativeZoom: 19,
          maxZoom: 18,
        ),
      );

      final store = FMTCStore('mapCache');

      int tilesDownloaded = 0;
      await for (final progress in store.download.startForeground(
        region: downloadableRegion,
        parallelThreads: 10,
        maxBufferLength: 50,
      )) {
        tilesDownloaded = progress.successfulTiles;
        print('Download progress: ${progress.percentageProgress}% - ${progress.successfulTiles} tiles');

        setState(() {
          _downloadProgress = progress.percentageProgress / 100;
        });
      }

      print('Download complete! Total tiles: $tilesDownloaded');

      // Verify tiles were saved
      final length = await store.stats.length;
      print('Store now contains: $length tiles');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Downloaded $tilesDownloaded tiles successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        setState(() {
          _isDownloading = false;
          _isSelecting = false;
          _selectedBounds = null;
        });

        await _loadDownloadedRegions();
      }
    } catch (e, stackTrace) {
      print('Download error: $e');
      print('Stack trace: $stackTrace');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Download failed: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
      setState(() {
        _isDownloading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline Maps'),
        backgroundColor: const Color(0xFF2196F3),
        foregroundColor: Colors.white,
      ),
      body: _currentLocation == null
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _currentLocation!,
                    initialZoom: 12.0,
                    minZoom: 10.0,
                    maxZoom: 18.0,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all,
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
                    // Selection rectangle overlay
                    if (_selectedBounds != null)
                      PolygonLayer(
                        polygons: [
                          Polygon(
                            points: [
                              LatLng(_selectedBounds!.south, _selectedBounds!.west),
                              LatLng(_selectedBounds!.north, _selectedBounds!.west),
                              LatLng(_selectedBounds!.north, _selectedBounds!.east),
                              LatLng(_selectedBounds!.south, _selectedBounds!.east),
                            ],
                            color: Colors.blue.withOpacity(0.2),
                            borderColor: Colors.blue,
                            borderStrokeWidth: 3,
                            isFilled: true,
                          ),
                        ],
                      ),
                  ],
                ),

                // Bottom sheet with controls
                if (!_isDownloading)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _buildBottomSheet(),
                  ),

                // Download progress overlay
                if (_isDownloading)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _buildDownloadProgress(),
                  ),
              ],
            ),
    );
  }

  Widget _buildBottomSheet() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!_isSelecting) ...[
                  const Text(
                    'Download Offline Map',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Select an area to download for offline use',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _startSelection,
                      icon: const Icon(Icons.add_location),
                      label: const Text('Select Area'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2196F3),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Selected Area',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _isSelecting = false;
                            _selectedBounds = null;
                          });
                        },
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.storage, color: Color(0xFF2196F3)),
                        const SizedBox(width: 12),
                        Text(
                          'Estimated size: ${_estimatedSizeMB.toStringAsFixed(1)} MB',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_estimatedSizeMB > 200) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.warning, color: Colors.orange, size: 16),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Large download - may take 10+ minutes',
                              style: TextStyle(color: Colors.orange, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _downloadArea,
                      icon: const Icon(Icons.download),
                      label: const Text('Download'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2196F3),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],

                // Downloaded regions list
                if (_downloadedRegions.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),
                  const Text(
                    'Downloaded Maps',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._downloadedRegions.map((region) => _buildRegionCard(region)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadProgress() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Downloading Map...',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: _downloadProgress,
            backgroundColor: Colors.grey[200],
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF2196F3)),
            minHeight: 8,
          ),
          const SizedBox(height: 12),
          Text(
            '${(_downloadProgress * 100).toStringAsFixed(0)}%',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegionCard(DownloadedRegion region) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.map, color: Color(0xFF2196F3)),
        title: Text(region.name),
        subtitle: Text('${region.sizeMB.toStringAsFixed(1)} MB'),
        trailing: IconButton(
          icon: const Icon(Icons.delete, color: Colors.red),
          onPressed: () => _deleteRegion(region),
        ),
      ),
    );
  }

  Future<void> _deleteRegion(DownloadedRegion region) async {
    // TODO: Implement delete functionality
  }

  Future<void> _clearCache() async {
    try {
      final store = FMTCStore('mapCache');

      // Reset the store (clears all tiles but keeps the store structure)
      await store.manage.reset();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cache cleared successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('Error clearing cache: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to clear cache: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }
}

class DownloadedRegion {
  final String name;
  final double sizeMB;
  final DateTime downloadDate;

  DownloadedRegion({
    required this.name,
    required this.sizeMB,
    required this.downloadDate,
  });
}
