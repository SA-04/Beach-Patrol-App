import 'package:flutter/services.dart';
import '../models/species.dart';

class SpeciesService {
  static final SpeciesService instance = SpeciesService._init();
  List<Species>? _cachedSpecies;

  SpeciesService._init();

  Future<List<Species>> loadSpecies() async {
    // Return cached data if already loaded
    if (_cachedSpecies != null) {
      return _cachedSpecies!;
    }

    try {
      // Load CSV file from assets
      final csvString = await rootBundle.loadString('assets/data/bird-species-list.csv');

      // Parse CSV
      final lines = csvString.split('\n');
      final species = <Species>[];

      // Skip header row (index 0)
      for (int i = 1; i < lines.length; i++) {
        final line = lines[i].trim();
        if (line.isEmpty) continue;

        final parts = line.split(',');
        if (parts.length >= 2) {
          species.add(Species(
            commonName: parts[0].trim(),
            category: parts.length > 1 ? parts[1].trim() : null,
          ));
        }
      }

      // Sort alphabetically by common name
      species.sort((a, b) => a.commonName.compareTo(b.commonName));

      // Add "Unknown" option at the beginning
      species.insert(0, Species(
        commonName: 'Unknown / Unidentified',
        category: 'unknown',
      ));

      // Cache the loaded data
      _cachedSpecies = species;

      return species;
    } catch (e) {
      print('Error loading species data: $e');
      // Return fallback list if CSV fails to load
      return _getFallbackSpecies();
    }
  }

  List<Species> _getFallbackSpecies() {
    return [
      Species(commonName: 'Unknown / Unidentified', category: 'unknown'),
      Species(commonName: 'Yellow-eyed Penguin / Hoiho', category: 'penguin'),
      Species(commonName: 'Little Penguin / Kororā', category: 'penguin'),
      Species(commonName: 'Northern Royal Albatross / Toroa', category: 'albatross'),
      Species(commonName: 'Wandering Albatross', category: 'albatross'),
      Species(commonName: 'Sooty Shearwater / Tītī', category: 'shearwater'),
      Species(commonName: 'Australasian Gannet / Tākapu', category: 'gannet'),
      Species(commonName: 'White-faced Heron / Matuku Moana', category: 'heron'),
      Species(commonName: 'Variable Oystercatcher / Tōrea Pango', category: 'shorebird'),
      Species(commonName: 'Red-billed Gull / Tarāpunga', category: 'gull'),
      Species(commonName: 'Black-billed Gull / Tarāpuka', category: 'gull'),
      Species(commonName: 'Southern Black-backed Gull / Karoro', category: 'gull'),
      Species(commonName: 'White-fronted Tern / Tara', category: 'tern'),
      Species(commonName: 'Caspian Tern / Taranui', category: 'tern'),
    ];
  }

  // Get species by category
  Map<String, List<Species>> getSpeciesByCategory(List<Species> allSpecies) {
    final Map<String, List<Species>> categorized = {};

    for (final species in allSpecies) {
      final category = species.category ?? 'Other';
      if (!categorized.containsKey(category)) {
        categorized[category] = [];
      }
      categorized[category]!.add(species);
    }

    return categorized;
  }

  // Search species by name
  List<Species> searchSpecies(List<Species> allSpecies, String query) {
    if (query.isEmpty) return allSpecies;

    final lowerQuery = query.toLowerCase();
    return allSpecies.where((species) {
      return species.commonName.toLowerCase().contains(lowerQuery) ||
             (species.category?.toLowerCase().contains(lowerQuery) ?? false);
    }).toList();
  }
}
