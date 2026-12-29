# Smart Fuel & Vehicle Maintenance Tracker (Sri Lanka)

An offline-first Flutter (Dart) mobile application tailored for Sri Lankan vehicle owners, supporting **LKR currency**, **km/l fuel efficiency**, **Car / Bike / Three-Wheeler** profiles, **local reminders**, and **English / Sinhala (සිංහල)** localization.

## Features

1. **Dashboard / Home Screen**
   - Top vehicle selector dropdown supporting Car, Bike, and Three-Wheeler profiles.
   - Summary KPI cards: Average fuel efficiency (`km/l`), Monthly fuel cost (`LKR`), and Active Alerts count.
   - Quick-add Floating Action Button (`+`) to log a Fuel Refill or Service Record.
   - Urgent alerts preview (overdue/upcoming maintenance & expiring documents) and recent activity.
   - One-tap **Load Sri Lankan Sample Data** option for instant exploration.

2. **Fuel & Mileage Tracker**
   - Log refills with Date, Odometer Reading (`km`), Liters (`L`), Total Cost (`LKR`), live Price/L calculation, and Full Tank checkbox.
   - Enforces odometer validation so new readings cannot be lower than the previous log.
   - Computes `km/l` between consecutive full-tank refills (accumulating any intermediate partial fills).
   - Interactive `fl_chart` toggle between **Mileage (`km/l`) Line Chart** and **Monthly Fuel Cost (`LKR`) Bar Chart**.

3. **Maintenance & Service Reminders**
   - Log past services (Engine Oil Change, Brake Pads, Tires, Battery, Air Filter, Full Service, Wheel Alignment, Chain/Belt, Coolant, etc.) with date, odometer, LKR cost, and notes.
   - Set next-service reminders by **target date**, **target odometer (km)**, or both, with quick presets (`+5,000 km`, `+10,000 km`, `+6 Months`, `+1 Year`).
   - Color-coded status badges: **Green (Good)**, **Yellow (Upcoming soon)**, **Red (Overdue)**.
   - Local notifications scheduled via `flutter_local_notifications` and `timezone` (`Asia/Colombo`).

4. **Document Vault**
   - Track expiry dates for **Revenue License**, **Vehicle Insurance**, and **Eco Test (Emission)**.
   - Capture or pick document photos via `image_picker` and persist offline in app storage (`path_provider`) with pinch-to-zoom full-screen preview.
   - Highlights documents expiring within 30 days (amber) or expired (red) with countdown banners and local notifications.

5. **Multi-Vehicle Support & Settings**
   - Add, edit, and delete multiple vehicles (Make, Model, Year, Registration Number, Fuel Type, Current Odometer).
   - Instant **English / සිංහල (Sinhala)** language toggle.
   - Dark / Light / System Material 3 theme support.

## Architecture

```text
lib/
├── main.dart
├── database/    # SQLite (sqflite) schema, CRUD, and sample data seeder
├── l10n/        # English & Sinhala localization dictionaries and delegate
├── models/      # Vehicle, FuelLog (+ km/l calculator), ServiceRecord, VehicleDocument
├── providers/   # Provider state management (Settings, Vehicles, Fuel, Maintenance, Documents)
├── screens/     # Dashboard, Fuel Tracker, Maintenance, Document Vault, Settings, MainShell
├── services/    # LKR/km formatters, local notifications, offline document image storage
└── widgets/     # Material 3 theme, fl_chart graphs, summary cards, badges, bottom-sheet forms
```

## Running the App

```bash
flutter pub get
flutter test
# Run on Windows laptop directly
flutter run -d windows
# Or run on Android/iOS device or emulator
flutter run
```
