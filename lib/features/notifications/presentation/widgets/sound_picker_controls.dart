import 'package:flutter/material.dart';

import '../../../../core/config/extensions/localization_extension.dart';
import '../../../reminders/domain/entities/reminder_sound.dart';
import '../../data/services/android_sound_picker.dart';

class SoundPickerControls extends StatelessWidget {
  const SoundPickerControls({
    super.key,
    required this.sound,
    required this.onChanged,
    this.picker = const AndroidSoundPicker(),
    this.defaultLabel,
  });

  final ReminderSound sound;
  final ValueChanged<ReminderSound> onChanged;
  final AndroidSoundPicker picker;
  final String? defaultLabel;

  @override
  Widget build(BuildContext context) {
    final l = context.text;
    final scheme = Theme.of(context).colorScheme;
    final label = switch (sound) {
      DefaultSound() => defaultLabel ?? l.defaultSound,
      DeviceUriSound() => l.deviceSound,
      PickedDocumentSound(:final displayName) => displayName ?? l.audioFile,
    };

    Future<void> select(Future<ReminderSound?> Function() pick) async {
      try {
        final chosen = await pick();
        if (chosen == null || !context.mounted) return;
        await picker.previewSound(chosen);
        if (context.mounted) onChanged(chosen);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l.soundUnavailable)));
        }
      }
    }

    Widget option({
      required String keyName,
      required IconData icon,
      required String title,
      required bool selected,
      required VoidCallback onTap,
    }) {
      final radius = BorderRadius.circular(18);
      return Semantics(
        button: true,
        selected: selected,
        label: title,
        child: AnimatedContainer(
          constraints: const BoxConstraints(minHeight: 112),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: radius,
            color: selected
                ? scheme.primary.withAlpha(36)
                : scheme.onSurface.withAlpha(8),
            border: Border.all(
              color: selected ? scheme.primary : scheme.onSurface.withAlpha(22),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: Key('sound_option_$keyName'),
              onTap: onTap,
              borderRadius: radius,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 10,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 24,
                      color: selected
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: selected ? scheme.primary : scheme.onSurface,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.reminderSound,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: option(
                  keyName: 'default',
                  icon: Icons.notifications_active_outlined,
                  title: defaultLabel ?? l.defaultSound,
                  selected: sound is DefaultSound,
                  onTap: () => onChanged(const DefaultSound()),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: option(
                  keyName: 'device',
                  icon: Icons.music_note_outlined,
                  title: l.chooseDeviceSound,
                  selected: sound is DeviceUriSound,
                  onTap: () => select(picker.pickDeviceSound),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: option(
                  keyName: 'file',
                  icon: Icons.audio_file_outlined,
                  title: l.chooseAudioFile,
                  selected: sound is PickedDocumentSound,
                  onTap: () => select(picker.pickAudio),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.graphic_eq_rounded, size: 18, color: scheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                softWrap: true,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            onPressed: () async {
              try {
                await picker.previewSound(sound);
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(l.soundUnavailable)));
                }
              }
            },
            icon: const Icon(Icons.play_arrow_rounded, size: 18),
            label: Text(l.previewSound),
          ),
        ),
        if (sound is PickedDocumentSound)
          FutureBuilder<bool>(
            future: picker.soundAvailable(sound),
            builder: (context, snapshot) => snapshot.data == false
                ? Text(
                    l.repairSound,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}
