class HistoryEntry {
  final int id;
  final String gender;
  final int age;
  final double weight;
  final double height;
  final String activity;
  final String goal;
  final double bmi;
  final String statusBmi;
  final Map<String, dynamic> macronutrientNeeds;
  final DateTime date;

  HistoryEntry({
    required this.id,
    required this.gender,
    required this.age,
    required this.weight,
    required this.height,
    required this.activity,
    required this.goal,
    required this.bmi,
    required this.statusBmi,
    required this.macronutrientNeeds,
    required this.date,
  });

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    return HistoryEntry(
      id: json['id'] as int,
      gender: json['gender'] as String,
      age: json['age'] as int,
      weight: (json['weight'] as num).toDouble(),
      height: (json['height'] as num).toDouble(),
      activity: json['activity'] as String,
      goal: json['goal'] as String,
      bmi: (json['bmi'] as num).toDouble(),
      statusBmi: json['status_bmi'] as String,
      macronutrientNeeds: json['macronutrient_needs'] as Map<String, dynamic>,
      date: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'gender': gender,
      'age': age,
      'weight': weight,
      'height': height,
      'activity': activity,
      'goal': goal,
      'bmi': bmi,
      'status_bmi': statusBmi,
      'macronutrient_needs': macronutrientNeeds,
      'created_at': date.toIso8601String(),
    };
  }
}