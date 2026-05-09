# Oona Panthu

A Flutter mobile app for scoring and streaming a 7-a-side ball game. Built with Riverpod, clean architecture, Firebase Auth, and Cloud Firestore.

## Game rules (summary)

- Each team has 7 players. First team to **7 points** wins.
- **Batting (shooting):** One player shoots; the opposing team defends.
  - **Not defended:** That player’s consecutive counter +1. Every **3 consecutive** (not defended) by the same player = **1 team point** (counter resets).
  - **Defended:** Consecutive counter resets. That player’s defended count +1. On the **2nd defended** ball for that player, the player is **out**.
- When all 7 batting players are out, **sides change** (batting ↔ defending). Same rules in the second innings; per-player counters reset for the new batting side.

## Setup

1. **Flutter**  
   Install [Flutter](https://docs.flutter.dev/get-started/install) and run `flutter doctor`.

2. **Firebase**  
   - Create a project at [Firebase Console](https://console.firebase.google.com).
   - Add Android and/or iOS apps and download:
     - **Android:** `google-services.json` → `android/app/`
     - **iOS:** `GoogleService-Info.plist` → `ios/Runner/`
   - Enable **Authentication** (Email/Password).
   - Create a **Firestore** database (start in test mode for development).
   - Deploy security rules so the app can read/write: from the project root run  
     `firebase use <your-project-id>` then `firebase deploy --only firestore`.

3. **Run the app**  
   ```bash
   flutter pub get
   flutter run
   ```

## Project structure (clean architecture)

- `lib/app/core/` – router, theme, constants, result types  
- `lib/app/features/auth/` – Firebase Auth (data, domain, infra, presentation)  
- `lib/app/features/match/` – matches and scoring (data, domain, infra, presentation)  
  - **data:** Firestore data sources, models, repository impl  
  - **domain:** entities, `MatchRepository`, state machine `applyBall`  
  - **infra:** Riverpod providers  
  - **presentation:** create match, toss, live scoring, live view, history  

## Features

- **Auth:** Email/password sign in and register.
- **Create match:** Enter two team names and 7 player names per team.
- **Toss:** Choose which team won the toss and whether they shoot first or defend first.
- **Live scoring:** Scorer taps “Not defended” or “Defended”; state machine updates match and writes events to Firestore.
- **Live view:** Read-only real-time score and ball-by-ball for viewers (same match document stream).
- **History:** List of completed matches; tap for detail (scorecard and events).

## Tech stack

- Flutter, Riverpod (state management)
- Firebase Auth, Cloud Firestore (real-time)
- go_router, equatable
