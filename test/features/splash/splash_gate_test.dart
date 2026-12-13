import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/core/config/locale/generated/app_localizations.dart';
import 'package:remindme_app/features/splash/presentation/splash_gate.dart';

void main() {
  testWidgets('shows the brand briefly, then reveals the app', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: SplashGate(child: Scaffold(body: Text('Home content'))),
      ),
    );

    expect(find.text('Pingy'), findsOneWidget);
    expect(find.text('Reminders'), findsOneWidget);
    expect(find.text('Home content'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(find.text('Pingy'), findsNothing);
    expect(find.text('Home content'), findsOneWidget);
  });
}
