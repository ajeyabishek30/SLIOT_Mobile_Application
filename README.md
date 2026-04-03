# SLIOT Smart Waste Driver App

Flutter driver application for Smart Waste Management System.

## Features

- Driver login and authentication (local MVP login flow)
- View assigned route for the day
- Live map with bin locations and truck marker
- Bin statuses: `Full`, `Almost Full`, `Empty`, `Collected`
- Navigation to next bin via Google Maps integration
- Mark bins as `Collected`
- Report issues:
  - Bin damaged
  - Road blocked
  - Bin not accessible
- Upload photo when reporting a damaged bin
- Receive notifications for new route and emergency pickup
- View daily collection summary
- GPS tracking of truck location (update current location)
- Logout
- Light and dark mode toggle

## Run

1. `cd sliot_mobile`
2. `flutter pub get`
3. `flutter run`

If your route backend is on a different host, pass it at run time:

`flutter run --dart-define=ROUTE_API_BASE_URL=http://<your-server-ip>:8000`

## Notes

- Current app uses sample Colombo bin coordinates.
- Login/auth, notifications, and route assignment are mocked locally for MVP.
- You can replace sample data in `lib/main.dart` with live backend + IoT APIs.
- Firestore access expects Firebase Auth to be available. The app signs in anonymously at startup.

## Firebase Realtime Database setup

Project ID used by this app: `smart-waste-management-s-87aa6`

1. Add `google-services.json` to `android/app/` from Firebase Console.
2. Add `GoogleService-Info.plist` to `ios/Runner/` from Firebase Console.
3. Ensure Realtime Database is created in Firebase Console (Build → Realtime Database).
4. Run:
   - `flutter pub get`
   - `flutter run`

The app initializes Firebase on startup and uses this default Realtime Database URL:
`https://smart-waste-management-s-87aa6-default-rtdb.firebaseio.com`
