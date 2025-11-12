class Food {
  final int? id;
  final String name;
  final int? calories;
  final String description;
  final String portion;
  final int? gi;
  final int? fiber;
  final String imageUrl; // Pastikan field ini sesuai
  final String referenceUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<String> mealTime;
  final Map<String, int> macro;

  Food({
    required this.id,
    required this.name,
    required this.calories,
    required this.description,
    required this.portion,
    required this.gi,
    required this.fiber,
    required this.imageUrl,
    required this.referenceUrl,
    required this.createdAt,
    required this.updatedAt,
    required this.mealTime,
    required this.macro,
  });

  factory Food.fromJson(Map<String, dynamic> json) {
    return Food(
      id: json['id'] as int?,
      name: json['name'] as String? ?? 'Unknown',
      calories: json['calories'] as int? ?? 0,
      description: json['description'] as String? ?? 'No description',
      portion: json['portion'] as String? ?? 'Unknown',
      gi: json['gi'] as int? ?? 0,
      fiber: json['fiber'] as int? ?? 0,
      imageUrl: json['image_url'] as String? ?? '', // Pastikan kunci 'image_url' sesuai
      referenceUrl: json['reference_url'] as String? ?? '',
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'] as String) : null,
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at'] as String) : null,
      mealTime: (json['meal_time'] as List<dynamic>?)?.cast<String>() ?? [],
      macro: (json['macro'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(key, (value as num?)?.toInt() ?? 0),
          ) ?? {'c': 0, 'p': 0, 'f': 0},
    );
  }
}