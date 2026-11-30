import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'package:app/core/database/app_database.dart';

/// Opens an empty in-memory database for one test.
///
/// The test machine needs the SQLite library. macOS has it. On Linux, install
/// `libsqlite3-dev`.
AppDatabase openTestDatabase() {
  // Tests open many databases. Hide the warning about it.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}
