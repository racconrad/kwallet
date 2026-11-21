import 'package:flutter_test/flutter_test.dart';
import 'package:knotes/core/database/database_schema.dart';
import 'package:knotes/core/database/database_service.dart';
import 'package:knotes/core/services/credential_store.dart';
import 'package:knotes/features/bodega/view_models/home_view_model.dart';
import 'package:knotes/features/journal/models/journal_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late DatabaseService service;
  late Database db;
  setUp(() async {
    service = DatabaseService.atPath(
      inMemoryDatabasePath,
      factory: databaseFactoryFfiNoIsolate,
      credentials: MemoryCredentialStore(),
    );
    db = await service.database;
  });
  tearDown(() async => db.close());

  final today = DateTime.now();

  test('Archived notes leave Home and survive later edits', () async {
    final note = PersonalNote(id: 'n', title: 'Idea', updatedAt: today);
    await service.saveNote(note);
    await service.setNoteArchived('n', true);
    final archived = (await service.getNotes()).single;
    expect(archived.archived, isTrue);

    final home = HomeViewModel(service, service, service);
    await home.load();
    expect(home.notes, isEmpty);
    home.dispose();

    await service.setNoteArchived('n', false);
    expect((await service.getNotes()).single.archived, isFalse);
  });

  test('A counted goal pays its reward once and can be archived', () async {
    await service.saveHabit('walk', 'Caminar');
    await service.logHabitDays(['walk'], [today], completed: true);
    final before = await service.getExperience();
    await service.saveGoal(
      Goal(
        id: 'g',
        title: 'Caminar una vez',
        kind: 'habits',
        habitId: 'walk',
        target: 1,
        startDay: today,
        endDay: today,
        createdAt: today,
      ),
    );
    expect((await service.getGoals()).single.reached, isTrue);
    await service.getGoals();
    expect(await service.getExperience(), before + 30);

    await service.setGoalArchived('g', true);
    expect((await service.getGoals()).single.archived, isTrue);
  });

  test('A v10 database gains the archived columns', () async {
    for (final table in ['personal_notes', 'goals']) {
      await db.execute('ALTER TABLE $table DROP COLUMN archived');
    }
    await DatabaseSchema.upgrade(db, 10, 11);
    for (final table in ['personal_notes', 'goals']) {
      final columns = await db.rawQuery('PRAGMA table_info($table)');
      expect(columns.map((c) => c['name']), contains('archived'));
    }
  });
}
