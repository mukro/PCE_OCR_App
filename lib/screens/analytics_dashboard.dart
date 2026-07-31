// lib/screens/analytics_dashboard.dart
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/scan_record.dart';
import '../services/database_service.dart';
import '../services/excel_export_service.dart'; // Imported for Excel sheets

class AnalyticsDashboard extends StatelessWidget {
  final DatabaseService dbService;
  final ExcelExportService _excelService = ExcelExportService();

  AnalyticsDashboard({Key? key, required this.dbService}) : super(key: key);

  void _triggerExcelExport(BuildContext context, List<ScanRecord> records) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Generating Excel spreadsheet...")),
    );

    String? path = await _excelService.exportRecordsToExcel(records);

    if (path != null && context.mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 8),
              Text("Export Successful"),
            ],
          ),
          content: Text("Your scanned data has been exported successfully!\n\nFile Path:\n$path"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Analytics & Spend")),
      body: FutureBuilder<List<ScanRecord>>(
        future: dbService.getAllRecords(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final records = snapshot.data!;
          if (records.isEmpty) return const Center(child: Text("Scan records to see chart summaries."));

          double totalSpend = 0;
          List<BarChartGroupData> barGroups = [];
          
          for (int i = 0; i < records.length; i++) {
            final amt = records[i].totalAmount ?? 0.0;
            totalSpend += amt;
            if (i < 5) {
              barGroups.add(BarChartGroupData(x: i, barRods: [BarChartRodData(toY: amt, color: Colors.teal, width: 16)]));
            }
          }

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: ListView( 
              children: [
                Card(
                  color: Colors.teal.withOpacity(0.1),
                  child: ListTile(
                    leading: const Icon(Icons.currency_rupee, color: Colors.teal, size: 36),
                    title: const Text("Total Calculated Volume"),
                    subtitle: Text("₹${totalSpend.toStringAsFixed(2)}", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 24),
                const Text("Recent Scans Breakdown", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                SizedBox(
                  height: 200,
                  child: BarChart(BarChartData(barGroups: barGroups, borderData: FlBorderData(show: false))),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () => _triggerExcelExport(context, records),
                  icon: const Icon(Icons.download),
                  label: const Text("Export History to Excel (.xlsx)"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DarkGreenColor.darkGreen,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }
}

// Quick layout coloring extension helper
extension DarkGreenColor on Colors {
  static Color get darkGreen => const Color(0xFF1B5E20);
}
