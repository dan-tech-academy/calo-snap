![CaloSnap — Eat well. Snap easy.](docs/banner.png)

[![Flutter CI on main](https://github.com/dan-tech-academy/calo-snap/actions/workflows/flutter.yml/badge.svg?branch=main)](https://github.com/dan-tech-academy/calo-snap/actions/workflows/flutter.yml?query=branch%3Amain)
[![Flutter 3.47.7](https://img.shields.io/badge/Flutter-3.47.7-02569B?logo=flutter)](https://flutter.dev/)
[![Firebase AI Logic](https://img.shields.io/badge/Firebase-AI_Logic-FFCA28?logo=firebase)](https://firebase.google.com/docs/ai-logic)
![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20iOS-172A21)

**CaloSnap is a photo-first food diary for people who want to track calories and macros without looking up every ingredient.** Snap a meal, check the estimated dishes and portions, and save it in a few taps. At a glance, see what you've eaten and how much remains in your daily budget. Pip, the app's little pet, makes the logging streak visible.

## Contents

- [Features](#features)
- [Screenshots](#screenshots)
- [Run locally](#run-locally)
- [Connect Firebase](#connect-firebase)
- [Connect RevenueCat](#connect-revenuecat)
- [Architecture](#architecture)
- [Checks](#checks)
- [Roadmap](#what-remains-before-release)
- [Status](#status)

## Features

| Feature | What it does |
| --- | --- |
| Personal plan | Uses age, sex, height, current and goal weight, activity, and pace to estimate daily calorie and macro targets using Mifflin–St Jeor. Intended for adults; estimates are not medical advice. |
| Photo logging | CaloSnap Plus unlocks camera/gallery estimates from Firebase AI Logic. Review editable portions and save to a meal. Manual logging is free. |
| Daily diary | Calorie progress, remaining calories, protein/carbs/fat, navigation to past days, and a consecutive-day logging streak. |
| Pip | Daily logging affects Pip’s mood; a three-day streak grows a new leaf. |
| Weight trend | Record today's weight and browse seven-day charts in kg or lb. |
| Reminders | Opt-in local notifications for breakfast, lunch, and dinner at times you set. Android may deliver inexact notifications later than requested. |
| Home screen | Android and iOS calorie widgets show calories left or over. iOS offers small and medium widgets. Android may delay updating the widget at midnight while the app is closed. |
| Subscription | Monthly and yearly RevenueCat offers, localized prices, eligible introductory offers, and purchase restoration. Builds without a RevenueCat key show a non-charging preview. |

**Apple-style interface.** Android and iOS share a borderless, orange-accented design with grouped surfaces, collapsing titles, and automatic system light/dark mode.

### From the first photo to a daily habit

1. **Set a target.** Choose a weight goal, pace, and activity level. Review your daily calorie, protein, carb, and fat targets before entering the diary.
2. **Review before logging.** A camera or gallery photo goes to Gemini through Firebase AI Logic. The returned dish list includes estimated grams, kcal, and macros; adjust portions, add or remove dishes, and choose the meal slot. You can also enter a meal without a photo.
3. **Come back at the next meal.** The diary shows a calorie ring, macro progress, and recent days. Pip responds to logging, the weekly chart shows weight trends, and optional reminders and home screen widgets keep the next action close at hand.

## Screenshots

Real Android emulator captures in both system appearances. The meal review shows a **built-in sample**, not a live AI response. The paywall shows **preview prices**, not store offers.

| Screen | Light | Dark |
| :--- | :---: | :---: |
| Onboarding | <img src="docs/screenshots/01-onboarding.png" width="220" alt="CaloSnap onboarding, light mode"> | <img src="docs/screenshots/dark/01-onboarding.png" width="220" alt="CaloSnap onboarding, dark mode"> |
| Personalized plan | <img src="docs/screenshots/02-plan.png" width="220" alt="Daily calorie and macro goals, light mode"> | <img src="docs/screenshots/dark/02-plan.png" width="220" alt="Daily calorie and macro goals, dark mode"> |
| Subscription preview | <img src="docs/screenshots/03-paywall.png" width="220" alt="Example monthly and yearly subscription options, light mode"> | <img src="docs/screenshots/dark/03-paywall.png" width="220" alt="Example monthly and yearly subscription options, dark mode"> |
| Diary | <img src="docs/screenshots/04-diary.png" width="220" alt="Daily calorie ring, macros, and meals, light mode"> | <img src="docs/screenshots/dark/04-diary.png" width="220" alt="Daily calorie ring, macros, and meals, dark mode"> |
| Meal review | <img src="docs/screenshots/05-scan-result.png" width="220" alt="Sample meal estimate with editable portions, light mode"> | <img src="docs/screenshots/dark/05-scan-result.png" width="220" alt="Sample meal estimate with editable portions, dark mode"> |
| Pip | <img src="docs/screenshots/06-pip.png" width="220" alt="Pip and the daily logging streak, light mode"> | <img src="docs/screenshots/dark/06-pip.png" width="220" alt="Pip and the daily logging streak, dark mode"> |
| Weight chart | <img src="docs/screenshots/07-weight.png" width="220" alt="Weekly weight chart, light mode"> | <img src="docs/screenshots/dark/07-weight.png" width="220" alt="Weekly weight chart, dark mode"> |
| Meal reminders | <img src="docs/screenshots/08-reminders.png" width="220" alt="Meal reminder times and toggle, light mode"> | <img src="docs/screenshots/dark/08-reminders.png" width="220" alt="Meal reminder times and toggle, dark mode"> |
| Android widget | <img src="docs/screenshots/09-widget.png" width="220" alt="CaloSnap home screen widget, light mode"> | <img src="docs/screenshots/dark/09-widget.png" width="220" alt="CaloSnap home screen widget, dark mode"> |

### iOS widget preview

| Screen | Light | Dark |
| :--- | :---: | :---: |
| Diary | <img src="docs/screenshots/ios/diary-light.png" width="220" alt="iOS diary, light mode"> | <img src="docs/screenshots/ios/diary-dark.png" width="220" alt="iOS diary, dark mode"> |
| Home screen widget | <img src="docs/screenshots/ios/widget-light.png" width="220" alt="iOS calorie widget, light mode"> | <img src="docs/screenshots/ios/widget-dark.png" width="220" alt="iOS calorie widget, dark mode"> |

## Run locally

Install **Flutter 3.47.7** (Dart 3.13.5; the version pinned in CI). Android needs SDK API 36 and Java 17; iOS requires macOS and Xcode. Both use the bundle ID `app.calosnap`.

```sh
flutter doctor
flutter pub get
flutter devices
flutter run
```

No Firebase or RevenueCat project is required to run the preview. Select **Start 3-day free trial** or **Continue in preview** after the plan; neither starts a charge, trial, or entitlement. Then select **Log meal → Try a sample estimate** to try portion editing. The sample is built in and does not analyze a photo. To track actual meals without Firebase, use **Add a dish manually**.

Complete onboarding before adding the widget. On Android, long-press the home screen, choose **Widgets**, and find **CaloSnap**. On iOS, long-press the Home Screen, select **Edit → Add Widget**, find **CaloSnap**, and choose the small or medium **Calories Remaining** widget.

To verify the widget on Simulator, use `flutter build ios --simulator`. Xcode applies a local ad hoc signature so the app and widget can access their shared App Group. Use `--no-codesign` for a compile check. That flag strips the entitlements the widget uses to read the diary.

## Connect Firebase

1. Create a Firebase project and register the Android and iOS apps as `app.calosnap`.
2. In the Firebase console, enable **Authentication → Sign-in method → Anonymous**, create a **Cloud Firestore** database, and create a **Cloud Storage** bucket. Cloud Storage might require the Blaze plan; check current pricing before enabling it.
3. Open **Firebase AI Logic → Get started** and choose the **Gemini Developer API** backend. Complete its setup in the console. The app defaults to `gemini-2.5-flash`. If it is unavailable for your project, choose a supported multimodal Flash model using `--dart-define=FIREBASE_AI_MODEL=<model-id>`.

   Before enabling [App Check enforcement for Firebase AI Logic](https://firebase.google.com/docs/ai-logic/app-check), register the apps in the Firebase App Check console and follow the [Flutter App Check setup](https://firebase.google.com/docs/app-check/flutter/default-providers). This checkout does **not** activate App Check. Add and initialize the Flutter App Check SDK before making Firebase requests. Use Play Integrity on Android and App Attest or DeviceCheck on iOS; use a registered debug token only for local testing. Verify valid requests before enforcing, and set AI usage limits before shipping.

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
- `lib/habit_services.dart`: reminder scheduling and calorie data shared with the Android and iOS widgets.
- Firebase paths: `users/{uid}` for profile, `users/{uid}/days/{date}/meals/{id}` for logs, `users/{uid}/weights/{date}` for weigh-ins, and Storage `users/{uid}/meals/{date}/{id}` for photos. Rules restrict access to the authenticated owner.

The diary writes to local storage first. Without Firebase, profile, meals, and weight remain on the device. The preview does not retroactively upload local-only entries. Anonymous accounts are not linked across devices or guaranteed to survive data clearing.

| App layer | Where to look |
| --- | --- |
| App shell and theme | [`main.dart`](lib/main.dart), [`apple_theme.dart`](lib/apple_theme.dart), [`design.dart`](lib/design.dart): startup, navigation, shared light/dark tokens, and components |
| User flows | [`onboarding.dart`](lib/onboarding.dart), [`scan_screen.dart`](lib/scan_screen.dart), [`diary_screen.dart`](lib/diary_screen.dart), [`weight_screen.dart`](lib/weight_screen.dart): plan, meal review and editing, diary and Pip, and weekly trends |
| Photo uploads | [`meal_photo_outbox.dart`](lib/meal_photo_outbox.dart): durable local staging for pending uploads, with retry on startup or resume when Firebase is connected |

### Firebase data model

| Service | Path | Data |
| --- | --- | --- |
| Firestore | `users/{uid}` | Profile and inputs used to compute the user's plan |
| Firestore | `users/{uid}/days/{day}` | Calendar date (`YYYY-MM-DD`) |
| Firestore | `users/{uid}/days/{day}/meals/{mealId}` | Meal type, dishes and estimated nutrition, logging time, optional photo reference |
| Firestore | `users/{uid}/weights/{day}` | Date-keyed weight in kilograms |
| Cloud Storage | `users/{uid}/meals/{day}/{mealId}` | Meal photo |

[`firestore.rules`](firestore.rules) scope reads and writes to the authenticated owner and validate basic field shapes. [`storage.rules`](storage.rules) enforce ownership, accepted image content types, and a size limit below 10 MiB. Photo estimates are approximate, not nutrition-label measurements; never use them to identify allergens.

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
- Configure and verify RevenueCat on Play internal testing and iOS sandbox accounts. Publish the privacy policy and terms before store submission; preview prices are examples, not store offers.
- For a physical iOS device or release, use the same signing team for `app.calosnap` and `app.calosnap.CalorieWidget` and enable `group.app.calosnap` for both App IDs.

## Status

| Area | Verification |
| --- | --- |
| Android | The debug APK and the light/dark preview flows were exercised on an Android emulator. The gallery includes the reminders sheet and Android home-screen widget. |
| Firebase | The gallery uses sample results. Live anonymous auth, Firestore/Storage sync and rules, and AI photo estimates have not been verified against a configured project. |
| Store billing | No live or sandbox Play Store or App Store transaction has been verified. See [Connect RevenueCat](#connect-revenuecat) for configuration. |
| iOS | The gallery includes the iOS diary and widget in light and dark mode. The merged build has not been verified on iOS; physical device signing and store purchases still need testing. |

No repository-wide license is declared. The bundled Inter font has its own [SIL Open Font License](assets/fonts/OFL-Inter.txt).
