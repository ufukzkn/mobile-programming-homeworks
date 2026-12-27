# Shelf Stock

BIM 493 Mobile Programming I, Assignment 4. Shelf Stock is an offline Android inventory app built with Flutter and SQLite.

## Run

From this directory, use Flutter 3.50.4 stable, Android NDK 30.0.16248370, and a connected Android emulator or device.

```sh
flutter pub get
flutter run
```

Enter an exact barcode to find a product. If the barcode is new, the app offers to open the add form with the barcode already entered. Edit and Delete are available on each product card. Deletion requires confirmation.

`ProductTable` stores one row per barcode. The app preserves leading zeroes, calculates the tax-inclusive price in Turkish lira to two decimal places, and stores unspecified stock as SQL NULL. The inventory starts empty and stays on the device across sessions.

## Build the Android APK

```sh
flutter build apk --release
```

Flutter regenerates Android plugin registration for the release build.

## Verify

```sh
flutter analyze
flutter test
flutter test integration_test/inventory_test.dart -d <android-device-id>
```

The Android integration test covers missing and exact barcode searches, required fields, negative stock, duplicate barcodes, editing, deletion confirmation and persistence after reopening the database.
