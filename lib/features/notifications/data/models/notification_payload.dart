import 'dart:convert';

class NotificationPayload {
  final String? type;
  final String? entityId;
  final Map<String, dynamic> extra;

  const NotificationPayload({this.type, this.entityId, this.extra = const {}});

  Map<String, dynamic> toMap() => {
    if (type != null) 'type': type,
    if (entityId != null) 'entityId': entityId,
    ...extra,
  };

  String encode() => jsonEncode(toMap());

  factory NotificationPayload.decode(String? value) {
    if (value == null || value.isEmpty) {
      return const NotificationPayload();
    }

    try {
      final decoded = jsonDecode(value);

      if (decoded is! Map<String, dynamic>) {
        return const NotificationPayload();
      }

      return NotificationPayload(
        type: decoded['type'] as String?,
        entityId: decoded['entityId'] as String?,
        extra: decoded,
      );
    } catch (_) {
      return const NotificationPayload();
    }
  }
}
