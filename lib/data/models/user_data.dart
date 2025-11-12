class UserData {
  final double bmi;
  final String statusBmi;
  final String gender;
  final int age;
  final double weight;
  final double height;
  final String activity;
  final String goal;
  final Map<String, int> macronutrientNeeds;

  UserData({
    required this.bmi,
    required this.statusBmi,
    required this.gender,
    required this.age,
    required this.weight,
    required this.height,
    required this.activity,
    required this.goal,
    required this.macronutrientNeeds,
  });

  factory UserData.fromMap(Map<String, dynamic> map) {
    return UserData(
      bmi: (map['bmi'] as num?)?.toDouble() ?? 0.0,
      statusBmi: map['status_bmi'] as String? ?? getBmiStatus((map['bmi'] as num?)?.toDouble() ?? 0.0), // Sesuaikan kunci dan fallback
      gender: map['gender'] as String? ?? 'Unknown',
      age: (map['age'] as num?)?.toInt() ?? 0,
      weight: (map['weight'] as num?)?.toDouble() ?? 0.0,
      height: (map['height'] as num?)?.toDouble() ?? 0.0,
      activity: map['activity'] as String? ?? 'Unknown',
      goal: map['goal'] as String? ?? 'Unknown',
      macronutrientNeeds: (map['macronutrient_needs'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(key, (value as num).toInt()),
          ) ?? {'protein': 0, 'carbs': 0, 'fat': 0},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bmi': bmi,
      'status_bmi': statusBmi, // Sesuaikan kunci
      'gender': gender,
      'age': age,
      'weight': weight,
      'height': height,
      'activity': activity,
      'goal': goal,
      'macronutrient_needs': macronutrientNeeds,
    };
  }

  static String getBmiStatus(double bmi) {
    if (bmi < 18.5) return 'Kekurangan Berat Badan';
    else if (bmi < 25) return 'Normal';
    else if (bmi < 30) return 'Kelebihan Berat Badan';
    else return 'Obesitas';
  }
}