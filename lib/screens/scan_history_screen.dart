import 'package:flutter/material.dart';
import '../models/scan_record.dart';
import '../services/database_service.dart';

class ScanHistoryScreen extends StatefulWidget {
  final DatabaseService dbService;
  const ScanHistoryScreen({Key? key, required this.dbService}) : super(key: key);

  @override
  State<ScanHistoryScreen> createState() => _ScanHistoryScreenState();
}

class _ScanHistoryScreenState extends State<ScanHistoryScreen> {
  List<ScanRecord> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistoryData();
  }

  Future<void> _loadHistoryData() async {
    setState(() => _isLoading = true);
    final data = await widget.dbService.getAllRecords();
    setState(() {
      _history = data;
      _isLoading = false;
    });
  }

  Future<void> _deleteItem(int index, ScanRecord record) async {
    await widget.dbService.deleteRecord(record.id);
    setState(() {
      _history.removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Deleted record: ${record.trackingId ?? 'Document'}"),
        action: SnackBarAction(label: "UNDO", textColor: Colors.cyanAccent, onPressed: () async {
          await widget.dbService.saveRecord(record);
          _loadHistoryData();
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Scanned History Logs")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _history.isEmpty
              ? const Center(child: Text("No records committed to cache database yet."))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _history.length,
                  itemBuilder: (context, index) {
                    final item = _history[index];
                    return Dismissible(
                      key: Key(item.id.toString()),
                      direction: DismissDirection.endToStart,
                      onDismissed: (dir) => _deleteItem(index, item),
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        color: Colors.redAccent,
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      child: Card(
                        child: ListTile(
                          title: Text(item.trackingId ?? "Null ID Identifier", style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text("Scanned: ${item.scannedAt.toString().substring(0, 16)}\nTranslation: ${item.translatedText ?? 'N/A'}"),
                          trailing: item.totalAmount != null ? Text("\$${item.totalAmount!.toStringAsFixed(2)}", style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)) : null,
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
