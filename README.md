# Apex — F1 Schedule & Results

A native iOS app for Formula 1 fans. Get race schedules, session countdowns, live standings, and circuit diagrams — all for free, no account needed.

---

## Features

### App
- **Schedule** — Full season calendar with session-by-session breakdown (FP1–3, Qualifying, Sprint, Race)
- **Standings** — Live Driver & Constructor Championship standings with team colors
- **Results** — Race results and fastest laps for every round
- **Circuit Map** — Interactive circuit diagrams drawn from real track coordinates
- **Notifications** — Set reminders for any session (1h, 30m, 10m, 5m before)
- **Dark mode** — Fully native dark UI

### Widget (Home Screen + Lock Screen)
- **Small** — Next race name, flag, round number, live countdown badge
- **Medium** — Circuit diagram + full session schedule with past/next/upcoming states
- **Large** — Satellite map, circuit outline, weather conditions, full session list
- **Lock Screen (Rectangular)** — Race name, flag, next session, live countdown timer
- **Lock Screen (Inline)** — Ultra-compact next session countdown

All countdowns update live — no refresh needed.

---

## Requirements

- iOS 17.0+
- Xcode 16.0+
- No API keys required

---

## Data Sources

| Source | Usage |
|--------|-------|
| [Jolpica F1 API](https://github.com/jolpica/jolpica-f1) | Schedule, results, standings |
| [wttr.in](https://wttr.in) | Race weekend weather (free, no key) |
| [bacinger/f1-circuits](https://github.com/bacinger/f1-circuits) | Circuit track coordinates (GeoJSON) |
| Apple MapKit | Satellite venue maps |

---

## Build & Run

1. Clone the repo:
   ```bash
   git clone https://github.com/YOUR_USERNAME/Apex.git
   cd Apex
   ```

2. Open in Xcode:
   ```bash
   open Apex.xcodeproj
   ```

3. Set your Team and Bundle ID:
   - Select the `Apex` project in the navigator
   - Under **Signing & Capabilities**, set your Apple Developer Team
   - Change the Bundle Identifier to something unique (e.g. `com.yourname.apex`)
   - Do the same for the `ApexWidgetExtension` target (use `com.yourname.apex.widget`)

4. Run on Simulator or Device (iOS 17+)

To use the widget, run the **`ApexWidgetExtension`** scheme at least once so iOS registers it.

---

## Project Structure

```
Apex/
├── Apex/
│   ├── App/
│   │   ├── ScheduleView.swift       # Season calendar + session list
│   │   ├── StandingsView.swift      # Driver & Constructor standings
│   │   ├── ResultsView.swift        # Race results
│   │   ├── CircuitMapView.swift     # Interactive circuit diagram
│   │   ├── SettingsView.swift       # Notifications & preferences
│   │   ├── NotificationScheduler.swift
│   │   └── AppSettings.swift
│   ├── Shared/
│   │   ├── F1API.swift              # Jolpica API client
│   │   ├── F1Models.swift           # Race, session, driver models
│   │   ├── CircuitDiagrams.swift    # GeoJSON → SwiftUI Shape
│   │   ├── ConstructorColors.swift  # Team colors & logos
│   │   └── CountryFlags.swift       # Country → flag emoji
│   └── ContentView.swift
└── ApexWidget/
    └── ApexWidget.swift             # All widget families
```

---

## Screenshots

| Schedule | Standings | Widget |
|----------|-----------|--------|
| *(coming soon)* | *(coming soon)* | *(coming soon)* |

---

## License

MIT — free to use, modify, and distribute.

---

## Acknowledgements

Built with SwiftUI and WidgetKit. F1 and Formula 1 are trademarks of Formula One Licensing BV. This app is not affiliated with or endorsed by Formula 1.
