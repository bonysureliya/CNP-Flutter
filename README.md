# Home Notifier (Flutter)

Homeowner app for the Crestron Notification Pusher: sign in, receive push notifications from Crestron Home,
browse notification history.

Setup, running on a phone and Firebase push: see [../docs/FLUTTER_SETUP.md](../docs/FLUTTER_SETUP.md).

## Demo data (current default)

The app runs on built-in mock data while the new design is reviewed — no backend needed:

```
flutter pub get
flutter run                                   # demo data
flutter run --dart-define=USE_MOCK=false \
            --dart-define=API_URL=http://localhost:5015   # real backend
```

In demo mode any email and password signs in. An email containing `new` (e.g. `new@demo.com`) shows the
first-sign-in "choose your own password" step; one containing `integrator` is refused. Settings › Demo
simulates Critical / High / Normal / Low alerts (Critical opens the full-screen alert). Demo state resets
on restart.

Backend work the new screens expect (marked `TODO(backend)` in `lib/data/api_backend.dart` and
`lib/screens/notification_filter.dart`): `isRead` / `acknowledgedAt` on the notification DTO, mark-read and
acknowledge endpoints, unread counts per home, and server-side filters.

```
lib/
  main.dart            app start (prefs, Firebase, session restore)
  router.dart          routes and sign-in redirects (/alert/:id = critical takeover)
  config.dart          USE_MOCK / API_URL / SUPPORT_EMAIL / SUPPORT_PHONE (--dart-define)
  theme.dart           light + dark palettes (AppPalette, read with context.palette), priority helpers
  prefs.dart           on-device settings (theme Light/Dark/System, full-screen critical, quiet hours)
  data/                Backend interface, ApiBackend (HTTP) and MockBackend (demo data)
  api/                 HTTP client with token refresh, DTO models
  auth/                session storage (Keystore/Keychain), sign-in/out
  push/                Firebase Cloud Messaging + local notifications
  screens/             login, set password, Notifications / Homes / Settings tabs, detail, critical alert
  widgets/             floating nav bar (nav_shell.dart), shared UI, filter sheet, home switcher,
                       app_icons.dart (Phosphor icon codepoints)
assets/fonts/          Phosphor icon fonts, regular + fill (MIT). Text uses the phone's system font.
_backup/               the app as it was before the redesign (excluded from analysis; delete when happy)
```
