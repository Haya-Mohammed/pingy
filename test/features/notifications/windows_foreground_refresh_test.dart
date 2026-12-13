import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/features/notifications/data/services/windows_foreground_refresh.dart';

void main() {
  testWidgets('refreshes while open and stops after disposal', (tester) async {
    var refreshes = 0;
    final refresh = WindowsForegroundRefresh(() async {
      refreshes++;
    });

    await tester.pump(const Duration(minutes: 30));
    expect(refreshes, 1);

    refresh.dispose();
    await tester.pump(const Duration(minutes: 30));
    expect(refreshes, 1);
  });
}
