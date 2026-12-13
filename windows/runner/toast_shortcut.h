#pragma once

// Registers the unpackaged app with Windows so scheduled toasts have an
// AppUserModelID that the shell can resolve after this process exits.
bool EnsureToastShortcut();
