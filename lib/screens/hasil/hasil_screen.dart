import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:apk_gizi/data/models/user_data.dart';
import 'package:apk_gizi/data/models/food.dart';
import 'package:apk_gizi/data/models/activity.dart';
import 'package:apk_gizi/services/auth_service.dart';
import 'package:google_fonts/google_fonts.dart';

class HasilScreen extends StatefulWidget {
  final UserData? userData;

  const HasilScreen({super.key, this.userData});

  @override
  State<HasilScreen> createState() => _HasilScreenState();
}

class _HasilScreenState extends State<HasilScreen> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  bool _isLoading = true;
  String? _errorMessage;
  List<Food> _foods = [];
  List<Activity> _activities = [];
  static const _baseUrl = 'http://127.0.0.1:8000/api'; // Sesuaikan dengan URL backend

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    if (widget.userData == null) {
      _handleError('Data pengguna tidak ditemukan');
      return;
    }

    _fetchFoodsAndActivities();
    print('UserData: ${widget.userData!.toJson()}'); // Debugging
  }

  Future<void> _fetchFoodsAndActivities() async {
    try {
      final token = await AuthService.instance.getToken();
      if (token == null) {
        throw Exception('Token tidak ditemukan. Silakan login kembali.');
      }

      final queryParams = {
        'bmi': widget.userData!.bmi.toString(),
        'goal': widget.userData!.goal.toLowerCase(),
        'activity': widget.userData!.activity.toLowerCase(),
      };

      final foodUri = Uri.parse('$_baseUrl/foods').replace(queryParameters: queryParams);
      final foodResponse = await http.get(
        foodUri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      print('Food Response: ${foodResponse.body}'); // Debugging

      final activityUri = Uri.parse('$_baseUrl/activities').replace(queryParameters: queryParams);
      final activityResponse = await http.get(
        activityUri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      print('Activity Response: ${activityResponse.body}'); // Debugging

      if (foodResponse.statusCode == 200) {
        final jsonResponse = jsonDecode(foodResponse.body);
        if (jsonResponse['status'] != 'success' || jsonResponse['data'] == null) {
          throw Exception('Respons makanan tidak valid');
        }
        final foodData = jsonResponse['data'] is List
            ? jsonResponse['data'] as List<dynamic>
            : (jsonResponse['data'] != null ? [jsonResponse['data']] : []);
        _foods = foodData.map((json) => Food.fromJson(json as Map<String, dynamic>)).toList();
        _foods = _filterFoods(_foods, widget.userData!.bmi, widget.userData!.goal, widget.userData!.activity);
      } else {
        throw Exception('Gagal mengambil data makanan: ${foodResponse.statusCode}');
      }

      if (activityResponse.statusCode == 200) {
        final jsonResponse = jsonDecode(activityResponse.body);
        if (jsonResponse['status'] != 'success' || jsonResponse['data'] == null) {
          throw Exception('Respons aktivitas tidak valid');
        }
        final activityData = jsonResponse['data'] is List
            ? jsonResponse['data'] as List<dynamic>
            : (jsonResponse['data'] != null ? [jsonResponse['data']] : []);
        _activities = activityData.map((json) => Activity.fromJson(json as Map<String, dynamic>)).toList();
        _activities = _filterActivities(_activities, widget.userData!.bmi, widget.userData!.goal, widget.userData!.activity);
      } else {
        throw Exception('Gagal mengambil data aktivitas: ${activityResponse.statusCode}');
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _ctrl.forward();
      }
    } catch (e) {
      _handleError('Gagal memuat saran: $e');
    }
  }

  List<Food> _filterFoods(List<Food> foods, double bmi, String goal, String activityLevel) {
    return foods.where((food) {
      final calories = food.calories ?? 0;
      final statusBmi = getBmiStatus(bmi);

      if (statusBmi == 'Kekurangan Berat Badan' && goal.toLowerCase() == 'meningkatkan berat badan') {
        return calories > 200;
      } else if ((statusBmi == 'Obesitas' || statusBmi == 'Kelebihan Berat Badan') && goal.toLowerCase() == 'menurunkan berat badan') {
        return calories < 150 && (food.fiber ?? 0) > 3;
      } else if (goal.toLowerCase() == 'menjaga berat badan') {
        return calories >= 150 && calories <= 250;
      }
      return true;
    }).toList();
  }

  List<Activity> _filterActivities(List<Activity> activities, double bmi, String goal, String activityLevel) {
    return activities.where((activity) {
      final intensity = activity.intensity ?? 0;
      final statusBmi = getBmiStatus(bmi);

      if ((statusBmi == 'Obesitas' || statusBmi == 'Kelebihan Berat Badan') && goal.toLowerCase() == 'menurunkan berat badan') {
        return activity.category.toLowerCase() == 'cardio' && intensity >= 2;
      } else if (statusBmi == 'Kekurangan Berat Badan' && goal.toLowerCase() == 'meningkatkan berat badan') {
        return activity.category.toLowerCase() == 'strength' && intensity <= 2;
      }

      if (activityLevel.toLowerCase() == 'rendah') {
        return intensity <= 1;
      } else if (activityLevel.toLowerCase() == 'tinggi') {
        return intensity >= 2;
      }
      return true;
    }).toList();
  }

  String getBmiStatus(double bmi) {
    if (bmi < 18.5) return 'Kekurangan Berat Badan';
    else if (bmi < 25) return 'Normal';
    else if (bmi < 30) return 'Kelebihan Berat Badan';
    else return 'Obesitas';
  }

  void _handleError(String message) {
    if (mounted) {
      setState(() {
        _isLoading = false;
        _errorMessage = message;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  IconData _getActivityIcon(String category) {
    switch (category.toLowerCase()) {
      case 'cardio':
        return Icons.directions_run;
      case 'strength':
        return Icons.fitness_center;
      case 'flexibility':
        return Icons.self_improvement;
      default:
        return Icons.directions_walk;
    }
  }

  String _getIntensityLabel(int? intensity) {
    switch (intensity ?? 0) {
      case 1:
        return 'Ringan';
      case 2:
        return 'Sedang';
      case 3:
        return 'Tinggi';
      default:
        return 'Sedang';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.userData == null) {
      return const Scaffold(
        body: Center(child: Text('Data pengguna tidak tersedia')),
      );
    }

    final carb = widget.userData!.macronutrientNeeds['carbs'] ?? 0;
    final prot = widget.userData!.macronutrientNeeds['protein'] ?? 0;
    final fat = widget.userData!.macronutrientNeeds['fat'] ?? 0;
    final totalC = (carb * 4) + (prot * 4) + (fat * 9);

    // Debugging status BMI
    if (widget.userData!.statusBmi == 'Unknown') {
      print('Status BMI Unknown, BMI: ${widget.userData!.bmi}, Calculated Status: ${getBmiStatus(widget.userData!.bmi)}');
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(
          'Hasil Perhitungan',
          style: GoogleFonts.poppins(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.purple,
        elevation: 0,
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSummary(totalC, widget.userData!.statusBmi),
                      const SizedBox(height: 16),
                      _buildMacros(carb, prot, fat),
                      const SizedBox(height: 24),
                      const Text(
                        'Saran Makanan',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _foods.isEmpty
                          ? const Center(child: Text('Tidak ada saran makanan yang sesuai.'))
                          : SizedBox(
                              height: 180,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                physics: const AlwaysScrollableScrollPhysics(),
                                clipBehavior: Clip.hardEdge,
                                itemCount: _foods.length,
                                itemBuilder: (_, i) {
                                  final food = _foods[i];
                                  // Ambil nama file dari image_url (tanpa folder food-images/)
                                  final imageName = food.imageUrl.split('/').last;
                                  final localImagePath = 'assets/images/$imageName';

                                  return AnimatedBuilder(
                                    animation: _ctrl,
                                    builder: (ctx, child) => FractionalTranslation(
                                      translation: Offset(0, (1 - _ctrl.value) * 0.3),
                                      child: Opacity(opacity: _ctrl.value, child: child),
                                    ),
                                    child: GestureDetector(
                                      onTap: () => _showFoodDetail(food),
                                      child: SizedBox(
                                        width: 160,
                                        child: Card(
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                          elevation: 2,
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              ClipRRect(
                                                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                                child: Image.asset(
                                                  localImagePath,
                                                  height: 90,
                                                  width: double.infinity,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (context, error, stackTrace) {
                                                    print('Error loading asset image: $error');
                                                    print('Stack trace: $stackTrace');
                                                    return Container(
                                                      height: 90,
                                                      color: Colors.grey.shade200,
                                                      child: const Center(
                                                        child: Icon(
                                                          Icons.restaurant,
                                                          size: 40,
                                                          color: Colors.grey,
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                              ),
                                              Padding(
                                                padding: const EdgeInsets.all(8.0),
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      food.name,
                                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '${food.calories ?? 0} kkal',
                                                      style: const TextStyle(fontSize: 12),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      food.description,
                                                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                      const SizedBox(height: 24),
                      const Text(
                        'Saran Aktivitas',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _activities.isEmpty
                          ? const Center(child: Text('Tidak ada saran aktivitas yang sesuai.'))
                          : Column(
                              children: _activities.map((activity) {
                                return AnimatedBuilder(
                                  animation: _ctrl,
                                  builder: (ctx, child) => FractionalTranslation(
                                    translation: Offset(0, (1 - _ctrl.value) * 0.3),
                                    child: Opacity(opacity: _ctrl.value, child: child),
                                  ),
                                  child: Card(
                                    margin: const EdgeInsets.symmetric(vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    elevation: 1,
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: Colors.purple.shade50,
                                        child: Text(
                                          '${activity.caloriesBurned ?? 0}',
                                          style: const TextStyle(
                                            color: Colors.purple,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      title: Text(activity.name),
                                      subtitle: Row(
                                        children: List.generate(
                                          activity.intensity ?? 0,
                                          (_) => const Icon(Icons.star, size: 14, color: Colors.amber),
                                        ),
                                      ),
                                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                                      onTap: () => _showActDetail(activity),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: ElevatedButton(
                          onPressed: () {
                            context.go('/home');
                          },
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 52),
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'Kembali ke Home',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildSummary(int totalC, String bmiStatus) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Colors.purple.shade50],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                AnimatedBuilder(
                  animation: _ctrl,
                  builder: (context, child) {
                    return CircularPercentIndicator(
                      radius: 65,
                      lineWidth: 10,
                      percent: (widget.userData!.bmi / 40).clamp(0, 1) * _ctrl.value,
                      center: FittedBox(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              widget.userData!.bmi.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: Colors.purple,
                              ),
                            ),
                            Text(
                              bmiStatus,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey.shade700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      progressColor: Colors.purple,
                      backgroundColor: Colors.purple.shade100,
                      circularStrokeCap: CircularStrokeCap.round,
                      animation: true,
                      animationDuration: 1000,
                    );
                  },
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Informasi Pribadi",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildInfoRow(Icons.person, widget.userData!.gender),
                      const SizedBox(height: 10),
                      _buildInfoRow(Icons.calendar_today, "${widget.userData!.age} tahun"),
                      const SizedBox(height: 10),
                      _buildInfoRow(Icons.height, "${widget.userData!.height} cm"),
                      const SizedBox(height: 10),
                      _buildInfoRow(Icons.monitor_weight, "${widget.userData!.weight} kg"),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildElevatedInfoCard(
                          icon: Icons.fitness_center,
                          iconColor: Colors.blue.shade700,
                          label: "Aktivitas",
                          value: widget.userData!.activity,
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: _buildElevatedInfoCard(
                          icon: Icons.flag,
                          iconColor: Colors.orange.shade700,
                          label: "Target",
                          value: widget.userData!.goal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  _buildCalorieIndicator(totalC),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.purple.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.purple, size: 16),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildElevatedInfoCard({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalorieIndicator(int totalC) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.purple.withOpacity(0.6),
            Colors.deepPurple.withOpacity(0.7),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Kebutuhan Kalori Harian",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: const [
                    Icon(
                      Icons.local_fire_department,
                      color: Colors.amber,
                      size: 16,
                    ),
                    SizedBox(width: 4),
                    Text(
                      "Kalori",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, child) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "${(totalC * _ctrl.value).round()}",
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const Text(
                    " kkal",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.white70,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMacros(int carb, int prot, int fat) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.deepPurple.withOpacity(0.4),
                  Colors.purple.withOpacity(0.7),
                ],
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: const Text(
              "Pembagian Makronutrien",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildMacroCard(
                        name: "Karbohidrat",
                        amount: carb,
                        percentage: ((carb * 4 / ((carb * 4) + (prot * 4) + (fat * 9))) * 100).round(),
                        color: Colors.amber,
                        icon: Icons.grain,
                      ),
                    ),
                    Expanded(
                      child: _buildMacroCard(
                        name: "Protein",
                        amount: prot,
                        percentage: ((prot * 4 / ((carb * 4) + (prot * 4) + (fat * 9))) * 100).round(),
                        color: Colors.green,
                        icon: Icons.fitness_center,
                      ),
                    ),
                    Expanded(
                      child: _buildMacroCard(
                        name: "Lemak",
                        amount: fat,
                        percentage: ((fat * 9 / ((carb * 4) + (prot * 4) + (fat * 9))) * 100).round(),
                        color: Colors.red[300]!,
                        icon: Icons.opacity,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                AnimatedBuilder(
                  animation: _ctrl,
                  builder: (context, child) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Stack(
                        children: [
                          Container(
                            height: 16,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          Row(
                            children: [
                              Expanded(
                                flex: ((carb * 4 / ((carb * 4) + (prot * 4) + (fat * 9))) * 100).round(),
                                child: Container(
                                  height: 16,
                                  width: double.infinity,
                                  decoration: const BoxDecoration(
                                    color: Colors.amber,
                                    borderRadius: BorderRadius.only(
                                      topLeft: Radius.circular(10),
                                      bottomLeft: Radius.circular(10),
                                    ),
                                  ),
                                  child: FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: _ctrl.value,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: ((prot * 4 / ((carb * 4) + (prot * 4) + (fat * 9))) * 100).round(),
                                child: Container(
                                  height: 16,
                                  width: double.infinity,
                                  color: Colors.green,
                                  child: FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: _ctrl.value,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: ((fat * 9 / ((carb * 4) + (prot * 4) + (fat * 9))) * 100).round(),
                                child: Container(
                                  height: 16,
                                  width: double.infinity,
                                  decoration: const BoxDecoration(
                                    color: Colors.redAccent,
                                    borderRadius: BorderRadius.only(
                                      topRight: Radius.circular(10),
                                      bottomRight: Radius.circular(10),
                                    ),
                                  ),
                                  child: FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: _ctrl.value,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildLegendItem(Colors.amber, "Karbohidrat"),
                    _buildLegendItem(Colors.green, "Protein"),
                    _buildLegendItem(Colors.red[300]!, "Lemak"),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMacroCard({
    required String name,
    required int amount,
    required int percentage,
    required Color color,
    required IconData icon,
  }) {
    return Card(
      elevation: 0,
      color: Colors.transparent,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            AnimatedBuilder(
              animation: _ctrl,
              builder: (context, child) {
                return CircularPercentIndicator(
                  radius: 30,
                  lineWidth: 6,
                  percent: percentage / 100 * _ctrl.value,
                  progressColor: color,
                  backgroundColor: Colors.grey.shade200,
                  circularStrokeCap: CircularStrokeCap.round,
                  animation: true,
                  animationDuration: 1200,
                  center: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 18),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            Text(
              name,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 3),
            Text(
              "$amount g",
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                "$percentage%",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: color.withOpacity(0.8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
        ),
      ],
    );
  }

  void _showFoodDetail(Food food) {
    if (!mounted) return;
    // Ambil nama file dari image_url (tanpa folder food-images/)
    final imageName = food.imageUrl.split('/').last;
    final localImagePath = 'assets/images/$imageName';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.25,
        maxChildSize: 0.85,
        expand: false,
        builder: (_, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  Container(
                    height: 160,
                    child: Image.asset(
                      localImagePath,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: 160,
                      errorBuilder: (context, error, stackTrace) {
                        print('Error loading asset image: $error');
                        print('Stack trace: $stackTrace');
                        return Container(
                          color: Colors.grey.shade200,
                          child: const Center(
                            child: Icon(
                              Icons.restaurant,
                              size: 60,
                              color: Colors.grey,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Positioned(
                    top: 16,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 16,
                    left: 20,
                    right: 20,
                    child: Text(
                      food.name,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            offset: Offset(0, 1),
                            blurRadius: 3.0,
                            color: Color.fromARGB(150, 0, 0, 0),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildInfoCard(
                              icon: Icons.local_fire_department,
                              iconColor: Colors.deepOrange,
                              label: 'Kalori',
                              value: '${food.calories ?? 0} kkal',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildInfoCard(
                              icon: Icons.restaurant,
                              iconColor: Colors.purple,
                              label: 'Porsi',
                              value: food.portion,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.access_time, color: Colors.purple),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Waktu Konsumsi',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  Text(
                                    food.mealTime.join(', '),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Komposisi Makro',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildMacroItem(
                              label: 'Karbohidrat',
                              percentage: food.macro['c'] ?? 0,
                              color: Colors.amber,
                            ),
                          ),
                          Expanded(
                            child: _buildMacroItem(
                              label: 'Protein',
                              percentage: food.macro['p'] ?? 0,
                              color: Colors.green,
                            ),
                          ),
                          Expanded(
                            child: _buildMacroItem(
                              label: 'Lemak',
                              percentage: food.macro['f'] ?? 0,
                              color: Colors.red[300]!,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Informasi Tambahan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildInfoCard(
                              icon: Icons.timeline,
                              iconColor: Colors.blue,
                              label: 'Indeks Glikemik',
                              value: 'GI ${food.gi ?? 0}',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildInfoCard(
                              icon: Icons.eco,
                              iconColor: Colors.green,
                              label: 'Kandungan Serat',
                              value: '${food.fiber ?? 0} g',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Tentang Makanan Ini',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Text(
                          food.description,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.6,
                            color: Colors.black87,
                          ),
                          textAlign: TextAlign.justify,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52),
                        backgroundColor: Colors.purple,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Tutup',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        context.go('/home');
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52),
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Kembali ke Home',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showActDetail(Activity activity) {
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.25,
        maxChildSize: 0.85,
        expand: false,
        builder: (_, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  Container(
                    height: 140,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.indigo.withOpacity(0.7),
                          Colors.purple.withOpacity(0.6),
                        ],
                      ),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    child: Center(
                      child: Icon(
                        _getActivityIcon(activity.category),
                        size: 60,
                        color: Colors.white.withOpacity(0.7),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 16,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 16,
                    left: 20,
                    right: 20,
                    child: Text(
                      activity.name,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            offset: Offset(0, 1),
                            blurRadius: 3.0,
                            color: Color.fromARGB(150, 0, 0, 0),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Positioned(
                    top: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _getActivityIcon(activity.category),
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            activity.category,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildInfoCard(
                              icon: Icons.local_fire_department,
                              iconColor: Colors.deepOrange,
                              label: 'Kalori Terbakar',
                              value: '${activity.caloriesBurned ?? 0} kkal',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildInfoCard(
                              icon: Icons.timer,
                              iconColor: Colors.blue,
                              label: 'Durasi',
                              value: activity.duration,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tingkat Intensitas',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                ...List.generate(
                                  3,
                                  (index) => Padding(
                                    padding: const EdgeInsets.only(right: 4),
                                    child: Icon(
                                      Icons.whatshot,
                                      size: 24,
                                      color: index < (activity.intensity ?? 0)
                                          ? Colors.amber
                                          : Colors.grey.shade300,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _getIntensityLabel(activity.intensity),
                                  style: TextStyle(
                                    color: Colors.grey.shade800,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Kelompok Otot',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: activity.muscleGroups.map<Widget>((muscle) => Chip(
                              label: Text(muscle),
                              backgroundColor: Colors.purple.shade50,
                              labelStyle: TextStyle(
                                color: Colors.purple.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                              visualDensity: const VisualDensity(horizontal: -1, vertical: -1),
                            )).toList(),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Peralatan yang Dibutuhkan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Column(
                        children: activity.equipment.map<Widget>((item) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle,
                                    color: Colors.green,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    item,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            )).toList(),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Cara Melakukan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Text(
                          activity.description,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.6,
                            color: Colors.black87,
                          ),
                          textAlign: TextAlign.justify,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52),
                        backgroundColor: Colors.purple,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Tutup',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        context.go('/home');
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52),
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Kembali ke Home',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMacroItem({
    required String label,
    required int percentage,
    required Color color,
  }) {
    return Card(
      elevation: 0,
      color: Colors.transparent,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            CircularPercentIndicator(
              radius: 30,
              lineWidth: 6,
              percent: percentage / 100,
              progressColor: color,
              backgroundColor: Colors.grey.shade200,
              circularStrokeCap: CircularStrokeCap.round,
              center: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$percentage g',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}