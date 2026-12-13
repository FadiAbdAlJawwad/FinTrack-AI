import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'app_database.dart';

/// In-memory database (tests only). closeStreamsSynchronously: by default drift keeps a closed query stream for one event-loop turn (Timer.run) and close() waits for that timer; under flutter_test's fake async it never fires, so a widget test hangs at teardown.
AppDatabase openInMemory() {
  return AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
}

AppDatabase openFile(File file) {
  return AppDatabase(NativeDatabase.createInBackground(file));
}
