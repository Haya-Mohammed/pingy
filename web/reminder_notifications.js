window.reminderNotifications = {
  timeZone() {
    return Intl.DateTimeFormat().resolvedOptions().timeZone || 'UTC';
  },
  permissionGranted() {
    return 'Notification' in window &&
      'serviceWorker' in navigator &&
      Notification.permission === 'granted';
  },
  async requestPermission() {
    if (!('Notification' in window) || !('serviceWorker' in navigator)) return false;
    return (await Notification.requestPermission()) === 'granted';
  },
  async show(id, title, body) {
    if (!this.permissionGranted()) return false;
    const worker = await navigator.serviceWorker.ready;
    await worker.showNotification(title, {body, tag: `reminder-${id}`, data: {id}});
    return true;
  },
};
if ('serviceWorker' in navigator) {
  navigator.serviceWorker.register('reminder_notifications_sw.js').catch(() => {});
}
