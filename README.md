# CareerPilot AI

Android app (Flutter) that analyses a PDF CV against a job role with Google Gemini, and unlocks an
AI-corrected PDF after a PayPal payment.

## Features

From the proposal: registration and login, PDF upload, six job roles, CV score and error report,
missing skills and suggestions, AI-corrected CV, PayPal payment, PDF download, cloud database.

Added: job-advertisement matching, cover letter, interview practice, score history and progress
chart, two PDF designs, CV editing before download, original-text comparison, CV writing tips,
dark gradient design, password reset, report and account deletion, daily AI usage limit, demo mode.

## 1. Try it first (demo mode, no accounts)

Install Flutter (stable, 3.47 or newer) and Android Studio, then in this folder:

    dart tool/setup.dart
    flutter pub get
    flutter run

Demo mode uses made-up sample results. It does not read your PDF, call AI or charge money.

No local Flutter? Push this folder to a GitHub repository. The "Build and test" workflow builds an
APK you can download from the run's page (Actions tab).

## 2. Connect the real services (no billing card)

| Part | Service | Plan |
|---|---|---|
| Login, database, stored CVs | Firebase Authentication and Firestore | Spark (free) |
| Back end | Render web service | Free |
| AI | Gemini API key from Google AI Studio | Free tier (do not link billing) |
| Payments | PayPal developer sandbox | Free |

**Firebase**
1. Create a project and leave it on Spark. Enable **Authentication > Email/Password** and **Firestore**.
   Do not enable Storage or Functions.
2. Publish the rules: paste the contents of `firestore.rules` into Firestore > Rules.
3. Add an Android app with package name `lk.careerpilot.careerpilot_ai`.
4. Download `google-services.json` and place it at `android/app/google-services.json`. The Google
   Services Gradle plugin is applied when this file is present.
5. Project settings > Service accounts > **Generate new private key**. This JSON file is a password
   for your whole project: never commit it or put it in the app.

**Server on Render**
1. Push this folder to a private GitHub repository.
2. In Render choose **New > Blueprint** and pick the repository (it reads `render.yaml`).
3. Enter `FIREBASE_SERVICE_ACCOUNT` (the whole JSON file as the value), `GEMINI_API_KEY`,
   `PAYPAL_CLIENT_ID` and `PAYPAL_CLIENT_SECRET`.
4. Open the service URL. It should show `ok`.

Optional variables: `GEMINI_MODEL`, `PRICE`, `CURRENCY`, `PAYPAL_ENV` (`sandbox` or `live`).

**App**

Copy `config/firebase.example.json` to `config/firebase.json`. Set `API_URL` to the Render URL (no
trailing slash) and fill the rest from `google-services.json`:

| Key | Field in google-services.json |
|---|---|
| FIREBASE_API_KEY | client.api_key.current_key |
| FIREBASE_APP_ID | client.client_info.mobilesdk_app_id |
| FIREBASE_SENDER_ID | project_info.project_number |
| FIREBASE_PROJECT_ID | project_info.project_id |

Do not commit `google-services.json` or a private service-account key. The Google sign-in button is
currently hidden, so Google OAuth setup and `FIREBASE_WEB_CLIENT_ID` are not needed.

Firebase Auth and Firestore use FlutterFire plugins, which provide their Android SDK dependencies;
the app does not add a separate native Firebase BoM or unused Analytics SDK.

Then run:

    flutter run --dart-define-from-file=config/firebase.json

**Before a demo:** the free server sleeps after about 15 minutes idle and takes about a minute to
wake. Open its URL a few minutes early.

## Architecture

    Flutter app --> Firebase Auth / Firestore (read own reports)
        |
        +--> Server (Render) --> Gemini API
                             --> PayPal Orders API v2
                             --> Firestore (writes reports and stored CVs)

| Data | Who can read it |
|---|---|
| `users/{uid}` and `users/{uid}/reports/{id}` | that user |
| `vault/{id}` (original text, corrected CV) and `vault/{id}/parts` (the PDF) | server only |
| `payments/{orderId}`, `usage/{uid}` | server only |

The PDF is split into pieces that fit Firestore's 1 MiB document limit. The free 1 GB database holds
roughly 200 full-size (5 MB) CVs, and far more typical small ones. The corrected CV is never sent to
the phone until the server has checked a completed PayPal capture.

## Tests

    cd server && npm install && npm test   # server rules, including payment verification
    flutter test                 # validation, demo flow, sign-in screen

Manual end-to-end checklist: register; upload a CV for each job role; upload a non-CV PDF and a file
over 5 MB; cancel a PayPal payment; pay with a sandbox buyer and tap Verify; download both PDF
designs; delete a report; delete the account.

## Known limits

- English, text-based PDF CVs only. The PDF export uses Latin characters; others print as `?`.
- AI scores and rewrites can be wrong. Users must check the result.
- **Live payments from Sri Lanka:** check PayPal's current terms for a Sri Lankan account before
  going live; charging local buyers may not be supported. The sandbox is unaffected.
- **Google Play:** selling a digital download inside a Play app normally requires Google Play
  Billing, not PayPal. Distribute as an APK, as the proposal states.
- **Privacy:** CVs hold personal data. Check Google's Gemini API data-use terms (free and paid tiers
  differ; on the free tier Google may use submitted content to improve its products) and publish a privacy policy before real users.
- Before public release also enable Firebase App Check and email verification.
