import 'package:flutter/material.dart';

import '../../../reminders/reminder.dart';
import '../../../reminders/reminder_repository.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.repository});

  final ReminderRepository repository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late List<Reminder> _reminders;

  @override
  void initState() {
    super.initState();
    _reminders = widget.repository.load();
  }

  bool get _arabic => Localizations.localeOf(context).languageCode == 'ar';
  String _label(String english, String arabic) => _arabic ? arabic : english;

  Future<void> _openEditor([Reminder? existing]) async {
    var title = existing?.title ?? '';
    var notes = existing?.notes ?? '';
    var dueAt = existing?.dueAt ?? DateTime.now().add(const Duration(hours: 1));
    final result = await showDialog<Reminder>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(
            _label(
              existing == null ? 'New reminder' : 'Edit reminder',
              existing == null ? 'تذكير جديد' : 'تعديل التذكير',
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const Key('reminder_title'),
                  initialValue: title,
                  onChanged: (value) => title = value,
                  autofocus: true,
                  maxLength: 80,
                  decoration: InputDecoration(
                    labelText: _label('Title', 'العنوان'),
                  ),
                ),
                TextFormField(
                  initialValue: notes,
                  onChanged: (value) => notes = value,
                  maxLines: 2,
                  maxLength: 240,
                  decoration: InputDecoration(
                    labelText: _label('Notes (optional)', 'ملاحظات (اختياري)'),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: Text(
                    MaterialLocalizations.of(context).formatMediumDate(dueAt),
                  ),
                  onTap: () async {
                    final today = DateTime.now();
                    final firstDate = DateTime(today.year, today.month, today.day);
                    final date = await showDatePicker(
                      context: dialogContext,
                      initialDate: dueAt.isBefore(firstDate) ? firstDate : dueAt,
                      firstDate: firstDate,
                      lastDate: firstDate.add(const Duration(days: 3650)),
                    );
                    if (date != null) {
                      setDialogState(
                        () => dueAt = DateTime(
                          date.year,
                          date.month,
                          date.day,
                          dueAt.hour,
                          dueAt.minute,
                        ),
                      );
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.access_time),
                  title: Text(TimeOfDay.fromDateTime(dueAt).format(context)),
                  onTap: () async {
                    final time = await showTimePicker(
                      context: dialogContext,
                      initialTime: TimeOfDay.fromDateTime(dueAt),
                    );
                    if (time != null) {
                      setDialogState(
                        () => dueAt = DateTime(
                          dueAt.year,
                          dueAt.month,
                          dueAt.day,
                          time.hour,
                          time.minute,
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(_label('Cancel', 'إلغاء')),
            ),
            FilledButton(
              key: const Key('save_reminder'),
              onPressed: () {
                if (title.trim().isEmpty || !dueAt.isAfter(DateTime.now())) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        _label(
                          'Enter a title and a future time.',
                          'أدخل عنواناً ووقتاً مستقبلياً.',
                        ),
                      ),
                    ),
                  );
                  return;
                }
                Navigator.pop(
                  dialogContext,
                  Reminder(
                    id:
                        existing?.id ??
                        DateTime.now().microsecondsSinceEpoch % 2147483647,
                    title: title.trim(),
                    notes: notes.trim(),
                    dueAt: dueAt,
                  ),
                );
              },
              child: Text(_label('Save', 'حفظ')),
            ),
          ],
        ),
      ),
    );
    if (result == null || !mounted) return;
    try {
      final notificationsEnabled = await widget.repository.save(result);
      if (!mounted) return;
      setState(() => _reminders = widget.repository.load());
      if (!notificationsEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _label(
                'Saved. Enable notifications in system settings for alerts.',
                'تم الحفظ. فعّل الإشعارات من إعدادات الجهاز للتنبيهات.',
              ),
            ),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _label(
              'Could not save reminder: $error',
              'تعذّر حفظ التذكير: $error',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _delete(Reminder reminder) async {
    try {
      await widget.repository.delete(reminder.id);
      if (mounted) setState(() => _reminders = widget.repository.load());
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _label(
              'Could not delete reminder: $error',
              'تعذّر حذف التذكير: $error',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_label('Reminders', 'التذكيرات')),
      actions: [
        IconButton(
          tooltip: _label('Settings', 'الإعدادات'),
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => Navigator.pushNamed(context, '/settings'),
        ),
      ],
    ),
    body: _reminders.isEmpty
        ? Center(child: Text(_label('No reminders yet', 'لا توجد تذكيرات بعد')))
        : ListView.builder(
            itemCount: _reminders.length,
            itemBuilder: (context, index) {
              final reminder = _reminders[index];
              final date = MaterialLocalizations.of(context)
                  .formatMediumDate(reminder.dueAt);
              final time = TimeOfDay.fromDateTime(reminder.dueAt)
                  .format(context);
              return ListTile(
                title: Text(reminder.title),
                subtitle: Text(
                  '$date · $time${reminder.notes.isEmpty ? '' : '\n${reminder.notes}'}',
                ),
                isThreeLine: reminder.notes.isNotEmpty,
                onTap: () => _openEditor(reminder),
                trailing: IconButton(
                  key: const Key('delete_reminder'),
                  tooltip: _label('Delete', 'حذف'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(reminder),
                ),
              );
            },
          ),
    floatingActionButton: FloatingActionButton.extended(
      key: const Key('add_reminder'),
      onPressed: _openEditor,
      icon: const Icon(Icons.add),
      label: Text(_label('Add reminder', 'إضافة تذكير')),
    ),
  );
}
