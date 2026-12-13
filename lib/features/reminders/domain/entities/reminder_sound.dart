sealed class ReminderSound {
  const ReminderSound();
  const factory ReminderSound.standard() = DefaultSound;
  const factory ReminderSound.deviceUri(String uri) = DeviceUriSound;
  const factory ReminderSound.pickedDocument(
    String uri, {
    String? displayName,
  }) = PickedDocumentSound;
}

final class DefaultSound extends ReminderSound {
  const DefaultSound();
}

final class DeviceUriSound extends ReminderSound {
  final String uri;
  const DeviceUriSound(this.uri);
}

final class PickedDocumentSound extends ReminderSound {
  final String uri;
  final String? displayName;
  const PickedDocumentSound(this.uri, {this.displayName});
}
