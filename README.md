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
| Back end | Vercel Functions | Hobby |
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

**Server on Vercel**
1. Push the project to a GitHub repository and import it into Vercel.
2. Set the Vercel project's **Root Directory** to `server`, Framework Preset to **Other**, and
   Build Command to `npm run build`. Leave Output Directory empty. The `vercel.json` inside `server`
   selects Singapore (`sin1`) and configures the API function.
3. Add these Environment Variables for Preview and Production:
   - `FIREBASE_SERVICE_ACCOUNT`: the complete Firebase service-account JSON.
   - `GEMINI_API_KEY`: a key from Google AI Studio.
   - `PAYPAL_CLIENT_ID` and `PAYPAL_CLIENT_SECRET`: credentials for a PayPal **Sandbox** app.
4. Deploy. Visit the deployment URL; the root page should show `ok`.

The server uses Vercel's `VERCEL_URL` automatically for the PayPal return link. Optional settings:
`GEMINI_MODEL` (default `gemini-3.8-flash`), `PRICE` (default `2.99`), `CURRENCY` (default `USD`),
and `PAYPAL_ENV` (set to `sandbox`; use `live` only for a real deployment). For a custom domain,
you can set `PUBLIC_URL` to that domain with `https://`.

**App**

Copy `config/firebase.example.json` to `config/firebase.json`. Set `API_URL` to your Vercel deployment
URL (no trailing slash) and fill the rest from `google-services.json`:

| Key | Field in google-services.json |
|---|---|
| FIREBASE_API_KEY | client.api_key.current_key |
| FIREBASE_APP_ID | client.client_info.mobilesdk_app_id |
| FIREBASE_SENDER_ID | project_info.project_number |
| FIREBASE_PROJECT_ID | project_info.project_id |

Do not commit `config/firebase.json`, `google-services.json`, or a private service-account key.
`API_URL` is assigned after the first Vercel deployment; it must be the same deployment used to
serve the API.

Firebase Auth and Firestore use FlutterFire plugins, which provide their Android SDK dependencies;
the app does not add a separate native Firebase BoM or unused Analytics SDK.

Then run:

    flutter run --dart-define-from-file=config/firebase.json

Vercel Hobby limits function request bodies to 4.5 MB. Because this app Base64-encodes PDFs before
uploading them, the app now limits PDFs to 3 MB so requests fit within that limit.

## Architecture

    Flutter app --> Firebase Auth / Firestore (read own reports)
        |
        +--> Vercel Function --> Gemini API
                             --> PayPal Orders API v2
                             --> Firestore (writes reports and stored CVs)

| Data | Who can read it |
|---|---|
| `users/{uid}` and `users/{uid}/reports/{id}` | that user |
| `vault/{id}` (original text, corrected CV) and `vault/{id}/parts` (the PDF) | server only |
| `payments/{orderId}`, `usage/{uid}` | server only |

The PDF is split into pieces that fit Firestore's 1 MiB document limit. The free 1 GB database holds
roughly 300 full-size (3 MB) CVs, and far more typical small ones. The corrected CV is never sent to
the phone until the server has checked a completed PayPal capture.

## Tests

    cd server && npm install && npm test   # server rules, including payment verification
    flutter test                 # validation, demo flow, sign-in screen

Manual end-to-end checklist: register; upload a CV for each job role; upload a non-CV PDF and a file
over 3 MB; cancel a PayPal payment; pay with a sandbox buyer and tap Verify; download both PDF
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
