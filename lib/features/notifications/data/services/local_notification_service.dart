import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'web_notification_bridge.dart';

class LocalNotificationService {
  LocalNotificationService({bool Function()? showOnLockScreen})
    : showOnLockScreen = showOnLockScreen ?? (() => true);

  final bool Function() showOnLockScreen;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  final StreamController<String?> _tapController =
      StreamController<String?>.broadcast();

  Stream<String?> get onNotificationTap => _tapController.stream;

  static const AndroidNotificationChannel _defaultChannel =
      AndroidNotificationChannel(
        'general_notifications',
        'General Notifications',
        description: 'General application notifications',
        importance: Importance.high,
        playSound: true,
      );

  Future<void> initialize() async {
    // The web scheduler owns its page timer and service worker notifications.
    if (kIsWeb) {
      tz.initializeTimeZones();
      try {
        tz.setLocalLocation(
          tz.getLocation(const BrowserNotificationBridge().timeZone()),
        );
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('UTC'));
      }
      return;
    }
    await _initializeTimezone();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      windows: WindowsInitializationSettings(
        appName: 'Pingy',
        appUserModelId: 'RemindMe.App',
        guid: 'a349e79e-299a-4c90-8a99-e37ecef329a0',
      ),
    );

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
    );

    await _createAndroidChannel();

    await _handleNotificationLaunch();
  }

  Future<void> _initializeTimezone() async {
    tz.initializeTimeZones();

    try {
      final timezoneInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));
    } catch (error, stackTrace) {
      debugPrint('Timezone initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _createAndroidChannel() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidPlugin?.createNotificationChannel(_defaultChannel);
  }

  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    if (defaultTargetPlatform == TargetPlatform.windows) return true;

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final iosPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();

    final androidGranted = await androidPlugin
        ?.requestNotificationsPermission();
    final iosGranted = await iosPlugin?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );

    return androidGranted ?? iosGranted ?? false;
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'general_notifications',
        'General Notifications',
        channelDescription: 'General application notifications',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        visibility: showOnLockScreen()
            ? NotificationVisibility.public
            : NotificationVisibility.secret,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
  }) async {
    final scheduledTime = tz.TZDateTime.from(scheduledDate, tz.local);

    if (!scheduledTime.isAfter(tz.TZDateTime.now(tz.local))) {
      throw ArgumentError('scheduledDate must be in the future.');
    }

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'general_notifications',
        'General Notifications',
        channelDescription: 'General application notifications',
        importance: Importance.high,
        priority: Priority.high,
        visibility: showOnLockScreen()
            ? NotificationVisibility.public
            : NotificationVisibility.secret,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledTime,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  Future<void> cancelNotification(int id) {
    if (kIsWeb) return Future.value();
    return _plugin.cancel(id: id);
  }

  Future<void> cancelAllNotifications() {
    if (kIsWeb) return Future.value();
    return _plugin.cancelAll();
  }

  Future<List<int>> getPendingNotificationIds() async {
    if (kIsWeb) return [];
    final pending = await _plugin.pendingNotificationRequests();
    return pending.map((item) => item.id).toList();
  }

  void _onNotificationResponse(NotificationResponse response) {
    _tapController.add(response.payload);
  }

  Future<void> _handleNotificationLaunch() async {
    final details = await _plugin.getNotificationAppLaunchDetails();

    if (details?.didNotificationLaunchApp ?? false) {
      _initialLaunchPayload = details?.notificationResponse?.payload;
    }
  }

  Future<void> dispose() async {
    await _tapController.close();
  }

  String? _initialLaunchPayload;

  Future<String?> getInitialLaunchPayload() async {
    return _initialLaunchPayload;
  }
}
