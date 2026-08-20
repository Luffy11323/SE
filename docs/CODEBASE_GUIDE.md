# SelfEvaluator — Codebase Guide

> **Read-only audit pass.** No source code was modified during the generation of this document.
> Generated: 2026-08-19

---

## Table of Contents

1. [MASTER INDEX](#master-index)
   - [Feature-to-File Map](#feature-to-file-map)
   - [Dead Code / Unclear Files](#dead-code--unclear-files-flagged-for-human-review)
   - [Architecture Summary](#architecture-summary)
2. [File Entries](#file-entries)

---

# MASTER INDEX

## Feature-to-File Map

| Feature / Flow | Files Involved |
|---|---|
| **App Bootstrap & Routing** | `lib/main.dart`, `lib/firebase_options.dart`, `lib/constants/app_routes.dart` |
| **Theming & Design Tokens** | `lib/theme.dart`, `lib/constants/colors.dart` |
| **Global String Constants** | `lib/constants/strings.dart` |
| **Onboarding — Splash** | `lib/screens/onboarding/splash_screen.dart` |
| **Onboarding — Welcome** | `lib/screens/onboarding/welcome_screen.dart` |
| **Auth — Login** | `lib/screens/onboarding/login_screen.dart` |
| **Auth — Sign Up** | `lib/screens/onboarding/signup_screen.dart`, `lib/services/auth_service.dart` *(stub)* |
| **Auth — Profile Setup** | `lib/screens/onboarding/complete_profile_screen.dart` |
| **Main Shell / Bottom Nav** | `lib/screens/dashboard_screen.dart` |
| **Self-Evaluation — Entry** | `lib/screens/self_eval/reflection_home_screen.dart` |
| **Self-Evaluation — Questions (Likert)** | `lib/screens/self_eval/reflection_questions_screen.dart`, `lib/services/question_service.dart`, `lib/models/question_model.dart`, `lib/utils/haptic_feedback.dart` |
| **Self-Evaluation — MCQ Journey** | `lib/screens/self_eval/mcq_session_screen.dart`, `lib/services/journey_service.dart`, `lib/screens/journeys/journeys_dashboard_screen.dart` |
| **Self-Evaluation — Summary** | `lib/screens/self_eval/reflection_summary_screen.dart`, `lib/services/reflection_service.dart` |
| **Self-Evaluation — History** | `lib/screens/self_eval/reflection_history_screen.dart`, `lib/services/reflection_service.dart` |
| **Journeys Dashboard (tab)** | `lib/screens/journeys/journeys_screen.dart`, `lib/screens/journeys/journeys_dashboard_screen.dart`, `lib/services/journey_service.dart` |
| **AI Chatbot** | `lib/screens/chatbot/chatbot_screen.dart` |
| **Profile / Settings** | `lib/screens/profile/settings_screen.dart` |
| **Anonymous Feedback Pools** | `lib/screens/pool/my_pools_screen.dart`, `lib/screens/pool/create_pool_screen.dart`, `lib/screens/pool/anonymous_feedback_screen.dart`, `lib/models/feedback_question_model.dart` |
| **Islamic Wellness** | `lib/screens/islamic_wellness/daily_dua_screen.dart`, `lib/screens/islamic_wellness/daily_hadith_screen.dart`, `lib/screens/islamic_wellness/spiritual_eval_screen.dart` |
| **Shared Widgets** | `lib/widgets/custom_button.dart`, `lib/widgets/loading_spinner.dart` |

---

## Dead Code / Unclear Files — Flagged for Human Review

> WARNING: Do not delete without investigation. These are observations only.

| File | Issue |
|---|---|
| `lib/services/auth_service.dart` | **Empty file** (0 bytes). Placeholder never implemented; all auth is performed inline in individual screens. |
| `lib/services/profile_service.dart` | **Empty file** (0 bytes). Placeholder; profile operations are done inline in `complete_profile_screen.dart` and `settings_screen.dart`. |
| `lib/models/reflection_session.dart` | **Empty file** (0 bytes). Stub model, never used anywhere. |
| `lib/models/reflection_summary.dart` | **Empty file** (0 bytes). Stub model, never used anywhere. |
| `lib/widgets/gentle_summary_card.dart` | **Empty file** (0 bytes). Placeholder widget never implemented; summary UI is built inline in `reflection_summary_screen.dart`. |
| `lib/widgets/question_widget.dart` | **Empty file** (0 bytes). Placeholder widget never implemented; question UI is built inline in `reflection_questions_screen.dart`. |
| `lib/modules/` (entire directory) | Three empty subdirectories: `chatbot/`, `self_eval/`, `spiritual/`. Appear to be planned module structure that was never populated. |
| `lib/screens/islamic_wellness/daily_dua_screen.dart` | Uses **hardcoded dummy dua text**; no dynamic data source. Not reachable from current navigation (no route registered in `main.dart` or `app_routes.dart`). |
| `lib/screens/islamic_wellness/daily_hadith_screen.dart` | Uses **hardcoded dummy hadith text**; no dynamic data source. Not reachable from current navigation. |
| `lib/screens/islamic_wellness/spiritual_eval_screen.dart` | Displays "Coming Soon" placeholder text. Not reachable from current navigation. |
| `lib/screens/pool/my_pools_screen.dart` | Pool feature not wired into `main.dart` router or `app_routes.dart`. Contains a `SharePlus` call with incorrect cast (`message as ShareParams`) — **potential runtime crash**. |
| `lib/screens/pool/create_pool_screen.dart` | Not reachable from registered routes; only reachable via direct `Navigator.push` from `my_pools_screen`. |
| `lib/screens/pool/anonymous_feedback_screen.dart` | Not reachable from registered routes. Uses `RadioGroup<int>` widget which is not a standard Flutter widget — **likely compile error** unless a custom widget exists (not found in codebase). |
| `lib/screens/journeys/journeys_dashboard_screen.dart` | Defines `CategoryJourney` model class also defined in `lib/services/journey_service.dart` — **duplicate class definition** across two files. Also not directly navigated to from `main.dart`; `JourneysScreen` is used instead. |
| `lib/constants/app_routes.dart` | Defines `poolsHome`, `createPool`, `chatbot`, `spiritualReflection` routes that are **never registered** in `main.dart`'s `onGenerateRoute`. |
| `lib/theme.dart` | `appTheme()` function is defined but **never called** in `main.dart` — the app uses inline `ThemeData` instead, making `theme.dart` dead code. |
| `pubspec.yaml` | Lists several packages that appear unused in the codebase: `provider`, `path_provider`, `flutter_chat_types`, `crypto`, `fl_chart`, `flutter_deep_linking`, `go_router`, `csv`, `flutter_facebook_auth`, `shared_preferences`. |

---

## Architecture Summary

### Folder Structure Convention

```
lib/
├── constants/          # App-wide constants (routes, colors, strings)
├── firebase_options.dart
├── main.dart
├── models/             # Plain Dart data classes
├── modules/            # EMPTY — planned feature module structure (unused)
├── screens/
│   ├── chatbot/        # AI chatbot screen
│   ├── dashboard_screen.dart
│   ├── islamic_wellness/  # Placeholder screens, unregistered
│   ├── journeys/       # Journey dashboard and list screens
│   ├── onboarding/     # Splash, welcome, login, signup, profile
│   ├── pool/           # Anonymous feedback feature (partial)
│   ├── profile/        # Settings screen
│   └── self_eval/      # Core self-evaluation screens
├── services/           # Business logic / data access (some are stubs)
├── theme.dart          # Defined but unused
├── utils/              # Utility helpers
└── widgets/            # Shared reusable widgets (some are stubs)
```

### State Management

**Primary: `setState`** — All screens use `StatefulWidget` with `setState` for local UI state. No global state management library (Provider, Riverpod, Bloc, GetX) is used in practice, despite `provider: ^6.1.5` being listed in `pubspec.yaml`. Each screen manages its own loading/data/error states independently.

### Navigation Approach

**Named routes via `MaterialApp.onGenerateRoute`** (defined in `main.dart`). Route names are centralized in `AppRoutes` constants. Direct `Navigator.push` is also used for some screens (e.g., ChatbotScreen, MCQSessionScreen) that are not registered in the route table. Note: `go_router` is listed in `pubspec.yaml` but not used.

### Backend / External Services

- **Firebase Auth** — User authentication (email/password + Google Sign-In)
- **Cloud Firestore** — User profiles (`users` collection), reflection history (`reflections` collection), feedback pools (`feedbackPools` collection)
- **Supabase** (project: `jjnbusmjsgjyjgomhuij`) — Chat history (`chat_history`), journey progress (`journey_progress`, `journey_history`), MCQ drafts (`reflection_drafts`). Supabase Realtime channels are used extensively for live updates.
- **FastAPI backend** (HuggingFace Space: `https://frnklnwrld-Me.hf.space`) — AI chatbot endpoint and journey reset endpoint

### Asset Files

- `assets/data/self_eval_full_questions.json` — Local self-evaluation question bank
- `assets/data/feedback_questions.json` — Anonymous feedback pool questions
- `assets/vid/splash1.mp4` — Splash screen video

---

# File Entries

---

## `lib/main.dart`

**Purpose:** Application entry point; initializes Firebase and Supabase, defines `MaterialApp`, global dark theme, and the named route table via `onGenerateRoute`.

### Classes / Widgets

| Class | Description |
|---|---|
| `MyApp` | Root `StatelessWidget` that configures `MaterialApp` with theme, initial route, and route handler. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `main` | — | `Future<void>` | Async entry point; calls `Firebase.initializeApp`, `Supabase.initialize`, then `runApp(MyApp())`. |
| `build` | `BuildContext context` | `Widget` | Builds the `MaterialApp` with inline dark theme and named route switch-case. |

### State Management

None (StatelessWidget).

### External API / Services

- `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`
- `Supabase.initialize(url: 'https://jjnbusmjsgjyjgomhuij.supabase.co', anonKey: ...)`

> WARNING: Supabase anon key is hardcoded in plain text in this file.

### Firebase Collections Referenced

None directly (routes delegate to screens).

### Internal Imports

- `constants/colors.dart`
- `firebase_options.dart`
- `constants/app_routes.dart`
- `screens/onboarding/splash_screen.dart`
- `screens/onboarding/welcome_screen.dart`
- `screens/onboarding/login_screen.dart`
- `screens/onboarding/signup_screen.dart`
- `screens/onboarding/complete_profile_screen.dart`
- `screens/dashboard_screen.dart`
- `screens/self_eval/reflection_home_screen.dart`
- `screens/self_eval/reflection_questions_screen.dart`
- `screens/self_eval/reflection_summary_screen.dart`
- `screens/self_eval/reflection_history_screen.dart`
- `screens/profile/settings_screen.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:firebase_core/firebase_core.dart`
- `package:firebase_auth/firebase_auth.dart`
- `package:supabase_flutter/supabase_flutter.dart`

---

## `lib/firebase_options.dart`

**Purpose:** Auto-generated by FlutterFire CLI; provides platform-specific `FirebaseOptions` for Android, iOS, macOS, Web, and Windows.

### Classes / Widgets

| Class | Description |
|---|---|
| `DefaultFirebaseOptions` | Static utility class with a `currentPlatform` getter that returns the correct `FirebaseOptions` for the running platform. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `currentPlatform` *(getter)* | — | `FirebaseOptions` | Detects `defaultTargetPlatform` and `kIsWeb`, returns the matching options constant. |

### State Management

None.

### External API / Services

Firebase project `selfevaluator-001` — configured for Web, Android, iOS, macOS, Windows.

### Firebase Collections Referenced

None (configuration only).

### Internal Imports

None.

### External Package Imports

- `package:firebase_core/firebase_core.dart`
- `package:flutter/foundation.dart`

---

## `lib/theme.dart`

**Purpose:** Defines a complete dark-mode `ThemeData` using `AppColors` and Google Fonts (Poppins for headings, Nunito for body text).

> WARNING: Dead code — `appTheme()` is never called in `main.dart`. The app applies its own inline `ThemeData`.

### Classes / Widgets

None.

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `appTheme` | — | `ThemeData` | Returns a fully configured dark `ThemeData` with typography, card, button, input, and bottom-nav themes. |

### State Management

None.

### Internal Imports

- `constants/colors.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:google_fonts/google_fonts.dart`

---

## `lib/constants/app_routes.dart`

**Purpose:** Central registry of all named route strings used for `Navigator.pushNamed` calls.

### Classes / Widgets

| Class | Description |
|---|---|
| `AppRoutes` | Pure-static class holding `const String` route path constants. |

### Public Functions / Methods

None (all members are `static const String` fields).

**Defined Routes:**

| Constant | Path | Registered in main.dart? |
|---|---|---|
| `splash` | `/` | Yes |
| `welcome` | `/welcome` | Yes |
| `login` | `/login` | Yes |
| `signup` | `/signup` | Yes |
| `completeProfile` | `/complete-profile` | Yes |
| `dashboard` | `/dashboard` | Yes |
| `reflectionHome` | `/reflection/home` | Yes |
| `reflectionQuestions` | `/reflection/questions` | Yes |
| `reflectionSummary` | `/reflection/summary` | Yes |
| `reflectionHistory` | `/reflection/history` | Yes |
| `settings` | `/settings` | Yes |
| `poolsHome` | `/pools/home` | **NO** |
| `createPool` | `/pools/create` | **NO** |
| `chatbot` | `/chatbot` | **NO** |
| `spiritualReflection` | `/spiritual` | **NO** |

### State Management

None.

### External Package Imports

None.

---

## `lib/constants/colors.dart`

**Purpose:** Centralizes all color constants used throughout the app under a single `AppColors` class.

### Classes / Widgets

| Class | Description |
|---|---|
| `AppColors` | Static-only class with `const Color` fields and computed `Color` getters for opacity variants. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `mutedText` *(getter)* | — | `Color` | Returns `textLight` at 70% opacity. |
| `faintAccent` *(getter)* | — | `Color` | Returns `accentGreen` at 30% opacity. |
| `faintGreen` *(getter)* | — | `Color` | Returns `accentGreen` at 25% opacity. |

**Color Palette:**

| Token | Value | Role |
|---|---|---|
| `primaryDark` | `#1A0033` | Main background (deep purple) |
| `appBarBackground` | `#1A0033` | App bar background |
| `cardBackground` | `#2A004D` | Card / surface background |
| `textLight` | `#E0E0E0` | Primary text / icon color |
| `accentGreen` | `#00FF80` | Neon green — primary accent and CTA |
| `accentTeal` | `#4ECDC4` | Secondary accent |
| `buttonPrimary` | `#00FF80` | Button background |
| `buttonText` | `#1A0033` | Text on green buttons |
| `errorColor` | `#FF0000` | Error states |
| `warningColor` | `#FFA500` | Warning states |

### External Package Imports

- `package:flutter/material.dart`

---

## `lib/constants/strings.dart`

**Purpose:** Centralizes all user-facing string literals (UI copy, titles, labels, error messages) to facilitate future localization.

### Classes / Widgets

| Class | Description |
|---|---|
| `AppStrings` | Static-only class with `const String` fields for all UI copy. |

### Public Functions / Methods

None.

### State Management

None.

### External Package Imports

None.

---

## `lib/models/question_model.dart`

**Purpose:** Plain Dart data class for a self-evaluation question loaded from the local JSON asset.

### Classes / Widgets

| Class | Description |
|---|---|
| `QuestionModel` | Immutable model with question text, category, and optional metadata fields. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `QuestionModel` *(constructor)* | `String question, String category, String? level, String? tone, int? repeatDelay, int? difficulty` | — | Named required/optional constructor. |
| `fromJson` *(factory)* | `Map<String, dynamic> json` | `QuestionModel` | Deserializes from JSON map; maps `repeat_delay` key to `repeatDelay`. |

### State Management

None (pure data model).

### External Package Imports

None.

---

## `lib/models/feedback_question_model.dart`

**Purpose:** Plain Dart data class for an anonymous-feedback pool question loaded from a local JSON asset.

### Classes / Widgets

| Class | Description |
|---|---|
| `FeedbackQuestion` | Immutable model for a feedback question; adds an `id` field to the question concept. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `FeedbackQuestion` *(constructor)* | `String id, String question, String category, String? level, String? tone, int? repeatDelay, int? difficulty` | — | Named required/optional constructor. |
| `fromJson` *(factory)* | `Map<String, dynamic> json` | `FeedbackQuestion` | Deserializes from JSON map. |

### State Management

None.

### External Package Imports

None.

---

## `lib/models/reflection_session.dart`

**Purpose:** Empty placeholder file — no code.

> WARNING: Dead code / stub. Should be populated or deleted.

---

## `lib/models/reflection_summary.dart`

**Purpose:** Empty placeholder file — no code.

> WARNING: Dead code / stub. Should be populated or deleted.

---

## `lib/services/auth_service.dart`

**Purpose:** Empty placeholder file — all authentication logic currently lives inline in individual screen files.

> WARNING: Dead code / stub. No implemented code.

---

## `lib/services/profile_service.dart`

**Purpose:** Empty placeholder file — all profile-read/write logic lives inline in `complete_profile_screen.dart` and `settings_screen.dart`.

> WARNING: Dead code / stub. No implemented code.

---

## `lib/services/question_service.dart`

**Purpose:** Service that loads `QuestionModel` objects from the bundled JSON asset file.

### Classes / Widgets

| Class | Description |
|---|---|
| `QuestionService` | Stateless service class providing a single `loadQuestions()` method. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `loadQuestions` | — | `Future<List<QuestionModel>>` | Loads `assets/data/self_eval_full_questions.json` via `rootBundle`, parses the `questions` array, returns list of valid `QuestionModel` objects; skips malformed entries. |

### State Management

None.

### Asset Referenced

`assets/data/self_eval_full_questions.json`

### Internal Imports

- `models/question_model.dart`

### External Package Imports

- `dart:convert`
- `package:flutter/foundation.dart`
- `package:flutter/services.dart`

---

## `lib/services/reflection_service.dart`

**Purpose:** Firestore data-access service for creating, querying, and deleting user reflection records.

### Classes / Widgets

| Class | Description |
|---|---|
| `ReflectionService` | Service class wrapping all Firestore operations on the `reflections` collection. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `saveReflection` | `String category, DateTime startedAt, Map<String,int> answers, Map<String,dynamic> summary` | `Future<String?>` | Adds a new document to `reflections` and updates `users/{uid}.lastReflectionDate`; returns new doc ID or `null` on error. |
| `getUserReflections` | — | `Stream<QuerySnapshot>` | Returns a real-time stream of the current user's reflections ordered by `completedAt` descending. |
| `getReflection` | `String reflectionId` | `Future<DocumentSnapshot?>` | Fetches a single reflection document by ID. |
| `deleteReflection` | `String reflectionId` | `Future<bool>` | Verifies ownership then deletes; if no reflections remain, also removes `lastReflectionDate` from the user doc. Returns `true` on success. |

### State Management

None (pure service).

### Firebase Collections Referenced

- `reflections` — stores reflection sessions
- `users` — updates `lastReflectionDate` field

### External Package Imports

- `package:cloud_firestore/cloud_firestore.dart`
- `package:firebase_auth/firebase_auth.dart`
- `package:flutter/foundation.dart`

---

## `lib/services/journey_service.dart`

**Purpose:** Supabase data-access service managing the lifecycle of AI-driven MCQ journey sessions per life-domain category.

### Classes / Widgets

| Class | Description |
|---|---|
| `JourneyService` | Service class wrapping all Supabase queries for journey state, MCQ questions, answers, summaries, history, and statistics. |

> WARNING: `JourneyService` imports `MCQQuestion` from `mcq_session_screen.dart` and `CategoryJourney` from `journeys_dashboard_screen.dart` — this tightly couples a service layer to screen files, which is an anti-pattern.

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `getCategoryStatus` | `String userId, String category` | `Future<CategoryJourney>` | Returns `CategoryJourney` with status (`no_session`/`ongoing`/`completed`) from latest `chat_history` record. |
| `getPendingQuestions` | `String userId, String category` | `Future<List<MCQQuestion>>` | Fetches bot messages with non-null `mcq_question` JSONB field for a given category. |
| `savePartialAnswers` | `String userId, String category, Map<String,String> answers, int currentIndex` | `Future<void>` | Upserts draft progress into `journey_progress` table. |
| `getCumulativeSummary` | `String userId, String category` | `Future<Map<String,String?>>` | Fetches latest bot message's `cumulative_summary`, `progress_note`, and `voice_answer` fields. |
| `resetJourney` | `String userId, String category` | `Future<void>` | Archives `chat_history` rows to `journey_history`, then deletes them and clears `journey_progress`. |
| `loadProgress` | `String userId, String category` | `Future<Map<String,dynamic>?>` | Loads saved draft from `journey_progress` or returns `null`. |
| `getJourneyStats` | `String userId` | `Future<Map<String,int>>` | Aggregates statistics: `total_categories`, `active_journeys`, `completed_journeys`, `total_pending`. |
| `submitAnswerBatch` | `String userId, String category, List<Map<String,String>> answers` | `Future<Map<String,dynamic>?>` | Inserts each answer as a user message into `chat_history`; returns latest bot response fields. |
| `getJourneyHistory` | `String userId, String category` | `Future<List<Map<String,dynamic>>>` | Retrieves archived journey rows from `journey_history`. |
| `hasActiveSession` | `String userId, String category` | `Future<bool>` | Returns `true` if any bot message with non-zero `pending_count` exists for the category. |
| `getLastActivityDate` | `String userId, String category` | `Future<DateTime?>` | Returns the `happened_at` timestamp of the most recent `chat_history` entry. |
| `getTotalQuestionsAnswered` | `String userId, String category` | `Future<int>` | Counts user-type messages in `chat_history` for the category. |

### State Management

None (pure service).

### Supabase Tables Referenced

- `chat_history` — main conversation/journey store
- `journey_progress` — draft/resume progress per category
- `journey_history` — archived completed journeys

### Internal Imports

- `screens/self_eval/mcq_session_screen.dart` (for `MCQQuestion`)
- `screens/journeys/journeys_dashboard_screen.dart` (for `CategoryJourney`)

### External Package Imports

- `package:flutter/foundation.dart`
- `package:supabase_flutter/supabase_flutter.dart`
- `package:http/http.dart`
- `dart:convert`

---

## `lib/utils/haptic_feedback.dart`

**Purpose:** Thin abstraction over the `vibration` package exposing semantic haptic feedback methods.

### Classes / Widgets

| Class | Description |
|---|---|
| `Haptic` | Static utility class with named vibration patterns for different feedback types. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `light` | — | `Future<void>` | Short 10 ms vibration for light feedback. |
| `error` | — | `Future<void>` | Long 500 ms vibration for error feedback. |
| `selection` | — | `Future<void>` | Short 10 ms vibration for selection feedback. |
| `success` | — | `Future<void>` | Two-pulse pattern `[0, 50, 100, 50]` ms for success feedback. |
| `warning` | — | `Future<void>` | 200 ms vibration for warning feedback. |

### State Management

None.

### External Package Imports

- `package:vibration/vibration.dart`

---

## `lib/widgets/custom_button.dart`

**Purpose:** Reusable `ElevatedButton` widget with project-consistent rounded styling and optional color overrides.

### Classes / Widgets

| Class | Description |
|---|---|
| `CustomButton` | `StatelessWidget` wrapping `ElevatedButton` with consistent shape, padding, and color from `AppColors`. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `CustomButton` *(constructor)* | `String text, VoidCallback onPressed, Color? backgroundColor, Color? textColor` | — | Creates the button; `backgroundColor` defaults to `AppColors.buttonPrimary`. |
| `build` | `BuildContext context` | `Widget` | Returns the styled `ElevatedButton`. |

### State Management

None.

### Internal Imports

- `constants/colors.dart`

### External Package Imports

- `package:flutter/material.dart`

---

## `lib/widgets/loading_spinner.dart`

**Purpose:** Centered `CircularProgressIndicator` using the app's accent-green color.

### Classes / Widgets

| Class | Description |
|---|---|
| `LoadingSpinner` | `StatelessWidget` rendering a centered accent-green spinner. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `build` | `BuildContext context` | `Widget` | Returns `Center(child: CircularProgressIndicator(...))`. |

### State Management

None.

### Internal Imports

- `constants/colors.dart`

### External Package Imports

- `package:flutter/material.dart`

---

## `lib/widgets/gentle_summary_card.dart`

**Purpose:** Empty placeholder — no code implemented.

> WARNING: Dead code / stub. Summary card UI is built inline in `reflection_summary_screen.dart`.

---

## `lib/widgets/question_widget.dart`

**Purpose:** Empty placeholder — no code implemented.

> WARNING: Dead code / stub. Question UI is built inline in `reflection_questions_screen.dart`.

---

## `lib/screens/onboarding/splash_screen.dart`

**Purpose:** Full-screen splash with a background video (`splash1.mp4`), app name/tagline fade-in, and 3-second auto-redirect that checks Firebase Auth state.

### Classes / Widgets

| Class | Description |
|---|---|
| `SplashScreen` | `StatefulWidget` entry point shown at app launch. |
| `_SplashScreenState` | State class managing video playback and fade animation; auto-navigates after 3 s. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `initState` | — | `void` | Sets up `VideoPlayerController` for `assets/vid/splash1.mp4` at 2x speed, initializes fade animation, schedules 3 s redirect. |
| `dispose` | — | `void` | Disposes `VideoPlayerController` and `AnimationController`. |
| `build` | `BuildContext context` | `Widget` | Renders video background with gradient overlay, faded app name, and tagline. |

### State Management

`setState` (video initialized flag).

### Navigation Logic

- Auth user present → `AppRoutes.dashboard`
- No user → `AppRoutes.welcome`

### Internal Imports

- `constants/app_routes.dart`
- `constants/colors.dart`
- `constants/strings.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:video_player/video_player.dart`
- `package:firebase_auth/firebase_auth.dart`

---

## `lib/screens/onboarding/welcome_screen.dart`

**Purpose:** Animated welcome screen with a swipeable 3-card carousel explaining the app's value proposition, and a "Continue" button navigating to Login.

### Classes / Widgets

| Class | Description |
|---|---|
| `WelcomeScreen` | `StatefulWidget` presenting the onboarding welcome experience. |
| `_WelcomeScreenState` | State class running entrance animations and rendering the card swiper. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `initState` | — | `void` | Sets up `AnimationController` with fade and scale animations; starts animation. |
| `dispose` | — | `void` | Disposes `AnimationController`. |
| `build` | `BuildContext context` | `Widget` | Renders gradient background, animated title, `CardSwiper` with 3 value-prop cards, and "Continue" button. |

### State Management

None explicit (animation-driven).

### Internal Imports

- `constants/colors.dart`
- `constants/strings.dart`
- `constants/app_routes.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:flutter_card_swiper/flutter_card_swiper.dart`

---

## `lib/screens/onboarding/login_screen.dart`

**Purpose:** Email/password login screen with Google Sign-In option; performs Firebase Auth operations inline.

### Classes / Widgets

| Class | Description |
|---|---|
| `LoginScreen` | `StatefulWidget` for user authentication via email/password or Google. |
| `_LoginScreenState` | State class managing form controllers, loading state, error message, and auth calls. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `initState` | — | `void` | Initializes `AnimationController` for fade-in entrance. |
| `dispose` | — | `void` | Disposes `TextEditingController`s and `AnimationController`. |
| `_loginWithEmail` | — | `Future<void>` | Calls `FirebaseAuth.signInWithEmailAndPassword`; navigates to dashboard on success or sets `_errorMessage`. |
| `_loginWithGoogle` | — | `Future<void>` | Initiates `GoogleSignIn().signIn()`, exchanges tokens for Firebase credential, signs in; navigates to dashboard. |
| `build` | `BuildContext context` | `Widget` | Renders styled login form with email/password fields, login button, Google button, and signup link. |

### State Management

`setState` (loading state, error message).

### External API / Services

- `FirebaseAuth.signInWithEmailAndPassword`
- `FirebaseAuth.signInWithCredential` (Google OAuth)
- `GoogleSignIn().signIn()`

### Internal Imports

- `constants/colors.dart`
- `constants/strings.dart`
- `constants/app_routes.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:firebase_auth/firebase_auth.dart`
- `package:google_sign_in/google_sign_in.dart`

---

## `lib/screens/onboarding/signup_screen.dart`

**Purpose:** Email/password account-creation screen; creates the Firebase user and seeds a Firestore `users` document before navigating to profile completion.

### Classes / Widgets

| Class | Description |
|---|---|
| `SignupScreen` | `StatefulWidget` for new user registration. |
| `_SignupScreenState` | State class managing four form controllers and auth call. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `initState` | — | `void` | Initializes `AnimationController` for fade-in. |
| `dispose` | — | `void` | Disposes four `TextEditingController`s and `AnimationController`. |
| `_signup` | — | `Future<void>` | Validates password match, calls `createUserWithEmailAndPassword`, writes initial user doc to Firestore `users`, navigates to `completeProfile`. |
| `build` | `BuildContext context` | `Widget` | Renders name, email, password, confirm-password fields and signup button. |

### State Management

`setState` (loading state, error message).

### External API / Services

- `FirebaseAuth.createUserWithEmailAndPassword`
- `FirebaseFirestore.collection('users').doc(uid).set(...)`

### Firebase Collections Referenced

- `users` — creates initial document with `email`, `name`, `createdAt`

### Internal Imports

- `constants/colors.dart`
- `constants/strings.dart`
- `constants/app_routes.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:firebase_auth/firebase_auth.dart`
- `package:cloud_firestore/cloud_firestore.dart`

---

## `lib/screens/onboarding/complete_profile_screen.dart`

**Purpose:** Post-signup profile completion screen where the user provides name, age, optional daily reminder time, and a faith-based reminder toggle; schedules local notifications and writes to Firestore.

### Classes / Widgets

| Class | Description |
|---|---|
| `CompleteProfileScreen` | `StatefulWidget` collecting profile info after registration. |
| `_CompleteProfileScreenState` | State class managing the form, `FlutterLocalNotificationsPlugin`, time picker, and timezone scheduling. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `initState` | — | `void` | Initializes timezone data, notification plugin, and entrance animations. |
| `dispose` | — | `void` | Disposes `TextEditingController`s and `AnimationController`. |
| `_pickTime` | `BuildContext context` | `Future<void>` | Shows `showTimePicker` dialog with custom dark theme; stores selected `TimeOfDay`. |
| `_requestNotificationPermission` | — | `Future<bool>` | Requests notification permission via `permission_handler`. |
| `_scheduleDailyReminder` | `TimeOfDay time` | `Future<void>` | Schedules a daily repeating notification at the specified time using `flutter_local_notifications` with timezone-aware `zonedSchedule`. |
| `_saveProfileAndContinue` | — | `Future<void>` | Validates form, writes profile data to Firestore `users` doc (merge), optionally schedules reminder, navigates to dashboard. |
| `build` | `BuildContext context` | `Widget` | Renders animated profile form with name, age, time picker, toggle, and continue button. |

### State Management

`setState` (selected time, religious reminders toggle, loading).

### External API / Services

- `FirebaseFirestore.collection('users').doc(uid).set(..., merge: true)`
- `FlutterLocalNotificationsPlugin.zonedSchedule(...)` — Notification channel: `daily_reflection_reminder`

### Firebase Collections Referenced

- `users` — updates `name`, `age`, `reminderHour`, `reminderMinute`, `religiousRemindersEnabled`, `createdAt`, `updatedAt`

### Internal Imports

- `constants/colors.dart`
- `constants/strings.dart`
- `constants/app_routes.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:firebase_auth/firebase_auth.dart`
- `package:cloud_firestore/cloud_firestore.dart`
- `package:flutter_local_notifications/flutter_local_notifications.dart`
- `package:timezone/timezone.dart`
- `package:timezone/data/latest.dart`
- `package:permission_handler/permission_handler.dart`

---

## `lib/screens/dashboard_screen.dart`

**Purpose:** Main app shell with a 5-tab `BottomNavigationBar`; tab 0 is the home/CTA view, tab 1 embeds `JourneysScreen`, tabs 2–3 are placeholders, and tab 4 pushes `ChatbotScreen`.

### Classes / Widgets

| Class | Description |
|---|---|
| `DashboardScreen` | `StatefulWidget` serving as the main navigation container after login. |
| `_DashboardScreenState` | State class managing selected tab, user data loading, and fade animation. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `initState` | — | `void` | Starts fade animation and calls `_loadUserData()`. |
| `_loadUserData` | — | `Future<void>` | Reads current user's Firestore doc to get `lastReflectionDate` and `religiousRemindersEnabled`. |
| `_onNavItemTapped` | `int index` | `void` | Handles bottom-nav tab selection; tab 4 does `Navigator.push` to `ChatbotScreen`. |
| `_buildHomeContent` | — | `Widget` | Builds the home tab: welcome text, last-reflection date, and CTA card linking to `reflectionHome`. |
| `_getUserFirstName` | — | `String` | Returns first name from `FirebaseAuth.currentUser.displayName` or "Friend". |
| `dispose` | — | `void` | Disposes `AnimationController`. |
| `build` | `BuildContext context` | `Widget` | Renders `IndexedStack` with all tab bodies and `BottomNavigationBar`. |

### State Management

`setState` (selected tab index, last reflection date, reminders flag).

### External API / Services

- `FirebaseFirestore.collection('users').doc(uid).get()`

### Firebase Collections Referenced

- `users` — reads `lastReflectionDate`, `religiousRemindersEnabled`

### Internal Imports

- `constants/colors.dart`
- `constants/strings.dart`
- `constants/app_routes.dart`
- `screens/self_eval/reflection_home_screen.dart`
- `screens/chatbot/chatbot_screen.dart`
- `screens/journeys/journeys_screen.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:firebase_auth/firebase_auth.dart`
- `package:cloud_firestore/cloud_firestore.dart`
- `package:supabase_flutter/supabase_flutter.dart`
- `package:intl/intl.dart`

---

## `lib/screens/self_eval/reflection_home_screen.dart`

**Purpose:** Category-selection grid for the self-evaluation module; shows 11 life-domain categories with live status badges (start / ongoing / completed) sourced from both Supabase and Firestore; subscribes to Supabase Realtime for live updates.

### Classes / Widgets

| Class | Description |
|---|---|
| `CategorySession` | Plain Dart model holding per-category journey status (pending count, last active date, completion flag). |
| `ReflectionHomeScreen` | `StatefulWidget` displaying the category grid. |
| `_ReflectionHomeScreenState` | State class handling data loading, Realtime subscription, and category card rendering. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `initState` | — | `void` | Sets up fade/scale animations, calls `_loadCategoryStatuses()`, and starts Realtime subscription. |
| `_loadCategoryStatuses` | — | `Future<void>` | For each of 11 categories, queries Supabase `chat_history`; falls back to Firestore `reflections` for legacy data. |
| `_setupRealtime` | — | `void` | Subscribes to Supabase Realtime channel `reflection_updates` on `chat_history` filtered by `user_id`; reloads on any change. |
| `_startReflection` | `String category, {bool isContinuing}` | `void` | Navigates to `AppRoutes.reflectionQuestions` passing category, session ID, and MCQ mode flag. |
| `_getStatusText` | `String category` | `String` | Returns human-readable status string for a category (e.g., "3 questions pending", "Last: Aug 5"). |
| `_getStatusColor` | `String category` | `Color` | Returns `Colors.orange` for pending, `AppColors.accentGreen` for completed, or muted for not started. |
| `dispose` | — | `void` | Disposes animation and unsubscribes Realtime channel. |
| `build` | `BuildContext context` | `Widget` | Renders a 2-column `GridView` of animated category cards. |

### State Management

`setState` (session status map, loading flag).

### Supabase Tables Referenced

- `chat_history` — queries per category for `pending_count`, `happened_at`, `id`

### Firebase Collections Referenced

- `reflections` — legacy fallback query per category

### Internal Imports

- `constants/colors.dart`
- `constants/strings.dart`
- `constants/app_routes.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:cloud_firestore/cloud_firestore.dart`
- `package:firebase_auth/firebase_auth.dart`
- `package:supabase_flutter/supabase_flutter.dart`
- `package:intl/intl.dart`

---

## `lib/screens/self_eval/reflection_questions_screen.dart`

**Purpose:** The active question-answering screen supporting two modes: (1) **Likert scale** — loads questions from local JSON asset; (2) **MCQ mode** — loads pending bot-generated MCQ questions from Supabase `chat_history`.

### Classes / Widgets

| Class | Description |
|---|---|
| `ReflectionQuestionsScreen` | `StatefulWidget` accepting category, mode flags, and optional session ID. |
| `_ReflectionQuestionsScreenState` | State class managing question list, current index, answers map, and draft saving. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `initState` | — | `void` | Determines mode and calls `_loadPendingQuestions()` or `_loadQuestions()`. |
| `_loadPendingQuestions` | — | `Future<void>` | Fetches MCQ questions (bot messages with `mcq_question` JSONB) from Supabase; falls back to `_loadQuestions()` if empty. |
| `_loadQuestions` | — | `Future<void>` | Loads `self_eval_full_questions.json`, filters by category, shuffles, takes 10; pre-fills answers with `3` (neutral). |
| `_submitAnswer` | `dynamic answer` | `Future<void>` | Routes to `_submitMCQAnswer` or saves scale answer locally. |
| `_submitMCQAnswer` | `String answer` | `Future<void>` | Inserts user answer into Supabase `chat_history`; advances to next question or navigates to summary. |
| `_saveDraft` | — | `Future<void>` | Upserts current progress to Supabase `reflection_drafts`. |
| `_nextQuestion` | — | `void` | Advances `_currentIndex` or calls `_navigateToSummary()`. |
| `_navigateToSummary` | — | `void` | Pushes `AppRoutes.reflectionSummary` with answers, startedAt, category, and isMCQMode. |
| `_previousQuestion` | — | `void` | Decrements `_currentIndex`. |
| `_saveAndExit` | — | `Future<void>` | Saves draft (if not MCQ mode) then pops. |
| `dispose` | — | `void` | Disposes `AnimationController`. |
| `_buildScaleOptions` | — | `Widget` | Renders 5 Likert scale answer options. |
| `_buildAnswerOption` | `int value, String label` | `Widget` | Renders a single tappable scale option with selection highlight. |
| `_buildMCQOptions` | `List options` | `Widget` | Renders dynamic MCQ options list. |

### State Management

`setState` (questions, current index, answers, loading, saving).

### Supabase Tables Referenced

- `chat_history` — reads pending MCQs; inserts user answers
- `reflection_drafts` — draft progress upsert

### Asset Referenced

`assets/data/self_eval_full_questions.json`

### Internal Imports

- `constants/colors.dart`
- `constants/app_routes.dart`
- `utils/haptic_feedback.dart`

### External Package Imports

- `package:flutter/foundation.dart`
- `package:flutter/material.dart`
- `package:supabase_flutter/supabase_flutter.dart`
- `package:flutter/services.dart`
- `package:http/http.dart`
- `dart:convert`

---

## `lib/screens/self_eval/reflection_summary_screen.dart`

**Purpose:** Post-reflection summary screen with two modes: (1) **Local summary** — heuristic strengths/growth/next-steps based on Likert score distribution; (2) **MCQ/AI summary** — displays AI-generated fields from Supabase, updated live via Realtime. Saves completed reflection to Firestore on "Complete Journey".

### Classes / Widgets

| Class | Description |
|---|---|
| `ReflectionSummaryScreen` | `StatefulWidget` taking answers, startedAt, category, and isMCQMode. |
| `_ReflectionSummaryScreenState` | State class managing AI summary loading, Realtime subscription, save action, and conditional rendering. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `initState` | — | `void` | Starts animation; branches to `_loadAISummary()` + `_setupRealtime()` or `_generateLocalSummary()`. |
| `_loadAISummary` | — | `Future<void>` | Queries latest bot message from Supabase `chat_history` for the category; reads `cumulative_summary`, `progress_note`, `voice_answer`. |
| `_setupRealtime` | — | `void` | Subscribes to `summary_updates` channel on `chat_history`; updates AI fields on new bot messages in real-time. |
| `_generateLocalSummary` | — | `void` | Computes `_strengths`, `_growthAreas`, `_nextSteps` lists from Likert score distribution. |
| `_saveAndReturn` | — | `Future<void>` | MCQ mode: adds completion record to Firestore `reflections`; local mode: calls `ReflectionService.saveReflection`. Navigates to dashboard on success. |
| `dispose` | — | `void` | Disposes animation; unsubscribes Realtime channel if in MCQ mode. |
| `_buildMCQHeader` / `_buildLocalHeader` | — | `Widget` | Renders mode-appropriate header section. |
| `_buildMCQContent` / `_buildLocalContent` | — | `Widget` | Renders mode-appropriate body content. |
| `_buildAISection` | `String title, String content, IconData icon, Color color` | `Widget` | Renders a colored card section for AI-generated content. |
| `_buildSection` | `String title, List<String> items, IconData icon` | `Widget` | Renders a bullet-list card for local summary items. |

### State Management

`setState` (isSaving, isLoading, AI summary strings, local summary lists).

### Supabase Tables Referenced

- `chat_history` — reads `cumulative_summary`, `progress_note`, `voice_answer`

### Firebase Collections Referenced

- `reflections` — writes completion record (MCQ mode) or full reflection (local mode)

### Internal Imports

- `constants/colors.dart`
- `constants/app_routes.dart`
- `services/reflection_service.dart`
- `utils/haptic_feedback.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:cloud_firestore/cloud_firestore.dart`
- `package:firebase_auth/firebase_auth.dart`
- `package:supabase_flutter/supabase_flutter.dart`

---

## `lib/screens/self_eval/reflection_history_screen.dart`

**Purpose:** Displays a chronological list of the user's saved reflections from Firestore, with delete (with undo) and tap-to-view-summary functionality.

### Classes / Widgets

| Class | Description |
|---|---|
| `ReflectionHistoryScreen` | `StatelessWidget` using `StreamBuilder` to reactively display reflection history. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `build` | `BuildContext context` | `Widget` | Renders `StreamBuilder<QuerySnapshot>` over `ReflectionService.getUserReflections()`; shows empty state, error state, or `ListView` of reflection cards. |
| `_confirmDelete` | `BuildContext context, String reflectionId, QueryDocumentSnapshot doc` | `void` | Calls `ReflectionService.deleteReflection`; shows snackbar with UNDO action that restores via `saveReflection`. |

### State Management

None (`StatelessWidget`); relies on `StreamBuilder`.

### Firebase Collections Referenced

- `reflections` — streamed via `ReflectionService.getUserReflections()`

### Internal Imports

- `constants/colors.dart`
- `constants/app_routes.dart`
- `services/reflection_service.dart`
- `utils/haptic_feedback.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:cloud_firestore/cloud_firestore.dart`
- `package:firebase_auth/firebase_auth.dart`
- `package:intl/intl.dart`

---

## `lib/screens/self_eval/mcq_session_screen.dart`

**Purpose:** AI-driven MCQ session screen for a specific category; starts a new journey by inserting a trigger message into Supabase, then loads bot-generated MCQ questions via `JourneyService`; subscribes to Realtime for live question delivery; supports answer submission, partial-progress save, and session reset.

### Classes / Widgets

| Class | Description |
|---|---|
| `MCQQuestion` | Immutable model for a single MCQ with id, question text, options list, and optional record ID. |
| `MCQSessionScreen` | `StatefulWidget` for AI-driven category MCQ journey. |
| `_MCQSessionScreenState` | State class managing question loading, answer submission, Realtime updates, and completion dialog. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `MCQQuestion.fromMap` | `Map<String,dynamic> map` | `MCQQuestion` | Factory deserializer. |
| `initState` | — | `void` | Sets up fade/slide animations, starts session or loads pending questions, sets up Realtime. |
| `_startNewSession` | — | `Future<void>` | Inserts a trigger user message into `chat_history` to initiate MCQ generation; waits 2 s then loads questions. |
| `_loadPendingQuestions` | — | `Future<void>` | Calls `JourneyService.getPendingQuestions`; loads summary if none pending. |
| `_loadSummary` | — | `Future<void>` | Calls `JourneyService.getCumulativeSummary` and updates state. |
| `_setupRealtime` | — | `void` | Subscribes to `mcq_session_{category}` channel on `chat_history`; refreshes questions and updates summary on bot messages. |
| `_submitAnswer` | `String answer` | `Future<void>` | Saves answer locally, inserts user message into `chat_history`, calls `JourneyService.savePartialAnswers`, advances or shows completion dialog. |
| `_showCompletionDialog` | — | `void` | Shows celebration `AlertDialog`. |
| `_resetSession` | — | `Future<void>` | Confirms with dialog then calls `JourneyService.resetJourney`. |
| `dispose` | — | `void` | Disposes animation and unsubscribes Realtime channel. |
| `_buildLoadingState` | — | `Widget` | Renders loading spinner with contextual text. |
| `_buildQuestionView` | — | `Widget` | Renders progress bar, question card, and option buttons with slide/fade animations. |
| `_buildOptionButton` | `String option, int index` | `Widget` | Renders a single lettered MCQ option button. |
| `_buildSummaryView` | — | `Widget` | Renders completion summary with AI content sections. |
| `_buildSummarySection` | `String title, String content, IconData icon, Color color` | `Widget` | Renders a colored summary section card. |

### State Management

`setState` (questions, currentIndex, answers, loading, submitting, AI summary fields).

### Supabase Tables Referenced

- `chat_history` — inserts trigger/answer messages; reads pending MCQs via JourneyService

### Internal Imports

- `constants/colors.dart`
- `services/journey_service.dart`
- `utils/haptic_feedback.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:supabase_flutter/supabase_flutter.dart`
- `package:http/http.dart`
- `dart:convert`

---

## `lib/screens/journeys/journeys_screen.dart`

**Purpose:** The "Journeys" tab in the main dashboard; shows active category journeys pulled from Supabase `chat_history` grouped by category, plus a list of not-yet-started categories; tapping any card navigates to `ChatbotScreen`.

> WARNING: All journey cards route to `ChatbotScreen` regardless of category — this may be unintentional. `JourneysDashboardScreen` (a separate screen) correctly routes to `MCQSessionScreen` per category.

### Classes / Widgets

| Class | Description |
|---|---|
| `CategoryProgress` | Plain Dart model aggregating message count, pending count, summary, and date for a category. |
| `JourneysScreen` | `StatefulWidget` embedded as tab 1 in `DashboardScreen`. |
| `_JourneysScreenState` | State class loading category progress, subscribing to Realtime, and rendering cards. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `initState` | — | `void` | Calls `_loadCategoryProgress()` and `_setupRealtime()`. |
| `_loadCategoryProgress` | — | `Future<void>` | Queries all `chat_history` rows for the user; groups by `category_context` into `CategoryProgress` objects. |
| `_setupRealtime` | — | `void` | Subscribes to `journeys_updates` channel; reloads on any change. |
| `_getCategoryConfig` | `String category` | `Map<String,dynamic>` | Looks up color/icon config for a category from the local list. |
| `_startNewJourney` | `String category` | `void` | Pushes `ChatbotScreen` (the category parameter is ignored). |
| `_buildCategoryCard` | `CategoryProgress progress` | `Widget` | Renders a rich card with summary, progress note, pending count, and message stats. |
| `_buildStatChip` | `IconData icon, String label, Color color` | `Widget` | Renders a small chip with icon and label. |
| `_buildEmptyCategoryCard` | `Map<String,dynamic> categoryConfig` | `Widget` | Renders a muted card for categories with no activity. |
| `_formatDate` | `String isoDate` | `String` | Returns relative date string ("Today", "Yesterday", "N days ago", or formatted date). |
| `dispose` | — | `void` | Unsubscribes Realtime channel. |

### State Management

`setState` (category progress map, loading flag).

### Supabase Tables Referenced

- `chat_history` — reads all messages grouped by category

### Internal Imports

- `constants/colors.dart`
- `screens/chatbot/chatbot_screen.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:supabase_flutter/supabase_flutter.dart`
- `package:intl/intl.dart`

---

## `lib/screens/journeys/journeys_dashboard_screen.dart`

**Purpose:** Alternative journeys dashboard (not in the main navigation tab) that properly routes to `MCQSessionScreen` per category; groups journeys by status (ongoing / completed / not-started) and shows an overview stats card.

> WARNING: `CategoryJourney` is defined here AND in `journey_service.dart` — duplicate class definition.

### Classes / Widgets

| Class | Description |
|---|---|
| `CategoryJourney` | Model with category name, status string, pending count, lastActive, sessionId, summary. **Duplicated in `journey_service.dart`.** |
| `JourneysDashboardScreen` | `StatefulWidget` for the full journeys dashboard. |
| `_JourneysDashboardScreenState` | State class managing journey loading, Realtime, and per-journey CRUD. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `initState` | — | `void` | Calls `_loadJourneys()` and `_setupRealtime()`. |
| `_loadJourneys` | — | `Future<void>` | Calls `JourneyService.getCategoryStatus` for each of 11 categories. |
| `_setupRealtime` | — | `void` | Subscribes to `journeys_dashboard` channel on `chat_history`; reloads all journeys on change. |
| `_startOrResumeJourney` | `String category` | `Future<void>` | Pushes `MCQSessionScreen` as new or resumed session; reloads journeys on return. |
| `_showResetDialog` | `String category` | `Future<void>` | Confirms reset via dialog; calls `_resetJourney`. |
| `_resetJourney` | `String category` | `Future<void>` | Calls `JourneyService.resetJourney`; reloads journeys. |
| `_getCategoryConfig` | `String category` | `Map<String,dynamic>` | Returns icon/color/description for a category. |
| `_formatDate` | `DateTime? date` | `String` | Returns relative date string. |
| `_buildJourneyCard` | `String category, CategoryJourney journey` | `Widget` | Renders a rich gradient card with status badge, summary, last-active date, and reset button. |
| `_buildStatItem` | `String label, String value, Color color` | `Widget` | Renders a stats column (number + label). |
| `dispose` | — | `void` | Unsubscribes Realtime channel. |

### State Management

`setState` (journeys map, loading flag).

### Supabase Tables Referenced

- `chat_history` — via `JourneyService.getCategoryStatus`

### Internal Imports

- `constants/colors.dart`
- `screens/self_eval/mcq_session_screen.dart`
- `services/journey_service.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:supabase_flutter/supabase_flutter.dart`
- `package:intl/intl.dart`

---

## `lib/screens/chatbot/chatbot_screen.dart`

**Purpose:** Full-featured AI chatbot screen with text input, speech-to-text (long-press mic), text-to-speech for bot responses, Supabase Realtime message streaming, journey progress display card, and voice language switching (en-US / ur-PK).

### Classes / Widgets

| Class | Description |
|---|---|
| `ChatMessage` | Immutable model with `isBot`, `content`, and `timestamp`. |
| `ChatbotScreen` | `StatefulWidget` for the AI chat interface. |
| `_ChatbotScreenState` | State class managing messages, STT/TTS, Realtime subscription, and journey state. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `initState` | — | `void` | Initializes wave animation, speech/TTS, loads history, sets up Realtime, adds scroll listener. |
| `_initControllers` | — | `void` | Sets up looping wave `AnimationController`. |
| `_initSpeechAndTts` | — | `Future<void>` | Initializes `SpeechToText` and `FlutterTts` with language (en-US), rate 0.6, pitch 1.1, volume 1.0. |
| `_loadInitialHistory` | — | `Future<void>` | Loads last 50 messages from Supabase `chat_history` ordered by `happened_at`. |
| `_setupRealtime` | — | `void` | Subscribes to `chat_history` channel; deduplicates and appends new messages; updates journey state; auto-plays TTS for bot messages. |
| `_resetJourney` | — | `Future<void>` | Confirms with dialog then calls `POST /reset-journey/{userId}` on backend. |
| `_startListening` | — | `Future<void>` | Starts `SpeechToText.listen()` for up to 30 s with 5 s pause; auto-sends on final result. |
| `_stopListening` | — | `Future<void>` | Stops `SpeechToText`. |
| `_speak` | `String text` | `Future<void>` | Speaks text via `FlutterTts`. |
| `_sendMessage` | `String text, {bool fromVoice}` | `Future<void>` | Posts to `POST /chat` backend; adds bot reply to UI; saves both messages to Supabase `chat_history`. |
| `_scrollToBottom` | `{bool animate}` | `void` | Scrolls the message list to the bottom. |
| `_scrollListener` | — | `void` | Unfocuses keyboard when scrolling past 100px. |
| `_buildWaveform` | — | `Widget` | Animated waveform bars shown during STT listening. |
| `_buildJourneySummaryCard` | — | `Widget` | Renders journey progress card (summary, progress note, pending count) when journey data is available. |
| `dispose` | — | `void` | Unsubscribes Realtime, disposes controllers, stops TTS/STT. |

### State Management

`setState` (messages, isTyping, isListening, isSpeaking, journey state, live transcription, TTS status).

### External API / Services

| Endpoint | Method | Payload | Description |
|---|---|---|---|
| `https://frnklnwrld-Me.hf.space/chat` | `POST` | `{message, user_id, category}` | Sends user message; receives `voice_answer`, `cumulative_summary`, `progress_note`, `pending_count`. |
| `https://frnklnwrld-Me.hf.space/reset-journey/{userId}` | `POST` | `{category}` | Resets journey for a given user. |

### Supabase Tables Referenced

- `chat_history` — reads history (initial load + Realtime); inserts user messages + bot responses

### Internal Imports

- `constants/colors.dart`
- `constants/strings.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:supabase_flutter/supabase_flutter.dart`
- `package:vibration/vibration.dart`
- `package:speech_to_text/speech_to_text.dart`
- `package:flutter_tts/flutter_tts.dart`
- `package:http/http.dart`
- `dart:convert`

---

## `lib/screens/profile/settings_screen.dart`

**Purpose:** Settings screen for managing daily reminder time, faith-based reminder toggle, and logout; persists preferences to Firestore and reschedules local notifications.

### Classes / Widgets

| Class | Description |
|---|---|
| `SettingsScreen` | `StatefulWidget` for app settings. |
| `_SettingsScreenState` | State class managing reminder time, faith toggle, notification scheduling, and logout. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `initState` | — | `void` | Initializes timezones, notification plugin, loads user settings from Firestore. |
| `_initializeNotifications` | — | `Future<void>` | Initializes `FlutterLocalNotificationsPlugin` with Android settings. |
| `_loadUserSettings` | — | `Future<void>` | Reads `reminderHour`, `reminderMinute`, `religiousRemindersEnabled` from Firestore `users` doc. |
| `_pickTime` | `BuildContext context` | `Future<void>` | Shows time picker; calls `_saveAndRescheduleReminder` on selection. |
| `_saveAndRescheduleReminder` | `TimeOfDay time` | `Future<void>` | Updates Firestore `users` doc; reschedules notification if faith reminders enabled. |
| `_toggleFaithReminders` | `bool value` | `Future<void>` | Toggles `religiousRemindersEnabled` in Firestore; schedules or cancels notification. |
| `_requestNotificationPermission` | — | `Future<bool>` | Requests notification permission via `permission_handler`. |
| `_scheduleDailyReminder` | `TimeOfDay time` | `Future<void>` | Schedules daily repeating notification at the given time using `zonedSchedule`. |
| `_logout` | — | `Future<void>` | Calls `FirebaseAuth.signOut()` then navigates to login. |
| `build` | `BuildContext context` | `Widget` | Renders a `ListView` with time tile, faith toggle, and logout tile. |

### State Management

`setState` (reminder time, religious reminders flag, loading).

### Firebase Collections Referenced

- `users` — reads/updates `reminderHour`, `reminderMinute`, `religiousRemindersEnabled`, `updatedAt`

### Internal Imports

- `constants/colors.dart`
- `constants/app_routes.dart`

### External Package Imports

- `package:flutter/foundation.dart`
- `package:flutter/material.dart`
- `package:firebase_auth/firebase_auth.dart`
- `package:cloud_firestore/cloud_firestore.dart`
- `package:flutter_local_notifications/flutter_local_notifications.dart`
- `package:timezone/timezone.dart`
- `package:timezone/data/latest.dart`
- `package:permission_handler/permission_handler.dart`

---

## `lib/screens/pool/anonymous_feedback_screen.dart`

**Purpose:** Displays a feedback form for anonymous respondents using questions from a Firestore pool document; submits responses as a Firestore sub-collection document.

> WARNING: Not reachable from current navigation. Uses `RadioGroup<int>` which is not a standard Flutter widget — likely a compile/runtime error unless a custom widget exists (not found in codebase).

### Classes / Widgets

| Class | Description |
|---|---|
| `AnonymousFeedbackScreen` | `StatefulWidget` requiring `poolId` and `shareToken`. |
| `_AnonymousFeedbackScreenState` | State class loading questions from pool and handling form submission. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `initState` | — | `void` | Calls `_loadQuestions()`. |
| `_loadQuestions` | — | `Future<void>` | Reads `feedbackPools/{poolId}` from Firestore to get question IDs; loads `feedback_questions.json` asset and filters to matching questions. |
| `_submitFeedback` | — | `Future<void>` | Validates all questions answered; submits answers + text feedback to Firestore `feedbackPools/{poolId}/submissions`. |
| `_showThankYouScreen` | `BuildContext context` | `void` | Shows thank-you dialog navigating back to root. |
| `_confirmExit` | `BuildContext context` | `void` | Shows discard confirmation if any answers have been entered. |

### State Management

`setState` (questions list, answers map, text feedback).

### Firebase Collections Referenced

- `feedbackPools/{poolId}` — reads question IDs
- `feedbackPools/{poolId}/submissions` — writes anonymous submission

### Internal Imports

- `models/feedback_question_model.dart`

### External Package Imports

- `dart:convert`
- `package:flutter/material.dart`
- `package:cloud_firestore/cloud_firestore.dart`
- `package:flutter/services.dart`
- `package:vibration/vibration.dart`

---

## `lib/screens/pool/create_pool_screen.dart`

**Purpose:** Allows authenticated users to create a new anonymous feedback pool by selecting a category; generates a secure shareable token and saves the pool to Firestore.

> WARNING: Not directly reachable from registered named routes.

### Classes / Widgets

| Class | Description |
|---|---|
| `CreatePoolScreen` | `StatefulWidget` for pool creation. |
| `_CreatePoolScreenState` | State class managing category selection, question loading, and Firestore write. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `initState` | — | `void` | Calls `_loadFeedbackQuestions()`. |
| `_loadFeedbackQuestions` | — | `Future<void>` | Loads `assets/data/feedback_questions.json` into `_availableQuestions`. |
| `_generateSecureRandomToken` | `int length` | `String` | Uses `Random.secure()` to generate a base64URL-encoded token. |
| `_createFeedbackPool` | — | `Future<void>` | Validates inputs; creates Firestore `feedbackPools` document with `ownerUserId`, `category`, `shareLinkToken`, `selectedQuestionIds`. |
| `build` | `BuildContext context` | `Widget` | Renders category dropdown and "Generate Shareable Link" button. |

### State Management

`setState` (selected category, loading questions, creating pool).

### Firebase Collections Referenced

- `feedbackPools` — creates new pool document

### Internal Imports

- `constants/colors.dart`
- `models/feedback_question_model.dart`

### External Package Imports

- `dart:convert`
- `dart:math`
- `package:flutter/material.dart`
- `package:cloud_firestore/cloud_firestore.dart`
- `package:firebase_auth/firebase_auth.dart`
- `package:flutter/services.dart`

---

## `lib/screens/pool/my_pools_screen.dart`

**Purpose:** Shows the authenticated user's feedback pools (via Firestore `StreamBuilder`) with real-time submission counts (via nested `StreamBuilder`) and share-link functionality.

> WARNING: Not directly reachable from registered named routes. Contains an incorrect `SharePlus` call — `message as ShareParams` will crash at runtime.

### Classes / Widgets

| Class | Description |
|---|---|
| `MyPoolsScreen` | `StatefulWidget` displaying the user's created pools. |
| `_MyPoolsScreenState` | State class managing pool stream and share action. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `_refreshPools` | — | `Future<void>` | Triggers `setState` to rebuild. |
| `build` | `BuildContext context` | `Widget` | Renders `StreamBuilder` over `feedbackPools` collection filtered by owner UID; shows pool cards with share button. |

### State Management

`setState` (via `_refreshPools`); primarily reactive via `StreamBuilder`.

### Firebase Collections Referenced

- `feedbackPools` — reads user's pools
- `feedbackPools/{poolId}/submissions` — reads submission count via nested `StreamBuilder`

### Internal Imports

- `constants/colors.dart`
- `screens/pool/create_pool_screen.dart`

### External Package Imports

- `package:flutter/material.dart`
- `package:cloud_firestore/cloud_firestore.dart`
- `package:firebase_auth/firebase_auth.dart`
- `package:share_plus/share_plus.dart`
- `package:vibration/vibration.dart`

---

## `lib/screens/islamic_wellness/daily_dua_screen.dart`

**Purpose:** Placeholder screen displaying a single hardcoded Arabic dua with transliteration and English meaning.

> WARNING: Unregistered route. Hardcoded data. No dynamic data source.

### Classes / Widgets

| Class | Description |
|---|---|
| `DailyDuaScreen` | `StatelessWidget` displaying a static dua card. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `build` | `BuildContext context` | `Widget` | Renders a `Card` with Arabic text (RTL), transliteration, and English meaning. |

### State Management

None.

### Internal Imports

- `constants/strings.dart`
- `constants/colors.dart`

### External Package Imports

- `package:flutter/material.dart`

---

## `lib/screens/islamic_wellness/daily_hadith_screen.dart`

**Purpose:** Placeholder screen displaying a single hardcoded hadith with its source.

> WARNING: Unregistered route. Hardcoded data. No dynamic data source.

### Classes / Widgets

| Class | Description |
|---|---|
| `DailyHadithScreen` | `StatelessWidget` displaying a static hadith card. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `build` | `BuildContext context` | `Widget` | Renders a `Card` with hadith text and source citation. |

### State Management

None.

### Internal Imports

- `constants/strings.dart`
- `constants/colors.dart`

### External Package Imports

- `package:flutter/material.dart`

---

## `lib/screens/islamic_wellness/spiritual_eval_screen.dart`

**Purpose:** "Coming soon" placeholder for a future spiritual evaluation MCQ feature.

> WARNING: Unregistered route. No implemented functionality.

### Classes / Widgets

| Class | Description |
|---|---|
| `SpiritualEvalScreen` | `StatelessWidget` displaying placeholder "coming soon" text. |

### Public Functions / Methods

| Name | Parameters | Return Type | Description |
|---|---|---|---|
| `build` | `BuildContext context` | `Widget` | Renders a centered icon and "coming soon" text. |

### State Management

None.

### Internal Imports

- `constants/strings.dart`

### External Package Imports

- `package:flutter/material.dart`

---

## `lib/modules/chatbot/` · `lib/modules/self_eval/` · `lib/modules/spiritual/`

**Purpose:** All three are **empty directories**. Represent a planned module-based architecture refactor that was never populated.

> WARNING: Dead directories. Consider removing or populating.

---

*End of CODEBASE_GUIDE.md — all files in `lib/` have been documented.*
