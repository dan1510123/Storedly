# Storedly

> Where your forgotten money lives.

Storedly is a native iOS gift-card vault for keeping physical and digital gift cards in one private, easy-to-use place. Add a card manually or scan it with the camera, see the value you still have, surface its barcode at checkout, and get a nudge before it expires.

![Storedly vault screenshots](screenshots/test05_AllCards.png)

## What it does

- Stores gift cards with merchant, balance, card number, PIN, barcode, photo, and expiration details.
- Imports cards with Vision-based camera OCR or a manual-entry flow.
- Renders Code 128, Code 39, QR, PDF417, and Aztec barcodes at full brightness for scanning in-store.
- Keeps balances as an event history, including a quick **Mark Amount Spent** action and per-card history.
- Groups cards from the same merchant and highlights the one to use first based on expiration.
- Searches cards by merchant name.
- Protects the vault with Face ID / Touch ID or device-passcode authentication and hides sensitive content while inactive.
- Encrypts card numbers and PINs at rest with CryptoKit.
- Surfaces cards with money left that expire within 30 days in an **Expiring Soon** list on the home screen.
- Accepts balances typed the way people write them (`45`, `$45.00`, `45,00`, `1,250.50`) and blocks saving anything it can't read, rather than storing $0.
- Schedules expiration reminders 30 and 7 days out at 9am local time (cancelled once a card is used up), and publishes the total value to a companion WidgetKit widget once its Xcode target is added.

## Built with

- Swift 5.9 and SwiftUI
- SwiftData with CloudKit-capable storage
- Vision for text recognition
- Core Image for barcode generation
- CryptoKit and LocalAuthentication for privacy
- WidgetKit and local notifications

## Requirements

- Xcode 26
- iOS 26.0+ simulator or device

## Run it

1. Open [Storedly.xcodeproj](Storedly/Storedly.xcodeproj) in Xcode.
2. Choose the `Storedly` scheme and an iOS 26 simulator or a connected device.
3. Build and run.

The app attempts to use the configured CloudKit container when available and falls back to local SwiftData storage otherwise. To enable CloudKit sync for a signed build, configure the iCloud and CloudKit capabilities in Xcode.

## Test

```sh
# Build
xcodebuild build -scheme Storedly \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'

# Unit tests
xcodebuild test -scheme Storedly \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:StoredlyTests

# UI tests
xcodebuild test -scheme Storedly \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:StoredlyUITests
```

The UI test suite supports launch arguments such as `UI_TESTING_WITH_CARDS` to seed an in-memory vault (add `UI_TESTING_EXPIRING_SOON` to make one seeded card expire in 5 days). These test-only modes also bypass biometric evaluation in the simulator.

## Widget setup

The widget source is present in [`Storedly/StoredlyWidget`](Storedly/StoredlyWidget), but WidgetKit requires a separate Xcode extension target. Follow the [widget setup guide](Storedly/StoredlyWidget/README.md) to add it and share the app group with the app target.

## Project structure

```text
Storedly/
├── Storedly/             # App: models, services, views, and assets
├── StoredlyTests/        # XCTest unit tests
├── StoredlyUITests/      # XCUITest and screenshot coverage
├── StoredlyWidget/       # Companion WidgetKit source and setup notes
└── specs/                # Feature specifications and implementation notes
```

## Privacy

Sensitive card fields are encrypted before storage. Storedly only processes card data on-device; it does not include email import, automatic balance checking, Apple Wallet export, shared/family vaults, or a web/Android companion.

## Status

This is an in-progress portfolio and App Store project. See [PROJECT_PLAN.md](PROJECT_PLAN.md) for the product roadmap and [`BUILDLOG.md`](Storedly/BUILDLOG.md) for the implementation write-up.
