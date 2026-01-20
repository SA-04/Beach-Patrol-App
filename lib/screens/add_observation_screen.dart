import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import '../models/observation.dart';
import '../models/species.dart';
import '../services/database_helper.dart';
import '../services/species_service.dart';

class AddObservationScreen extends StatefulWidget {
  final int patrolId;
  final double latitude;
  final double longitude;

  const AddObservationScreen({
    super.key,
    required this.patrolId,
    required this.latitude,
    required this.longitude,
  });

  @override
  State<AddObservationScreen> createState() => _AddObservationScreenState();
}

class _AddObservationScreenState extends State<AddObservationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();
  final _imagePicker = ImagePicker();

  String _selectedSpecies = '';
  int _count = 1;
  String? _condition;
  XFile? _capturedImage;
  List<Species> _allSpecies = [];
  bool _isLoadingSpecies = true;

  final List<String> _conditions = [
    'Fresh',
    'Moderate decomposition',
    'Advanced decomposition',
    'Skeleton only',
  ];

  @override
  void initState() {
    super.initState();
    _loadSpecies();
  }

  Future<void> _loadSpecies() async {
    try {
      final species = await SpeciesService.instance.loadSpecies();
      setState(() {
        _allSpecies = species;
        _isLoadingSpecies = false;
      });
    } catch (e) {
      setState(() => _isLoadingSpecies = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading species: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _capturePhoto() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (photo != null) {
        setState(() {
          _capturedImage = photo;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error capturing photo: $e')),
        );
      }
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (photo != null) {
        setState(() {
          _capturedImage = photo;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error selecting photo: $e')),
        );
      }
    }
  }

  Future<String?> _saveImage(XFile image) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}${path.extension(image.path)}';
      final savedPath = path.join(appDir.path, 'observations', fileName);

      final directory = Directory(path.dirname(savedPath));
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      await File(image.path).copy(savedPath);
      return savedPath;
    } catch (e) {
      print('Error saving image: $e');
      return null;
    }
  }

  Future<void> _saveObservation() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedSpecies.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a species')),
      );
      return;
    }

    // Save image if captured
    String? photoPath;
    if (_capturedImage != null) {
      photoPath = await _saveImage(_capturedImage!);
      if (photoPath == null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Warning: Failed to save photo')),
        );
      }
    }

    // Create observation
    final observation = Observation(
      patrolId: widget.patrolId,
      species: _selectedSpecies,
      count: _count,
      notes: _notesController.text.isNotEmpty ? _notesController.text : null,
      latitude: widget.latitude,
      longitude: widget.longitude,
      timestamp: DateTime.now(),
      condition: _condition,
      photoPath: photoPath,
    );

    try {
      final id = await DatabaseHelper.instance.createObservation(observation);
      final savedObservation = observation.copyWith(id: id);

      if (mounted) {
        Navigator.pop(context, savedObservation);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving observation: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Observation'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _saveObservation,
            tooltip: 'Save',
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildPhotoSection(),
            const SizedBox(height: 24),
            _buildSpeciesSection(),
            const SizedBox(height: 24),
            _buildCountSection(),
            const SizedBox(height: 24),
            _buildConditionSection(),
            const SizedBox(height: 24),
            _buildNotesSection(),
            const SizedBox(height: 24),
            _buildLocationInfo(),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _saveObservation,
              icon: const Icon(Icons.save),
              label: const Text('Save Observation'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Photo',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            if (_capturedImage != null)
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(_capturedImage!.path),
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _capturedImage = null),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              )
            else
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _capturePhoto,
                          icon: const Icon(Icons.camera_alt),
                          label: const Text('Take Photo'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickFromGallery,
                          icon: const Icon(Icons.photo_library),
                          label: const Text('From Gallery'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Photo is optional but recommended for verification',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeciesSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Species *',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            _isLoadingSpecies
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : DropdownButtonFormField<String>(
                    value: _selectedSpecies.isEmpty ? null : _selectedSpecies,
                    decoration: InputDecoration(
                      hintText: _allSpecies.isEmpty
                          ? 'No species loaded'
                          : 'Select species (${_allSpecies.length} available)',
                      prefixIcon: const Icon(Icons.pets),
                    ),
                    isExpanded: true,
                    items: _allSpecies.map((species) {
                      return DropdownMenuItem(
                        value: species.commonName,
                        child: Text(
                          species.commonName,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _selectedSpecies = value ?? '');
                    },
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildCountSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Count *',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filled(
                  onPressed: _count > 1
                      ? () => setState(() => _count--)
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                const SizedBox(width: 32),
                Text(
                  _count.toString(),
                  style: Theme.of(context).textTheme.displayMedium,
                ),
                const SizedBox(width: 32),
                IconButton.filled(
                  onPressed: () => setState(() => _count++),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConditionSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Condition',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ..._conditions.map((condition) {
              return RadioListTile<String>(
                title: Text(condition),
                value: condition,
                groupValue: _condition,
                onChanged: (value) => setState(() => _condition = value),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildNotesSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notes',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                hintText: 'Additional observations or details',
              ),
              maxLines: 4,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationInfo() {
    return Card(
      color: Colors.blue.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.location_on, color: Colors.blue),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Location',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Lat: ${widget.latitude.toStringAsFixed(6)}\n'
                    'Lng: ${widget.longitude.toStringAsFixed(6)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Extension to add copyWith for Observation
extension ObservationCopyWith on Observation {
  Observation copyWith({
    int? id,
    int? patrolId,
    String? species,
    int? count,
    String? notes,
    double? latitude,
    double? longitude,
    DateTime? timestamp,
    String? condition,
    String? photoPath,
  }) {
    return Observation(
      id: id ?? this.id,
      patrolId: patrolId ?? this.patrolId,
      species: species ?? this.species,
      count: count ?? this.count,
      notes: notes ?? this.notes,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timestamp: timestamp ?? this.timestamp,
      condition: condition ?? this.condition,
      photoPath: photoPath ?? this.photoPath,
    );
  }
}
