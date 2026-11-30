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
- [Connect RevenueCat](#connect-revenuecat)
- [Architecture](#architecture)
- [Checks](#checks)
- [What remains before release](#what-remains-before-release)

## Features

| Feature | What it does |
| --- | --- |
| Personal plan | Uses age, sex, height, current and goal weight, activity, and pace to estimate daily calorie and macro targets using Mifflin–St Jeor. Intended for adults; estimates are not medical advice. |
| Photo logging | CaloSnap Plus unlocks camera/gallery estimates from Firebase AI Logic. Review editable portions and save to a meal. Manual logging is free. |
| Daily diary | Calorie progress, remaining calories, protein/carbs/fat, navigation to past days, and a consecutive-day logging streak. |
| Pip | Daily logging affects Pip’s mood; a three-day streak grows a new leaf. |
| Weight trend | Record today's weight and browse seven-day charts in kg or lb. |
| Reminders | Opt-in local notifications for breakfast, lunch, and dinner at times you set. Android may deliver inexact notifications later than requested. |
| Home screen | Android calorie widget shows calories left or over. Android may delay updating the widget at midnight while the app is closed. |
| Subscription | Monthly and yearly RevenueCat offers, localized prices, eligible introductory offers, and purchase restoration. Builds without a RevenueCat key show a non-charging preview. |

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

No Firebase or RevenueCat project is required to run the preview. Select **Start 3-day free trial** or **Continue in preview** after the plan; neither starts a charge, trial, or entitlement. Then select **Log meal → Try a sample estimate** to try portion editing. The sample is built in and does not analyze a photo. To track actual meals without Firebase, use **Add a dish manually**.

To pin the widget on Android, long-press the launcher home screen, choose **Widgets**, find **CaloSnap**, and add it after completing onboarding.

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

5. Configure RevenueCat and activate a sandbox Plus entitlement (see below). Verify with a real meal photo: pick an image, review the returned dishes/grams/macros, and save. Check that the anonymous account and meal appear in Firebase, and that Storage contains the associated photo. Ops that fail to sync do not stop local logging.

## Connect RevenueCat

1. Register `app.calosnap` for Android and iOS in RevenueCat and connect the corresponding Google Play Console and App Store Connect accounts. Keep store service credentials in the consoles, not in the app.
2. In Play Console, create auto-renewing monthly and yearly base plans, then add trial offers for eligible customers. In App Store Connect, create monthly and yearly auto-renewable products in one subscription group and add introductory offers as needed. In Xcode, select the Runner target and add **Signing & Capabilities → In-App Purchase** for the distribution team. Android already declares `com.android.vending.BILLING` and uses the compatible `singleTop` launch mode.
3. Import the store products into RevenueCat, attach each to the `pro` entitlement, and set a current Offering with Monthly (`$rc_monthly`) and Annual (`$rc_annual`) packages. The app uses the store's currently available offers; it doesn't promise the sample three-day trial to ineligible customers.
4. Use your platform-specific **public SDK keys** when building:

   ```sh
   flutter run --dart-define=REVENUECAT_ANDROID_KEY=goog_YOUR_PUBLIC_KEY
   flutter run --dart-define=REVENUECAT_IOS_KEY=appl_YOUR_PUBLIC_KEY
   ```

   If the entitlement identifier is not `pro`, pass `--dart-define=REVENUECAT_ENTITLEMENT_ID=YOUR_ID`. No key for the current platform means preview mode. RevenueCat uses its anonymous app user ID; use **Settings → Restore purchases** to restore active store purchases after reinstalling. **Manage subscription** opens the store's subscription settings.
5. Test via a Play internal test build with license testers and an iOS sandbox/TestFlight build. Check localized pricing, eligible and ineligible accounts, cancellation, purchase/restore, and access after expiry. Free users can continue past onboarding and log manually. Only the active entitlement unlocks live photo scanning; Firebase AI still needs its own configuration.

## Architecture

- `lib/nutrition.dart`: profile, target math, nutrition/meal models, and calendar streak logic.
- `lib/meal_analysis.dart`: Firebase AI Logic Gemini request, structured response schema, and JSON validation.
- `lib/diary_store.dart`: on-device diary via shared preferences; optional anonymous auth, Firestore sync, and photo storage.
- `lib/purchases.dart`, `lib/paywall.dart`, and `lib/subscription_settings.dart`: RevenueCat offerings, purchases, and entitlement state; non-charging fallback when SDK keys are absent.
- `lib/habit_services.dart`: reminder scheduling and Android widget projection.
- Firebase paths: `users/{uid}` for profile, `users/{uid}/days/{date}/meals/{id}` for logs, `users/{uid}/weights/{date}` for weigh-ins, and Storage `users/{uid}/meals/{date}/{id}` for photos. Rules restrict access to the authenticated owner.

Before Firebase is configured, Profile, diary entries, and weight persist on the current device. The preview does not retroactively upload local-only entries. Anonymous accounts are not linked across devices or guaranteed to survive data clearing.

## Checks

```sh
flutter analyze
flutter test
flutter build apk --debug
```

The suite covers calorie and macro calculations, streaks crossing calendar boundaries, parsing a synthetic response fixture, and onboarding-to-diary logging with portion edits and local persistence. GitHub Actions runs analysis, tests, and a debug APK build.

## What remains before release

- Configure Firebase and verify live auth, rules, storage, and photo recognition against an actual project. Photos and nutrition estimates are approximate; they do not identify allergens or hidden ingredients reliably.
- Configure and verify RevenueCat on Play internal testing and iOS sandbox accounts. Publish the privacy policy and terms before store submission; preview prices are examples, not store offers.
- Build and test on iOS hardware or Simulator. An iOS Home Screen widget (WidgetKit extension with App Groups) is not included.
