self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const id = event.notification.data?.id;
  const path = id == null ? './' : `./?reminder=${encodeURIComponent(id)}`;
  event.waitUntil(clients.matchAll({type: 'window', includeUncontrolled: true}).then(async (windows) => {
    const target = new URL(path, self.registration.scope).href;
    for (const windowClient of windows) {
      if (windowClient.url.startsWith(self.registration.scope)) {
        await windowClient.focus();
        windowClient.postMessage({type: 'reminder', id});
        return;
      }
    }
    return clients.openWindow(target);
  }));
});
