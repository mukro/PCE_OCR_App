import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

import '../models/scan_record.dart';

class DatabaseService {
  late Isar _isar;

  Future<void> initDatabase() async {
    if (Isar.instanceNames.isEmpty) {
      final dir = await getApplicationDocumentsDirectory();
      _isar = await Isar.open([ScanRecordSchema], directory: dir.path);
    } else {
      _isar = Isar.getInstance()!;
    }
  }

  Future<void> saveRecord(ScanRecord record) async {
    await _isar.writeTxn(() async {
      await _isar.scanRecords.put(record);
    });
  }

  Future<List<ScanRecord>> getAllRecords() async {
    return await _isar.scanRecords.where().sortByScannedAtDesc().findAll();
  }

  Future<void> deleteRecord(int id) async {
    await _isar.writeTxn(() async {
      await _isar.scanRecords.delete(id);
    });
  }
}