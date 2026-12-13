import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/core/config/locale/generated/app_localizations.dart';
import 'package:remindme_app/core/helpers/validators.dart';

void main() {
  testWidgets('validators use the current English locale', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (innerContext) {
            context = innerContext;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(
      Validators.requiredField(context, '', requiredMsg: 'Required'),
      'Required',
    );
    expect(
      Validators.requiredField(
        context,
        'a',
        requiredMsg: 'Required',
        minLength: 2,
      ),
      'Must be at least 2 characters.',
    );
    expect(Validators.firstName(context, ''), 'First name is required.');
    expect(
      Validators.firstName(context, 'A'),
      'First name must be at least 2 characters.',
    );
    expect(Validators.firstName(context, 'Ali'), isNull);
  });
}
