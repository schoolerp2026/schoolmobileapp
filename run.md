Start the backend in D:\personal\schoolerpbackend with npm run dev.
In D:\personal\schoolerpapp, run flutter run -d chrome.
The default API address is http://localhost:5002/api/v1. The Android emulator uses http://10.0.2.2:5002/api/v1. For a real phone, use your PC's IP address:
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5002/api/v1