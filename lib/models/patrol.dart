class Patrol {
  final int? id;
  final DateTime startTime;
  final DateTime? endTime;
  final double? totalDistance;
  final String syncStatus; // 'pending', 'synced'
  final String? weather;
  final String? beachConditions;
  final String? notes;
  final int? serverId; // ID on the server after syncing

  Patrol({
    this.id,
    required this.startTime,
    this.endTime,
    this.totalDistance,
    this.syncStatus = 'pending',
    this.weather,
    this.beachConditions,
    this.notes,
    this.serverId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime?.toIso8601String(),
      'total_distance': totalDistance,
      'sync_status': syncStatus,
      'weather': weather,
      'beach_conditions': beachConditions,
      'notes': notes,
      'server_id': serverId,
    };
  }

  factory Patrol.fromMap(Map<String, dynamic> map) {
    return Patrol(
      id: map['id'] as int?,
      startTime: DateTime.parse(map['start_time'] as String),
      endTime: map['end_time'] != null
          ? DateTime.parse(map['end_time'] as String)
          : null,
      totalDistance: map['total_distance'] as double?,
      syncStatus: map['sync_status'] as String? ?? 'pending',
      weather: map['weather'] as String?,
      beachConditions: map['beach_conditions'] as String?,
      notes: map['notes'] as String?,
      serverId: map['server_id'] as int?,
    );
  }

  Patrol copyWith({
    int? id,
    DateTime? startTime,
    DateTime? endTime,
    double? totalDistance,
    String? syncStatus,
    String? weather,
    String? beachConditions,
    String? notes,
    int? serverId,
  }) {
    return Patrol(
      id: id ?? this.id,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      totalDistance: totalDistance ?? this.totalDistance,
      syncStatus: syncStatus ?? this.syncStatus,
      weather: weather ?? this.weather,
      beachConditions: beachConditions ?? this.beachConditions,
      notes: notes ?? this.notes,
      serverId: serverId ?? this.serverId,
    );
  }
}
