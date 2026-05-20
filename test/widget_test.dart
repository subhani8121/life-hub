import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:lifehub/app/app.dart';
import 'package:lifehub/core/storage/local_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await LocalStorage.init(
      testPath: Directory.systemTemp.createTempSync('lifehub_test_').path,
    );
  });

  tearDown(() async {
    await LocalStorage.tasksBox.clear();
    await LocalStorage.habitsBox.clear();
    await LocalStorage.expensesBox.clear();
    await LocalStorage.remindersBox.clear();
  });

  tearDownAll(() async {
    await Hive.close();
  });

  testWidgets('LifeHub dashboard loads', (WidgetTester tester) async {
    await tester.pumpWidget(const LifeHubApp());
    await tester.pump();

    expect(find.text('Today Dashboard'), findsOneWidget);
    expect(find.text('Quick Add'), findsOneWidget);
  });
}
