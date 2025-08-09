import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:fl_chart/fl_chart.dart';

// IMPORTANT: REPLACE THIS WITH YOUR MAC'S IP ADDRESS
const String YOUR_IP_ADDRESS = "192.168.16.186"; // Your IP address

class ResultsScreen extends StatefulWidget {
  final String extractedText;
  const ResultsScreen({super.key, required this.extractedText});

  @override
  _ResultsScreenState createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  Future<Map<String, dynamic>>? analysisResult;

  @override
  void initState() {
    super.initState();
    analysisResult = _getAnalysis();
  }

  Future<Map<String, dynamic>> _getAnalysis() async {
    final url = Uri.parse('http://$YOUR_IP_ADDRESS:5001/analyze');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'text': widget.extractedText}),
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return {'error': 'Server returned an error: ${response.statusCode}'};
      }
    } catch (e) {
      return {'error': 'Could not connect to the backend server.'};
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.green.shade50,
      appBar: AppBar(
        title: const Text("Your Report Analysis"),
        centerTitle: true,
        elevation: 0,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: analysisResult,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || (snapshot.data != null && snapshot.data!.containsKey('error'))) {
            return Center(
              child: Text(
                "Error: ${snapshot.data?['error'] ?? snapshot.error}",
                style: const TextStyle(color: Colors.red, fontSize: 16),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: Text("No analysis available."));
          }

          final data = snapshot.data!;
          final summary = data['summary']?.toString() ?? 'No summary.';
          final recommendations = data['recommendations']?.toString() ?? 'No recommendations.';
          final doctorQuestions = data['doctorQuestions'] as List? ?? [];
          final structuredResults = (data['structuredResults'] as List? ?? []).cast<Map<String, dynamic>>();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                if (structuredResults.isNotEmpty)
                  _buildChartSection("Health Markers", structuredResults),
                _buildInfoCard("Summary", summary, Icons.notes, Colors.green.shade700),
                _buildInfoCard("Recommendations", recommendations, Icons.lightbulb, Colors.orange.shade700),
                _buildInfoCard(
                  "Questions for your Doctor",
                  doctorQuestions.map((q) => "• $q").join("\n"),
                  Icons.question_answer,
                  Colors.blue.shade700,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Reusable info card for sections
  Widget _buildInfoCard(String title, String content, IconData icon, Color iconColor) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 10),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: iconColor, size: 28),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              content,
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  /// Chart section for health markers
  Widget _buildChartSection(String title, List<Map<String, dynamic>> results) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 10),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bar_chart, color: Colors.purple.shade700, size: 28),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: _getMaxY(results),
                  barTouchData: BarTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < results.length) {
                            return SideTitleWidget(
                              axisSide: meta.axisSide,
                              child: Text(
                                results[index]['testName'].toString().substring(0, 3),
                                style: const TextStyle(fontSize: 10),
                              ),
                            );
                          }
                          return Container();
                        },
                        reservedSize: 32,
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                    ),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: _getMaxY(results) / 4,
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: results.asMap().entries.map((entry) {
                    int index = entry.key;
                    Map<String, dynamic> result = entry.value;
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: (result['value'] as num).toDouble(),
                          color: Colors.green,
                          width: 16,
                          borderRadius: BorderRadius.circular(4),
                        )
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _getMaxY(List<Map<String, dynamic>> results) {
    if (results.isEmpty) return 100;
    double maxVal = results.fold(0, (max, item) {
      final value = (item['value'] as num?)?.toDouble() ?? 0.0;
      return value > max ? value : max;
    });
    return maxVal * 1.2;
  }
}
