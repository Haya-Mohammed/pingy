import 'dart:async';

class WindowsForegroundRefresh {
  WindowsForegroundRefresh(Future<void> Function() refresh)
    : _timer = Timer.periodic(const Duration(minutes: 30), (_) => refresh());

  final Timer _timer;

  void dispose() => _timer.cancel();
}
