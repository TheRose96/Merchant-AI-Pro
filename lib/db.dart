// lib/db.dart
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'db.g.dart';

/// Local table to cache statements (offline + sync)
class Statements extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get remoteId => text()();           // PocketBase ID
  TextColumn get ocrText => text().nullable()(); // From iPhone OCR
  IntColumn get status => integer()();           // 0 = uploading, 1 = done
}

@DriftDatabase(tables: <Type>[Statements])
class AppDb extends _$AppDb {
  AppDb() : super(_openConnection());

  @override
  int get schemaVersion => 1;
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final Directory dbFolder = await getApplicationDocumentsDirectory();
    final File file = File(p.join(dbFolder.path, 'app.db'));
    return NativeDatabase(file);
  });
}
