import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskly/main.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('add, complete and persist a task', (tester) async {
    await tester.pumpWidget(const TasklyApp(skipSplash: true));
    await tester.pumpAndSettle();
    expect(find.text('A clean slate'), findsOneWidget);

    await tester.tap(find.text('New task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('titleField')), 'Buy milk');
    await tester.tap(find.text('High'));
    await tester.tap(find.text('Add task'));
    await tester.pumpAndSettle();

    expect(find.text('Buy milk'), findsOneWidget);
    expect(find.text('0 of 1 completed'), findsOneWidget);

    await tester.tap(find.byTooltip('Mark as done'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 1 completed'), findsOneWidget);

    final saved = await TaskStore.load();
    expect(saved.single.title, 'Buy milk');
    expect(saved.single.done, isTrue);
    expect(saved.single.priority, Priority.high);
  });

  testWidgets('validation blocks empty title', (tester) async {
    await tester.pumpWidget(const TasklyApp(skipSplash: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New task'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add task'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a title'), findsOneWidget);
  });
}
