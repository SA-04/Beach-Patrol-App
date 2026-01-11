class Observation {
  final int? id;
  final int patrolId;
  final String species;
  final int count;
  final String? notes;
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final String? condition; // e.g., "fresh", "decomposed"
  final String? photoPath;

  Observation({
    this.id,
    required this.patrolId,
    required this.species,
    required this.count,
    this.notes,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.condition,
    this.photoPath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patrol_id': patrolId,
      'species': species,
      'count': count,
      'notes': notes,
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp.toIso8601String(),
      'condition': condition,
      'photo_path': photoPath,
    };
  }

  factory Observation.fromMap(Map<String, dynamic> map) {
    return Observation(
      id: map['id'] as int?,
      patrolId: map['patrol_id'] as int,
      species: map['species'] as String,
      count: map['count'] as int,
      notes: map['notes'] as String?,
      latitude: map['latitude'] as double,
      longitude: map['longitude'] as double,
      timestamp: DateTime.parse(map['timestamp'] as String),
      condition: map['condition'] as String?,
      photoPath: map['photo_path'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'patrol_id': patrolId,
      'species': species,
      'count': count,
      'notes': notes,
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp.toIso8601String(),
      'condition': condition,
    };
  }
}
