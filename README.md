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

## Notes

- Current app uses sample Colombo bin coordinates.
- Login/auth, notifications, and route assignment are mocked locally for MVP.
- You can replace sample data in `lib/main.dart` with live backend + IoT APIs.
