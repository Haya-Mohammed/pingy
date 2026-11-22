import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/features/home/presentation/screens/home_screen.dart';
import 'package:remindme_app/features/reminders/reminder_repository.dart';
import 'package:remindme_app/features/notifications/domain/entities/local_notification.dart';
import 'package:remindme_app/features/notifications/domain/repositories/local_notification_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StubNotifications implements LocalNotificationRepository {
  @override
  Future<void> initialize() async {}
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> scheduleNotification(LocalNotification notification) async {}
  @override
  Future<void> cancelNotification(int id) async {}
  @override
  Future<void> cancelAllNotifications() async {}
  @override
  Future<List<int>> getPendingNotificationIds() async => [];
  @override
  Future<void> showNotification(LocalNotification notification) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a reminder can be added and removed', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repository = ReminderRepository(prefs, StubNotifications());
    await tester.pumpWidget(
      MaterialApp(home: HomeScreen(repository: repository)),
    );

    await tester.tap(find.byKey(const Key('add_reminder')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('reminder_title')), 'Buy milk');
    await tester.tap(find.byKey(const Key('save_reminder')));
    await tester.pumpAndSettle();

    expect(find.text('Buy milk'), findsOneWidget);
    await tester.tap(find.text('Buy milk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('reminder_title')), 'Buy bread');
    await tester.tap(find.byKey(const Key('save_reminder')));
    await tester.pumpAndSettle();
    expect(find.text('Buy bread'), findsOneWidget);
    expect(find.text('Buy milk'), findsNothing);
    await tester.tap(find.byKey(const Key('delete_reminder')));
    await tester.pumpAndSettle();
    expect(find.text('Buy bread'), findsNothing);
  });
}
