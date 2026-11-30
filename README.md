![CaloSnap — Eat well. Snap easy.](docs/banner.svg)

[![Flutter CI](https://github.com/dan-tech-academy/calo-snap/actions/workflows/flutter.yml/badge.svg?branch=devin%2Fcalo-snap-mvp)](https://github.com/dan-tech-academy/calo-snap/actions/workflows/flutter.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.47.7-02569B?logo=flutter)
![Firebase](https://img.shields.io/badge/Firebase-AI_Logic-FFCA28?logo=firebase)
![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20iOS-172A21)

CaloSnap is a photo-first food diary. Take a meal photo, review the estimated portions and macros, then save it to the diary. A daily calorie budget, weekly weight chart, and a pet named Pip help turn logging into a habit. The app is in English and supports both metric and US weight units.

## Contents

- [Features](#features)
- [Screenshots](#screenshots)
- [Run locally](#run-locally)
- [Connect Firebase](#connect-firebase)
- [Architecture](#architecture)
- [Checks](#checks)
- [What remains before release](#what-remains-before-release)

## Features

| Feature | What it does |
| --- | --- |
| Personal plan | Uses age, sex, height, current and goal weight, activity, and pace to estimate daily calorie and macro targets using Mifflin–St Jeor. Intended for adults; estimates are not medical advice. |
| Photo logging | Camera or gallery → Firebase AI Logic vision estimate → editable portions in grams → breakfast, lunch, dinner, or snack. Manual logging is available without AI. |
| Daily diary | Calorie progress, remaining calories, protein/carbs/fat, navigation to past days, and a consecutive-day logging streak. |
| Pip | Daily logging affects Pip’s mood; a three-day streak grows a new leaf. |
| Weight trend | Record today's weight and browse seven-day charts in kg or lb. |
| Reminders | Opt-in local notifications for breakfast, lunch, and dinner at times you set. Android may deliver inexact notifications later than requested. |
| Home screen | Android and iOS calorie widgets show calories left or over. iOS offers small and medium widgets. Android may delay updating the widget at midnight while the app is closed. |
| Subscription preview | Monthly and yearly offers with a three-day trial preview. No charge, trial, or entitlement is created by this build. |

## Screenshots

Android emulator captures. Android and iOS share the same interface and follow the system light or dark appearance. The review screen explicitly shows a **sample estimate**, not a response from live AI.

| Onboarding | Personalized plan | Subscription preview |
| :---: | :---: | :---: |
| <img src="docs/screenshots/01-onboarding.png" width="220" alt="CaloSnap onboarding"> | <img src="docs/screenshots/02-plan.png" width="220" alt="Daily calories and macro targets"> | <img src="docs/screenshots/03-paywall.png" width="220" alt="Monthly and yearly preview offers"> |

| Daily diary | Meal review (sample) | Pip | Weight chart |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/04-diary.png" width="190" alt="Calorie and macro diary"> | <img src="docs/screenshots/05-scan-result.png" width="190" alt="Sample meal nutrition estimate"> | <img src="docs/screenshots/06-pip.png" width="190" alt="Pip with the daily streak"> | <img src="docs/screenshots/07-weight.png" width="190" alt="Weekly weight chart"> |

See also: [dark mode gallery](docs/screenshots/dark), [reminders sheet](docs/screenshots/08-reminders.png), and [Android home widget](docs/screenshots/09-widget.png).

## Run locally

Install Flutter 3.47.7 (Dart 3.13.5) and run `flutter doctor`. Android needs an SDK with API 36 and Java 17; iOS requires macOS and Xcode. Both use the bundle ID `app.calosnap`.

```sh
flutter pub get
flutter devices
flutter run
```

No Firebase project or service-account JSON is required to run the preview. Select **Continue in preview** after the plan, then **Log meal → Try a sample estimate** to try portion editing. The sample is built in and does not analyze any photo. To track actual meals without Firebase, use **Add a dish manually**.

Complete onboarding before adding the widget. On Android, long-press the home screen, choose **Widgets**, and find **CaloSnap**. On iOS, long-press the Home Screen, select **Edit → Add Widget**, find **CaloSnap**, and choose the small or medium **Calories Remaining** widget.

To verify the widget on Simulator, use `flutter build ios --simulator`. Xcode applies a local ad hoc signature so the app and widget can access their shared App Group. Use `--no-codesign` for a compile check. That flag strips the entitlements the widget uses to read the diary.

## Connect Firebase

1. Create a Firebase project and register the Android and iOS apps as `app.calosnap`.
2. In the Firebase console, enable **Authentication → Sign-in method → Anonymous**, create a **Cloud Firestore** database, and create a **Cloud Storage** bucket. Cloud Storage might require the Blaze plan; check current pricing before enabling it.
3. Open **Firebase AI Logic → Get started** and choose the **Gemini Developer API** backend. Complete its setup in the console. The app defaults to `gemini-2.5-flash`. If it is unavailable for your project, choose a supported multimodal Flash model using `--dart-define=FIREBASE_AI_MODEL=<model-id>`.
4. Install the [Firebase CLI](https://firebase.google.com/docs/cli) and the FlutterFire CLI. Select the same Firebase project:

   ```sh
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure --project=YOUR_PROJECT_ID --platforms=android,ios
   firebase deploy --project YOUR_PROJECT_ID --only firestore:rules,storage
   flutter run
   ```

   FlutterFire replaces the placeholder `lib/firebase_options.dart` with project-specific mobile client options. To keep the placeholder, supply `FIREBASE_PROJECT_ID`, `FIREBASE_SENDER_ID`, `FIREBASE_STORAGE_BUCKET`, plus `FIREBASE_ANDROID_API_KEY` / `FIREBASE_ANDROID_APP_ID` or `FIREBASE_IOS_API_KEY` / `FIREBASE_IOS_APP_ID` as Dart defines. **Do not put service-account JSON or a separate Gemini API key in the app or repo.** For a production app, set up Firebase App Check and usage limits before exposing AI Logic.

5. Verify with a real meal photo: pick an image, review the returned dishes/grams/macros, and save. Check that the anonymous account and meal appear in Firebase, and that Storage contains the associated photo. Ops that fail to sync do not stop local logging.

## Architecture

- `lib/nutrition.dart`: profile, target math, nutrition/meal models, and calendar streak logic.
- `lib/meal_analysis.dart`: Firebase AI Logic Gemini request, structured response schema, and JSON validation.
- `lib/diary_store.dart`: on-device diary via shared preferences; optional anonymous auth, Firestore sync, and photo storage.
- `lib/purchases.dart`: billing interface and non-charging preview implementation. A production service should query real store offers, honor verified entitlements, and restore purchases.
- `lib/habit_services.dart`: reminder scheduling and calorie data shared with the Android and iOS widgets.
- Firebase paths: `users/{uid}` for profile, `users/{uid}/days/{date}/meals/{id}` for logs, `users/{uid}/weights/{date}` for weigh-ins, and Storage `users/{uid}/meals/{date}/{id}` for photos. Rules restrict access to the authenticated owner.

Before Firebase is configured, Profile, diary entries, and weight persist on the current device. The preview does not retroactively upload local-only entries. Anonymous accounts are not linked across devices or guaranteed to survive data clearing.

## Checks

```sh
flutter analyze
flutter test
flutter build apk --debug
flutter build ios --simulator --no-codesign
```

The suite covers calorie and macro calculations, streaks crossing calendar boundaries, parsing a synthetic response fixture, and onboarding-to-diary logging with portion edits and local persistence. GitHub Actions runs analysis, tests, and a debug APK build.

## What remains before release

- Configure Firebase and verify live auth, rules, storage, and photo recognition against an actual project. Photos and nutrition estimates are approximate; they do not identify allergens or hidden ingredients reliably.
- Integrate store billing and verified entitlements for production subscriptions. Preview prices are examples, not store offers.
- For a physical iOS device or release, use the same signing team for `app.calosnap` and `app.calosnap.CalorieWidget` and enable `group.app.calosnap` for both App IDs.
