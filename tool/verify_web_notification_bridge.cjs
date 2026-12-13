const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

const registrations = [];
const shown = [];
let permission = 'default';
const registration = {
  showNotification: async (title, options) => shown.push({title, options}),
};
const navigator = {
  serviceWorker: {
    ready: Promise.resolve(registration),
    register: async (path) => registrations.push(path),
  },
};
const Notification = {
  get permission() { return permission; },
  requestPermission: async () => (permission = 'granted'),
};
const window = {Notification};
vm.runInNewContext(
  fs.readFileSync('web/reminder_notifications.js', 'utf8'),
  {window, navigator, Notification, Intl},
);

(async () => {
  assert.equal(await window.reminderNotifications.show(7, 'Stretch', 'Now'), false);
  assert.equal(await window.reminderNotifications.requestPermission(), true);
  assert.equal(await window.reminderNotifications.show(7, 'Stretch', 'Now'), true);
  assert.deepEqual(registrations, ['reminder_notifications_sw.js']);
  assert.equal(shown.length, 1);
  assert.equal(shown[0].title, 'Stretch');
  assert.equal(shown[0].options.tag, 'reminder-7');
  assert.equal(shown[0].options.data.id, 7);
  console.log('Web notification bridge checks passed');
})().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
