class Activity {
  final int? id;  // Nullable
  final String name;
  final int? caloriesBurned;  // Nullable
  final String duration;
  final int? intensity;  // Nullable
  final String category;
  final List<String> muscleGroups;
  final List<String> equipment;
  final String description;
  final DateTime? createdAt;  // Nullable
  final DateTime? updatedAt;  // Nullable

  Activity({
    required this.id,
    required this.name,
    required this.caloriesBurned,
    required this.duration,
    required this.intensity,
    required this.category,
    required this.muscleGroups,
    required this.equipment,
    required this.description,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Activity.fromJson(Map<String, dynamic> json) {
    return Activity(
      id: json['id'] as int?,
      name: json['name'] as String? ?? 'Unknown',
      caloriesBurned: json['caloriesBurned'] as int? ?? (json['intensity'] as int? ?? 0) * 50, // Estimasi: 50 kalori per intensitas
      duration: json['duration'] as String? ?? 'Unknown',
      intensity: json['intensity'] as int? ?? 0,
      category: json['category'] as String? ?? 'Unknown',
      muscleGroups: (json['muscleGroups'] as List<dynamic>?)?.cast<String>() ?? [],
      equipment: (json['equipment'] as List<dynamic>?)?.cast<String>() ?? [],
      description: json['description'] as String? ?? 'No description',
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'] as String) : null,
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at'] as String) : null,
    );
  }
}