# Educript School ERP (mobile app)

Flutter app for the Educript School ERP. It talks to `schoolerpbackend` (Node + Express).

## Run

1. Start the backend (`D:\personal\schoolerpbackend`, `npm run dev`, default port 5002).
2. Start the app:

```
flutter run -d chrome                       # web, backend at http://localhost:5002/api/v1
flutter run                                 # Android emulator, backend at http://10.0.2.2:5002/api/v1
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5002/api/v1   # real phone: your PC's IP
```

On a real phone the PC and phone must be on the same Wi-Fi, and the backend `CORS_ORIGINS` and
firewall must allow it.

## Sign in

School code + email + password, the same account as the web app. Calls `POST /auth/login`, then
`GET /auth/me`. The tokens are kept in secure storage, so the next launch opens straight on Home.

## What is set up

- Sign in, sign out, saved session restore, and a route guard
- `ApiClient` for the backend's `{ success, message, data }` responses
- Light and dark theme from one brand colour
- Home screen with a placeholder for the modules

See `AGENTS.md` for the folder structure and the coding rules.
