import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:remindme_app/features/notifications/data/services/android_sound_picker.dart';
import 'package:remindme_app/features/notifications/presentation/widgets/sound_picker_controls.dart';
import 'package:remindme_app/core/config/locale/generated/app_localizations.dart';
import 'package:remindme_app/features/reminders/data/models/reminder_model.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_schedule.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_sound.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Android picker returns a named durable document sound', () async {
    const channel = MethodChannel('test/sound_picker');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'pickAudio');
          return {
            'uri': 'content://example/tone',
            'displayName': 'Soft bell.mp3',
          };
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    final sound = await AndroidSoundPicker(channel: channel).pickAudio();
    expect(sound?.uri, 'content://example/tone');
    expect(sound?.displayName, 'Soft bell.mp3');
  });
  testWidgets('sound controls select an audio file', (tester) async {
    const channel = MethodChannel('test/sound_controls');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (call) async => call.method == 'previewSound'
              ? null
              : {'uri': 'content://example/chime', 'displayName': 'Chime.mp3'},
        );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    ReminderSound selected = const DefaultSound();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SoundPickerControls(
              sound: selected,
              picker: AndroidSoundPicker(channel: channel),
              onChanged: (sound) => setState(() => selected = sound),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Choose audio file'));
    await tester.pumpAndSettle();
    expect(selected, isA<PickedDocumentSound>());
    expect(find.text('Chime.mp3'), findsOneWidget);
  });
  testWidgets('sound choices expose selected cards and a labeled preview', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(
          body: SoundPickerControls(
            sound: DefaultSound(),
            defaultLabel: 'System',
            onChanged: _ignoreSound,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('sound_option_default')), findsOneWidget);
    expect(find.byKey(const Key('sound_option_device')), findsOneWidget);
    expect(find.byKey(const Key('sound_option_file')), findsOneWidget);
    expect(find.text('Preview sound'), findsOneWidget);
    expect(find.text('System'), findsNWidgets(2));
  });
  testWidgets('canceling audio selection keeps the current sound', (
    tester,
  ) async {
    const channel = MethodChannel('test/canceled_sound');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    ReminderSound selected = const DefaultSound();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SoundPickerControls(
            sound: selected,
            picker: const AndroidSoundPicker(channel: channel),
            onChanged: (sound) => selected = sound,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('sound_option_file')));
    await tester.pump();
    expect(selected, isA<DefaultSound>());
  });
  testWidgets('long file name fits on a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(
          body: SoundPickerControls(
            sound: PickedDocumentSound(
              'content://example/long',
              displayName: 'A very long custom sound recording name.mp3',
            ),
            onChanged: _ignoreSound,
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      find.text('A very long custom sound recording name.mp3'),
      findsOneWidget,
    );
  });
  testWidgets('sound choices grow for larger text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: SoundPickerControls(
                sound: DefaultSound(),
                onChanged: _ignoreSound,
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('missing audio asks for repair while keeping the selection', (
    tester,
  ) async {
    const channel = MethodChannel('test/missing_sound');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'soundAvailable');
          return false;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    const sound = PickedDocumentSound(
      'content://missing',
      displayName: 'Lost.mp3',
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SoundPickerControls(
            sound: sound,
            picker: AndroidSoundPicker(channel: channel),
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('This audio file is unavailable'),
      findsOneWidget,
    );
    expect(find.text('Lost.mp3'), findsOneWidget);
  });
  test('picked audio retains its URI and display name through persistence', () {
    final original = Reminder(
      id: 12,
      title: 'Hydrate',
      schedule: OneTimeSchedule(DateTime.utc(2026, 12, 4), minute: 540),
      sound: const PickedDocumentSound(
        'content://example/tone',
        displayName: 'Soft bell.mp3',
      ),
    );
    final restored = ReminderModel.fromDomain(original).toDomain();
    final sound = restored.sound as PickedDocumentSound;
    expect(sound.uri, 'content://example/tone');
    expect(sound.displayName, 'Soft bell.mp3');
  });

  test('older picked audio records remain readable without a display name', () {
    final row = ReminderModel.fromDomain(
      Reminder(
        id: 13,
        title: 'Rest',
        schedule: OneTimeSchedule(DateTime.utc(2026, 12, 4), minute: 600),
        sound: const PickedDocumentSound('content://example/old'),
      ),
    ).toJson();
    (row['sound'] as Map<String, dynamic>).remove('displayName');
    final restored = ReminderModel.fromJson(row).toDomain();
    expect((restored.sound as PickedDocumentSound).displayName, isNull);
  });
}

void _ignoreSound(ReminderSound _) {}
