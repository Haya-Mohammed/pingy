import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/features/notifications/data/services/windows_task_registration_io.dart';

void main() {
  test('registration permits refresh while Windows is on battery', () async {
    final calls = <(String, List<String>)>[];
    final registration = WindowsTaskRegistration(
      run: (executable, arguments) async {
        calls.add((executable, arguments));
        return ProcessResult(0, 0, '', '');
      },
    );

    expect(await registration.ensureRegistered(), isTrue);
    expect(calls.map((call) => call.$1), ['schtasks.exe', 'powershell.exe']);
    final script = calls.last.$2.last;
    expect(script, contains('DisallowStartIfOnBatteries = \$false'));
    expect(script, contains('StopIfGoingOnBatteries = \$false'));
  });
}
