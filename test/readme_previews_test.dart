import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:knotes/app/app_dependencies.dart';
import 'package:knotes/app/app_scope.dart';
import 'package:knotes/core/database/database_service.dart';
import 'package:knotes/core/services/credential_store.dart';
import 'package:knotes/core/services/device_files.dart';
import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/features/journal/models/journal_models.dart';
import 'package:knotes/features/journal/presentation/journal_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Renders the habits screen with sample data. With
/// `--dart-define=KNOTES_CAPTURE=true` it also writes the README previews
/// to docs/media/.
const _capture = bool.fromEnvironment('KNOTES_CAPTURE');

Future<void> _loadFonts() async {
  final config = File('.dart_tool/package_config.json').absolute;
  final packages =
      (jsonDecode(await config.readAsString()) as Map)['packages'] as List;
  final flutter = packages.firstWhere((p) => p['name'] == 'flutter') as Map;
  final root = Directory.fromUri(
    config.uri.resolve(flutter['rootUri'] as String),
  ).parent.parent.path;
  for (final entry in {
    'Roboto': 'Roboto-Regular.ttf',
    'MaterialIcons': 'MaterialIcons-Regular.otf',
  }.entries) {
    final loader = FontLoader(entry.key)
      ..addFont(
        File('$root/bin/cache/artifacts/material_fonts/${entry.value}')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
    await loader.load();
  }
}

Future<void> _seed(DatabaseService db, DateTime today) async {
  await db.saveHabit(
    'run',
    'Salir a correr',
    iconKey: 'directions_run_rounded',
    colorValue: 0xFF0277BD,
    reminderDays: '135',
  );
  await db.saveHabit(
    'reps',
    'Flexiones',
    iconKey: 'fitness_center_rounded',
    colorValue: 0xFFC2410C,
    dailyTarget: 10,
    unit: 'reps',
  );
  await db.saveHabit(
    'code',
    'Programar',
    iconKey: 'code_rounded',
    colorValue: 0xFF6D28D9,
  );
  final past = [for (var i = 1; i <= 6; i++) today.subtract(Duration(days: i))];
  await db.logHabitDays(['run', 'code'], past, completed: true);
  await db.logHabitDays(['code'], [today], completed: true);
  await db.logHabitDays(['reps'], [today], completed: false, amount: 6);
  final end = today.add(const Duration(days: 40));
  await db.saveGoal(
    Goal(
      id: 'books',
      title: 'Leer 5 libros',
      kind: 'manual',
      target: 5,
      startDay: today,
      endDay: end,
      createdAt: today,
      unit: 'libros',
    ),
  );
  await db.markGoal('books', note: 'El principito');
  await db.markGoal('books', note: 'Dune');
  await db.saveGoal(
    Goal(
      id: 'trip',
      title: 'Preparar el viaje',
      kind: 'manual',
      target: 3,
      progress: 1,
      startDay: today,
      endDay: end,
      createdAt: today,
      items: const [
        (title: 'Pasaporte', done: true),
        (title: 'Boletos', done: false),
        (title: 'Hospedaje', done: false),
      ],
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  for (final mode in ['light', 'dark']) {
    testWidgets('Habits screen preview renders in $mode mode', (tester) async {
      await initializeDateFormatting('es');
      if (_capture) await tester.runAsync(_loadFonts);
      final db = DatabaseService.atPath(
        inMemoryDatabasePath,
        factory: databaseFactoryFfiNoIsolate,
        credentials: MemoryCredentialStore(),
      );
      addTearDown(db.closeAndReset);
      await tester.runAsync(() => _seed(db, DateTime.now()));
      KnotesTheme.configure({'theme_mode': mode}, Brightness.light);
      addTearDown(
        () => KnotesTheme.configure({'theme_mode': 'light'}, Brightness.light),
      );
      tester.view.physicalSize = const Size(390, 1390);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: AppScope(
            dependencies: AppDependencies(
              finance: db,
              journal: db,
              settings: db,
              files: NativeDeviceFiles(),
            ),
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: KnotesTheme.expressiveTheme,
              home: const JournalScreen(initialTab: 1),
            ),
          ),
        ),
      );
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 80)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Leer 5 libros'), findsOneWidget);
      expect(find.text('Flexiones'), findsOneWidget);
      if (!_capture) return;
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('docs/media/habits-$mode.png')
            .writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
    });
  }
}
