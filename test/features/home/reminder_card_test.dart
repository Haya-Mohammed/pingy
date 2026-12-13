import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/core/config/locale/generated/app_localizations.dart';
import 'package:remindme_app/features/home/presentation/widgets/reminder_card.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_schedule.dart';

void main() {
  testWidgets('reminder card fits a narrow Arabic dark screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var deleted = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: ReminderCard(
              reminder: Reminder(
                id: 1,
                title: 'A very long reminder title that needs room to wrap',
                message: 'A longer message with more details',
                schedule: OneTimeSchedule(DateTime(2030, 1, 1), minute: 600),
              ),
              next: DateTime(2030, 1, 1, 10),
              onOpen: () {},
              onEnabledChanged: (_) {},
              onDelete: () => deleted = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(IconButton));
    expect(deleted, isTrue);
  });
}
