# Kanso for iOS (SwiftUI)

A native SwiftUI version of **Kanso**, a minimalist habit tracker built on the "Never Miss Twice" rule from *Atomic Habits*: missing one day doesn't break your streak, but missing two days in a row does.

I first built Kanso for iOS and Android in React Native and TypeScript. This repository rebuilds it natively for iPhone with Swift and SwiftUI, keeping the same streak rules (the core test cases are ported one-for-one) and the same privacy-first, offline design.

## Features

- **Daily check-ins** with haptic feedback (`sensoryFeedback`) and animated SF Symbol transitions
- **Never Miss Twice streaks:** one missed day is covered by a grace shield (up to 2 per streak), and two misses in a row end it
- **28-day heatmap:** a GitHub-style grid; tap any past day to fix a missed check-in
- **Stats per habit:** current streak, best streak, total check-ins and 30-day completion rate
- **Today's progress ring**, plus a 7-day strip on every habit
- **Add, edit, delete and drag to reorder** habits
- **Works fully offline:** no accounts, no network calls, no analytics; data stays on the device with iOS file protection
- **Midnight rollover:** "today" moves forward while the app is open and when you return to it
- **Accessibility:** VoiceOver labels, values and hints on every control

## Tech stack

Swift 6 (strict concurrency) · SwiftUI · Observation (`@Observable`) · Swift Package Manager · Swift Testing · iOS 17+

## Architecture

```
kanso-swiftui/
├── Kanso.xcodeproj
├── Kanso/                      # SwiftUI app (views only)
│   ├── KansoApp.swift          # App entry, scene phase + midnight rollover
│   ├── Theme.swift             # OLED-black palette and habit colours
│   ├── PreviewData.swift       # Sample data for Xcode previews
│   └── Views/                  # List, row, detail, heatmap, editor
└── KansoCore/                  # Swift package: all logic, no UI
    ├── Sources/KansoCore/
    │   ├── LocalDate.swift     # Time-zone-safe calendar day type
    │   ├── Habit.swift         # Model + Codable
    │   ├── StreakEngine.swift  # Never Miss Twice maths + heatmap grid
    │   └── HabitStore.swift    # @Observable store + JSON persistence
    └── Tests/KansoCoreTests/   # 36 tests (Swift Testing)
```

Design decisions:

- **Logic lives in a separate package.** `KansoCore` has no SwiftUI dependency, so the streak engine, store and persistence are unit-tested on their own and the views stay thin.
- **Days, not timestamps.** Check-ins are stored as `LocalDate` (year, month, day). Day arithmetic runs on a fixed UTC calendar, so daylight-saving changes and time-zone travel can't shift a check-in to the wrong day.
- **One source of truth.** `HabitStore` is a `@MainActor @Observable` class injected with `.environment`. Every change is saved straight away.
- **Persistence behind a protocol.** `HabitPersistence` has a JSON-file implementation for the app and an in-memory one for tests and previews. The file format is versioned, and if a saved file can't be read it is backed up instead of being overwritten.

## Running it

Requirements: Xcode 16 or later, iOS 17+ simulator or device.

1. Open `Kanso.xcodeproj` in Xcode.
2. Pick an iPhone simulator and press **Run** (⌘R).

To run on your own iPhone, choose your team under *Signing & Capabilities* first.

## Tests

```bash
cd KansoCore
swift test
```

36 tests cover the streak rules (including the cases from the React Native version), date handling across months, leap years, time zones and DST, the store's add/edit/toggle/reorder/delete behaviour, and saving, loading and recovering from a corrupted file.
