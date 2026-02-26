# SLIOT Smart Waste Mobile

Flutter MVP for your project proposal: monitoring waste-bin status and showing a map route based on bin priority.

## Features

- Opening page with app title: `Smart Waste Management System`
- Light and dark mode toggle
- Bin statuses: `Low`, `Medium`, `High`, `Full`
- Status filter chips to include/exclude bins for collection
- Route generation from truck depot to selected bins
- Priority-first routing (`Full` > `High` > `Medium`) with nearest-next hop
- OpenStreetMap visualization using `flutter_map`

## Run

1. `cd sliot_mobile`
2. `flutter pub get`
3. `flutter run`

## Notes

- Current app uses sample Colombo bin coordinates.
- You can replace sample data in `lib/main.dart` with live IoT data/API later.
