import 'package:isar/isar.dart';

part 'scan_record.g.dart';

@collection
class ScanRecord {
  Id id = Isar.autoIncrement;

  @Index(type: IndexType.value)
  String? trackingId;

  double? totalAmount;
  String? documentDate;
  String? rawScannedText;
  String? translatedText;
  String? targetLanguage;
  DateTime scannedAt = DateTime.now();
}
