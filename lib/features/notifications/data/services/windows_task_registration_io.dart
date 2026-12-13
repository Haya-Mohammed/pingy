import 'dart:io';

class WindowsTaskRegistration {
  WindowsTaskRegistration({
    Future<ProcessResult> Function(String, List<String>)? run,
  }) : run = run ?? Process.run;

  static const taskName = 'PingyReminderRefresh';
  final Future<ProcessResult> Function(String, List<String>) run;

  Future<bool> ensureRegistered() async {
    if (!Platform.isWindows) return false;
    final command = '"${Platform.resolvedExecutable}" --refresh-reminders';
    final result = await run('schtasks.exe', [
      '/Create',
      '/F',
      '/SC',
      'MINUTE',
      '/MO',
      '30',
      '/IT',
      '/TN',
      taskName,
      '/TR',
      command,
    ]);
    if (result.exitCode != 0) return false;
    const allowBatteryScript = r'''
$task = Get-ScheduledTask -TaskName 'PingyReminderRefresh' -ErrorAction Stop
$task.Settings.DisallowStartIfOnBatteries = $false
$task.Settings.StopIfGoingOnBatteries = $false
Set-ScheduledTask -InputObject $task -ErrorAction Stop | Out-Null
''';
    final batteryResult = await run('powershell.exe', [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      allowBatteryScript,
    ]);
    return batteryResult.exitCode == 0;
  }
}
