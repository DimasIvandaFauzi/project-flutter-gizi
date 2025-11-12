import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:apk_gizi/data/models/history_entry.dart' as history_model;
import 'package:apk_gizi/services/auth_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:percent_indicator/percent_indicator.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> with SingleTickerProviderStateMixin {
  List<history_model.HistoryEntry> _history = [];
  bool _isLoading = true;
  String? _errorMessage;
  late AnimationController _controller;

  static const _baseUrl = 'http://127.0.0.1:8000/api';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fetchHistory();
  }

  Future<void> _fetchHistory() async {
    try {
      final token = await AuthService.instance.getToken();
      if (token == null) {
        throw Exception('Token tidak ditemukan. Silakan login kembali.');
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/history'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Gagal mengambil data history: ${response.statusCode}');
      }

      final jsonResponse = jsonDecode(response.body);
      final List<dynamic> historyData = jsonResponse['data'];
      final history = historyData
          .map((json) => history_model.HistoryEntry.fromJson(json))
          .toList();

      if (mounted) {
        setState(() {
          _history = history;
          _isLoading = false;
        });
        _controller.forward();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error fetching history: $e');
      }
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Gagal memuat history: $e';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_errorMessage!)),
        );
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(
          'Riwayat Perhitungan',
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
              : _history.isEmpty
                  ? const Center(child: Text('Belum ada riwayat perhitungan'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _history.length,
                      itemBuilder: (context, index) {
                        final entry = _history[index];
                        return AnimatedBuilder(
                          animation: _controller,
                          builder: (context, child) => FractionalTranslation(
                            translation: Offset(0, (1 - _controller.value) * 0.3),
                            child: Opacity(opacity: _controller.value, child: child),
                          ),
                          child: _buildHistoryCard(entry),
                        );
                      },
                    ),
    );
  }

  Widget _buildHistoryCard(history_model.HistoryEntry entry) {
    final dateFormat = DateFormat('dd MMMM yyyy, HH:mm', 'id_ID');
    final formattedDate = dateFormat.format(entry.date);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  formattedDate,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.share, color: Colors.purple),
                  onPressed: () {
                    // TODO: Share functionality
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildInfoRow(Icons.person, entry.gender),
                const SizedBox(width: 16),
                _buildInfoRow(Icons.calendar_today, "${entry.age} tahun"),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildInfoRow(Icons.height, "${entry.height} cm"),
                const SizedBox(width: 16),
                _buildInfoRow(Icons.monitor_weight, "${entry.weight} kg"),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildElevatedInfoCard(
                    icon: Icons.fitness_center,
                    iconColor: Colors.blue.shade700,
                    label: "Aktivitas",
                    value: entry.activity,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildElevatedInfoCard(
                    icon: Icons.flag,
                    iconColor: Colors.orange.shade700,
                    label: "Target",
                    value: entry.goal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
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
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "BMI",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "${entry.bmi.toStringAsFixed(1)} (${entry.statusBmi})",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Pembagian Makronutrien",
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
                  child: _buildMacroCard(
                    name: "Karbohidrat",
                    amount: (entry.macronutrientNeeds['carbs'] ?? 0).round(),
                    percentage: ((entry.macronutrientNeeds['carbs'] ?? 0) * 4 /
                            ((entry.macronutrientNeeds['carbs'] ?? 0) * 4 +
                                (entry.macronutrientNeeds['protein'] ?? 0) * 4 +
                                (entry.macronutrientNeeds['fat'] ?? 0) * 9) *
                            100)
                        .round(),
                    color: Colors.amber,
                    icon: Icons.grain,
                  ),
                ),
                Expanded(
                  child: _buildMacroCard(
                    name: "Protein",
                    amount: (entry.macronutrientNeeds['protein'] ?? 0).round(),
                    percentage: ((entry.macronutrientNeeds['protein'] ?? 0) * 4 /
                            ((entry.macronutrientNeeds['carbs'] ?? 0) * 4 +
                                (entry.macronutrientNeeds['protein'] ?? 0) * 4 +
                                (entry.macronutrientNeeds['fat'] ?? 0) * 9) *
                            100)
                        .round(),
                    color: Colors.green,
                    icon: Icons.fitness_center,
                  ),
                ),
                Expanded(
                  child: _buildMacroCard(
                    name: "Lemak",
                    amount: (entry.macronutrientNeeds['fat'] ?? 0).round(),
                    percentage: ((entry.macronutrientNeeds['fat'] ?? 0) * 9 /
                            ((entry.macronutrientNeeds['carbs'] ?? 0) * 4 +
                                (entry.macronutrientNeeds['protein'] ?? 0) * 4 +
                                (entry.macronutrientNeeds['fat'] ?? 0) * 9) *
                            100)
                        .round(),
                    color: Colors.red[300]!,
                    icon: Icons.opacity,
                  ),
                ),
              ],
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
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade800,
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
                child: Icon(icon, color: color, size: 18),
              ),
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
}

class _ModernPatternPainter extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ModernPattern(),
      child: Container(),
    );
  }
}

class _ModernPattern extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.purple.withOpacity(0.1)
      ..style = PaintingStyle.fill;

    final path = Path();
    final width = size.width;
    final height = size.height;

    for (double i = 0; i < width; i += 20) {
      for (double j = 0; j < height; j += 20) {
        final x = i + 10 * sin(j / 20 * pi);
        final y = j + 10 * cos(i / 20 * pi);
        canvas.drawCircle(Offset(x, y), 3, paint);
      }
    }

    path.moveTo(0, 0);
    for (double i = 0; i < width; i += 10) {
      final x = i;
      final y = 10 * sin(i / 50 * pi) + 10 * sin(i / 30 * pi);
      path.lineTo(x, y);
    }
    path.lineTo(width, 0);
    path.lineTo(0, 0);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}