class Species {
  final String commonName;
  final String? scientificName;
  final String? category;
  final int? code;

  Species({
    required this.commonName,
    this.scientificName,
    this.category,
    this.code,
  });

  factory Species.fromCsv(List<String> row) {
    // Assuming CSV format: code, common_name, scientific_name, category
    return Species(
      code: row.isNotEmpty && row[0].isNotEmpty ? int.tryParse(row[0]) : null,
      commonName: row.length > 1 ? row[1].trim() : '',
      scientificName: row.length > 2 ? row[2].trim() : null,
      category: row.length > 3 ? row[3].trim() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'common_name': commonName,
      'scientific_name': scientificName,
      'category': category,
      'code': code,
    };
  }

  factory Species.fromMap(Map<String, dynamic> map) {
    return Species(
      commonName: map['common_name'] as String,
      scientificName: map['scientific_name'] as String?,
      category: map['category'] as String?,
      code: map['code'] as int?,
    );
  }

  @override
  String toString() {
    if (scientificName != null && scientificName!.isNotEmpty) {
      return '$commonName ($scientificName)';
    }
    return commonName;
  }
}
