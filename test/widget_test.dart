import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/core/config/locale/generated/app_localizations.dart';
import 'package:remindme_app/core/di/injection_container.dart';
import 'package:remindme_app/core/services/clock.dart';
import 'package:remindme_app/features/home/presentation/screens/home_screen.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_schedule.dart';
import 'package:remindme_app/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:remindme_app/features/reminders/domain/services/next_occurrence_calculator.dart';
import 'package:remindme_app/features/reminders/domain/usecases/delete_reminder.dart';
import 'package:remindme_app/features/reminders/domain/usecases/load_reminders.dart';
import 'package:remindme_app/features/reminders/domain/usecases/save_reminder.dart';
import 'package:remindme_app/features/reminders/domain/usecases/set_reminder_enabled.dart';
import 'package:remindme_app/features/reminders/presentation/cubit/reminder_form_cubit.dart';
import 'package:remindme_app/features/reminders/presentation/screens/reminder_form_screen.dart';
import 'package:remindme_app/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:remindme_app/features/notifications/domain/entities/schedule_status.dart';
import 'package:remindme_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

class _MemoryReminders implements ReminderRepository {
  final items = <int, Reminder>{};

  @override
  Future<List<Reminder>> getAll() async => items.values.toList();

  @override
  Future<void> save(Reminder reminder) async => items[reminder.id] = reminder;

  @override
  Future<void> delete(int id) async => items.remove(id);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('late alarm warning opens Android exact alarm settings', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsCubit(await SharedPreferences.getInstance());
    final repository = _MemoryReminders();
    final calculator = NextOccurrenceCalculator(location: tz.UTC);
    final reminders = RemindersCubit(
      LoadReminders(repository),
      SaveReminder(repository, calculator),
      DeleteReminder(repository),
      SetReminderEnabled(repository, calculator),
      reconcile: (_) async => ScheduleStatus.approximate,
    );
    sl.registerSingleton<Clock>(const Clock());
    sl.registerSingleton<NextOccurrenceCalculator>(calculator);
    sl.registerSingleton<RemindersCubit>(reminders);
    var settingsOpened = false;
    const channel = MethodChannel('remindme/reminder_scheduler');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'openExactAlarmSettings') {
            settingsOpened = true;
            return true;
          }
          return null;
        });
    addTearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      await reminders.close();
      await settings.close();
      await sl.reset();
    });

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: settings),
          BlocProvider.value(value: reminders),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Alarms may be late'), findsOneWidget);
    expect(
      find.text(
        'Android may delay reminders while the app is closed because exact alarms are off. Allow exact alarms for on-time alerts, even without internet.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Open alarm settings'));
    await tester.pump();
    expect(settingsOpened, isTrue);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('home creates and deletes a reminder', (tester) async {
    tz.setLocalLocation(tz.UTC);
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsCubit(await SharedPreferences.getInstance());
    final repository = _MemoryReminders();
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
    sl.registerFactoryParam<ReminderFormCubit, Reminder?, void>(
      (reminder, _) => ReminderFormCubit(reminder: reminder),
    );
    addTearDown(() async {
      await reminders.close();
      await settings.close();
      await sl.reset();
    });

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: settings),
          BlocProvider.value(value: reminders),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No reminders yet'), findsOneWidget);
    expect(
      find.text('Start with a title and a time. You can change it later.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('add_reminder')), findsNothing);
    await tester.tap(find.byKey(const Key('add_first_reminder')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Buy milk');
    await tester.tap(find.text('Daily'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('date_range')), findsOneWidget);
    expect(find.byKey(const Key('start_date')), findsOneWidget);
    expect(find.byKey(const Key('end_date')), findsOneWidget);
    await tester.tap(find.byKey(const Key('start_date')));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    final ok = MaterialLocalizations.of(
      tester.element(find.byType(DatePickerDialog)),
    ).okButtonLabel;
    await tester.tap(find.text(ok));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('next_alert_preview')),
      250,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('reminder_form_list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.byKey(const Key('next_alert_preview')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('icon_work')),
      -250,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('reminder_form_list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.byKey(const Key('icon_work')), findsOneWidget);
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

    expect(repository.items.values.single.title, 'Buy milk');
    final savedSchedule =
        repository.items.values.single.schedule as FixedTimeSchedule;
    expect(savedSchedule.startDate, isNotNull);
    expect(savedSchedule.endDate, isNull);
    expect(find.text('Buy milk'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(repository.items.values.single.title, 'Buy milk');
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(repository.items, isEmpty);
    expect(find.text('Buy milk'), findsNothing);
    expect(find.text('Reminder deleted'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.text('Reminder deleted'), findsNothing);
  });

  testWidgets('Arabic editor has RTL direction and localized date', (
    tester,
  ) async {
    tz.setLocalLocation(tz.UTC);
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsCubit(await SharedPreferences.getInstance());
    final form = ReminderFormCubit(
      reminder: Reminder(
        id: 6,
        title: 'موعد',
        schedule: OneTimeSchedule(DateTime.utc(2030, 6, 7), minute: 600),
      ),
    );
    sl.registerSingleton<Clock>(const Clock());
    sl.registerSingleton<NextOccurrenceCalculator>(
      NextOccurrenceCalculator(location: tz.UTC),
    );
    addTearDown(() async {
      await settings.close();
      await form.close();
      await sl.reset();
    });
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: settings),
          BlocProvider.value(value: form),
        ],
        child: const MaterialApp(
          locale: Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: ReminderFormScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(ReminderFormScreen));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(find.text('مرة واحدة'), findsWidgets);
    expect(
      find.text(
        MaterialLocalizations.of(context)
            .formatMediumDate(DateTime.utc(2030, 6, 7)),
      ),
      findsOneWidget,
    );
  });
}
