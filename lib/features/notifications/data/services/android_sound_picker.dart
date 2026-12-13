import 'package:flutter/services.dart';

import '../../../reminders/domain/entities/reminder_sound.dart';

class AndroidSoundPicker {
  const AndroidSoundPicker({
    this.channel = const MethodChannel('remindme/sound_picker'),
  });

  final MethodChannel channel;

  Future<PickedDocumentSound?> pickAudio() async {
    final result = await channel.invokeMapMethod<String, Object?>('pickAudio');
    final uri = result?['uri'] as String?;
    if (uri == null || uri.isEmpty) return null;
    return PickedDocumentSound(
      uri,
      displayName: result?['displayName'] as String?,
    );
  }

  Future<DeviceUriSound?> pickDeviceSound() async {
    final result = await channel.invokeMapMethod<String, Object?>(
      'pickDeviceSound',
    );
    final uri = result?['uri'] as String?;
    return uri == null || uri.isEmpty ? null : DeviceUriSound(uri);
  }

  Future<void> previewSound(ReminderSound sound) async {
    await channel.invokeMethod<void>('previewSound', {
      'type': switch (sound) {
        DefaultSound() => 'default',
        DeviceUriSound() => 'deviceUri',
        PickedDocumentSound() => 'pickedDocument',
      },
      'uri': switch (sound) {
        DefaultSound() => null,
        DeviceUriSound(:final uri) => uri,
        PickedDocumentSound(:final uri) => uri,
      },
    });
  }

  Future<bool> soundAvailable(ReminderSound sound) async {
    if (sound is DefaultSound) return true;
    final uri = switch (sound) {
      DeviceUriSound(:final uri) => uri,
      PickedDocumentSound(:final uri) => uri,
      DefaultSound() => throw StateError('Unexpected default sound'),
    };
    return await channel.invokeMethod<bool>('soundAvailable', uri) ?? false;
  }
}
