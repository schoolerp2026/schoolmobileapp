# AGENTS.md

These rules apply to the whole `schoolerpapp` repository: the Flutter mobile app for the
Educript School ERP. The backend is `D:\personal\schoolerpbackend` and the web app is
`D:\personal\schoolerpfrontend`; check the matching backend module before changing a request.

## Structure

```
lib/
  app/        app.dart (wiring), router.dart (routes + sign-in guard), routes.dart (paths)
  core/       config, network (ApiClient), session, storage, theme, widgets: used by every feature
  features/<name>/
    bloc/         Cubits and their states
    data/         plain models (parse JSON here)
    pages/        screens
    repository/   all API calls for the feature
test/         mirrors lib/
```

New feature = new folder under `features/`, with a route in `app/routes.dart` and
`app/router.dart`.

## Rules

- **State**: `flutter_bloc` Cubits. A Cubit calls a repository; widgets never call `ApiClient`.
- **API**: only repositories call `ApiClient` (`lib/core/network/api_client.dart`). It returns the
  response `data` or throws `ApiException`, whose `message` is safe to show to the user.
- **Routes**: paths live in `AppRoutes`; the sign-in guard is `authRedirect` in `router.dart`.
- **Reuse (rule of two)**: if the same code is needed in two places, move it to one shared file
  (`core/utils/`, `core/widgets/`) and import it. Search before writing a new helper or widget.
- **Look**: use `Theme.of(context).colorScheme` and `textTheme`; no hard-coded colours. Every screen
  must work in light and dark mode.
- **Every API screen handles**: loading, empty, error (with retry) and submit-in-progress states.
- **Permissions**: the backend is the source of truth. Hide actions the user's role cannot use
  (the web app does the same with `usePermissions`).
- **Avatars**: students and teachers use letter initials, never photo uploads.
- **Words**: say `School`, `Location`, `Department`, `Role`. Never `tenant` or `principal`.
- **Secrets**: tokens go in secure storage only (`SecureSessionStore`). Never log them.
- **Code style**: single quotes, `const` where possible, short comments that explain why, small
  files. Keep the file's existing line endings; do not reformat code you did not change.

## Checks before finishing

```
flutter analyze
flutter test
```

Report: files changed, what changed, commands run with results, anything skipped and why.
