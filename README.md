# FitSync

[![License — PolyForm Noncommercial 1.0.0](https://img.shields.io/badge/License-PolyForm_Noncommercial_1.0.0-blue.svg)](LICENSE)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-black)
![watchOS 10+](https://img.shields.io/badge/watchOS-10%2B-black)

FitSync helps you plan workouts on iPhone, log sets as you train, and review your progress. The Apple Watch companion shows the current workout and your weekly training totals.

## Features

- Build templates and multi-week plans, or start a quick workout.
- Browse exercises, preview movement animations and see which muscles an exercise targets.
- Record sets, reps and weight. Use the rest timer and plate calculator between sets.
- Review workout history, progress charts, personal records and achievements.
- Check elapsed time, remaining rest, sets and training volume on Apple Watch.

## Technology

The app uses Swift and SwiftUI, SwiftData for workout records, HealthKit for Apple Health integration and WatchConnectivity for training updates. WidgetKit and App Groups support the widget extension. The iOS source directory is `FitSync`, with `FitSyncApp.swift` as the entry point.

## Build and run

Use a Mac with Xcode and the iOS and watchOS SDKs. Deployment targets start at iOS 17 and watchOS 10.

```sh
git clone git@github.com:dharaniksd/FitSync.git
cd FitSync
open FitSync.xcodeproj
```

1. Select the **FitSync** scheme and an iPhone simulator. Press **Command-R**.
2. For physical devices, select your development team for the app, widget and watch targets. Configure unique bundle IDs and keep the watch companion identifier aligned with the phone app.
3. Enable HealthKit for the phone app. Use the same registered App Group in both entitlement files and in `FitSyncShared/TrainingSnapshot.swift`.
4. Run the watch target on a paired watch and open the phone app to send a training update.

Run the award tests on macOS with `sh AwardTests/run.sh`. See [Contributing](CONTRIBUTING.md) and [Security](SECURITY.md) before sharing test results.

## License

Required Notice: © 2026 Dharani Komaranahalli Shivashankrappa.

The [PolyForm Noncommercial License 1.0.0](LICENSE) covers the software. You may clone, fork, use, modify and redistribute it for permitted purposes, including personal hobby projects and noncommercial use. Give recipients the license or its official URL and all required notices. Commercial use, resale and monetization outside the license require separate permission from the rights holder.

[Asset terms](ASSET_LICENSE.md) apply separately to artwork and branding. See [third-party notices](THIRD_PARTY_NOTICES.md) for external material.

[Changelog](CHANGELOG.md) · [Roadmap](ROADMAP.md) · [Code of conduct](CODE_OF_CONDUCT.md)
