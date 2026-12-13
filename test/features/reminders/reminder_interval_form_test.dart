import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/core/config/locale/generated/app_localizations.dart';
import 'package:remindme_app/core/di/injection_container.dart';
import 'package:remindme_app/core/services/clock.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_schedule.dart';
import 'package:remindme_app/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:remindme_app/features/reminders/domain/services/next_occurrence_calculator.dart';
import 'package:remindme_app/features/reminders/domain/usecases/delete_reminder.dart';
import 'package:remindme_app/features/reminders/domain/usecases/load_reminders.dart';
import 'package:remindme_app/features/reminders/domain/usecases/save_reminder.dart';
import 'package:remindme_app/features/reminders/domain/usecases/set_reminder_enabled.dart';
import 'package:remindme_app/features/reminders/presentation/cubit/reminder_form_cubit.dart';
import 'package:remindme_app/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:remindme_app/features/reminders/presentation/screens/reminder_form_screen.dart';
import 'package:remindme_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

class _EmptyRepository implements ReminderRepository {
  @override
  Future<List<Reminder>> getAll() async => [];
  @override
  Future<void> save(Reminder reminder) async {}
  @override
  Future<void> delete(int id) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('custom interval rejects 14 minutes and saves 15 minutes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsCubit(await SharedPreferences.getInstance());
    final form = ReminderFormCubit();
    final repository = _EmptyRepository();
    final calculator = NextOccurrenceCalculator(location: tz.UTC);
    final reminders = RemindersCubit(
      LoadReminders(repository),
      SaveReminder(repository, calculator),
      DeleteReminder(repository),
      SetReminderEnabled(repository, calculator),
    );
    sl.registerSingleton<Clock>(const Clock());
    sl.registerSingleton<NextOccurrenceCalculator>(calculator);
    sl.registerSingleton<RemindersCubit>(reminders);
    addTearDown(() async {
      await form.close();
      await reminders.close();
      await settings.close();
      await sl.reset();
    });

    Reminder? saved;
    await tester.pumpWidget(
      BlocProvider.value(
        value: settings,
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  saved = await Navigator.push<Reminder>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BlocProvider.value(
                        value: form,
                        child: const ReminderFormScreen(),
                      ),
                    ),
                  );
                },
                child: const Text('Open form'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Hydrate');
    await tester.tap(find.text('Interval'));
    await tester.pumpAndSettle();
    final input = find.byKey(const Key('custom_interval_minutes'));
    await tester.ensureVisible(find.text('24 h'));
    await tester.tap(find.text('24 h'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(input).controller!.text, '1440');
    await tester.scrollUntilVisible(
      input,
      250,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('reminder_form_list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.enterText(input, '14');
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a period from 15 to 1440 minutes.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Save'),
      250,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('reminder_form_list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, isNull);

    await tester.scrollUntilVisible(
      input,
      -250,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('reminder_form_list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.enterText(input, '15');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Save'),
      250,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('reminder_form_list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect((saved!.schedule as IntervalSchedule).intervalMinutes, 15);
  });
}
