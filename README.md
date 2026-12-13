# Klan Driver

![Flutter 3.38](readme-badges/flutter.svg)
![Dart 3.10](readme-badges/dart.svg)
![Kotlin, one small file](readme-badges/kotlin.svg)
![Android 7.0 and up](readme-badges/android.svg)
![SQLite offline cache](readme-badges/sqlite.svg)
![State: Riverpod](readme-badges/riverpod.svg)
![flutter analyze: no issues](readme-badges/analyze.svg)

An Android app for Klan Logistics drivers. A driver signs in and sees how they are doing against the targets the business sets for them, area by area, with the records behind every number. It keeps working when the signal drops, because the drivers it is built for often have a cheap phone and a poor connection.

I built it over one weekend as the take-home assignment. This README starts with what the brief asked for (how to build and run it, the decisions I made and why, and what I'd do with more time). After that there is a walk through the screens and a tour of the folders and the tests.

## Contents

1. [Installing the app](#installing-the-app)
2. [How to build and run it](#how-to-build-and-run-it)
3. [Decisions and why](#decisions-and-why)
4. [Things in the API that looked wrong or unclear](#things-in-the-api-that-looked-wrong-or-unclear)
5. [What I would do with more time](#what-i-would-do-with-more-time)
6. [A walk through the screens](#a-walk-through-the-screens)
7. [How the code is laid out](#how-the-code-is-laid-out)
8. [Testing, and the chaos folder](#testing-and-the-chaos-folder)

## Installing the app

The quickest way to try it is the signed APK on the [Releases page](../../releases). It is built and signed by the CI pipeline in this repository, not on my laptop.

1. Open the latest release on an Android phone (7.0 or later) and download `klan-driver-app-<version>.apk`.
2. Open the file. Android will ask you to allow installs from the browser or files app that you used. Allow it for this one install.
3. Open **Klan Driver** and sign in with the username and password Klan sent.

The app hides its contents from screenshots and the recent-apps view by default, because the numbers are personal. If you want to take screenshots, turn off **Hide my numbers when I switch apps** in Settings.

Each release also has a `.sha256` file next to the APK, so you can check the download is the one the pipeline built:

```bash
sha256sum -c klan-driver-app-<version>.apk.sha256
```

## How to build and run it

You need:

- Flutter 3.38.6 (Dart 3.10.7). Newer versions will probably work, but this is the one I used.
- JDK 17 or newer and the Android SDK, which come with Android Studio.
- An Android phone or emulator on Android 7.0 or later.

Get the code and the packages:

```bash
git clone https://github.com/g98yjc5fpy-lab/klan-driver-app.git
cd klan-driver-app
flutter pub get
```

Run it on a connected phone or emulator:

```bash
flutter run
```

Run the checks:

```bash
flutter analyze
flutter test
```

Build an APK yourself:

```bash
flutter build apk --release
```

A build made this way on your own machine is signed with the debug key, so it is fine for trying out but not what I would hand to drivers. The signed APK is built by the CI pipeline (see below) and attached to the GitHub Release.

### Signing in

There are no credentials in this repository, and none are built into the app. Sign in with the username and password Klan sent for this assignment. The app sends them to the API's own sign-in endpoint and nothing else. The first sign-in needs a connection. After that, the app shows the last numbers it saved even with no signal.

## Decisions and why

I wrote these down as I went, so each one has a reason. Where I picked something because it was the safer choice, I say so.

### The app only shows what the API gives it

The brief says the app needs no thresholds of its own, because every measure carries its own target and bands. So there are no hard-coded targets, cut-offs or colours tied to a number anywhere in the code. If Klan changes a target tomorrow, the app follows without a new release. Status is worked out from the measure's own target and direction ("higher is better" or "lower is better"). Where the API gives bands (the overall score does), I show the bands in the order it sends them.

### Low-end phones and drivers who may struggle to read a screen

I designed for a 2 GB phone first and a nice phone second.

- No blur, no heavy animation, no large images. The truck illustrations on the error screens are drawn in code and don't move.
- The Onest font is bundled with the app (it is under the SIL Open Font Licence, the licence file is in `assets/fonts`). The app never downloads a font, so it looks the same offline.
- Touch targets are at least 48 dp at the normal text size (Android's own minimum) and grow to 56 dp at Large and 64 dp at Extra large, and the main actions sit at the bottom of the screen where a thumb reaches. Someone driving a truck may have one hand free.
- Status is never shown by colour alone. Every status has an icon and a word as well: "On target", "Above target", "No data".
- Text size can be set to Normal, Large or Extra large in Settings, and there is a high contrast switch and a dark theme.

### Working offline

A driver in a bad-signal area still needs to see their numbers, so the local database is the source of truth, not the network.

- Every screen reads from a local SQLite database first and shows what it has straight away. The app then asks the server in the background and updates the screen if something changed. This is the usual "stale while revalidate" approach. A small strip on Home always says how fresh the numbers are, for example "Updated today 19:59", so a driver is never fooled by old data.
- Requests use ETags. The API sends an `ETag` and accepts `If-None-Match`, so when nothing changed the server replies 304 with no body and the app keeps what it has. That saves mobile data, which matters on prepaid bundles.
- When the app has loaded the driver's numbers, it quietly saves the first page of records for every area, so Records works offline even for an area the driver never opened. Any page the driver scrolls to is saved too.
- I chose not to download all the history. One driver can have around 900 deliveries (about 90 pages of ten). Downloading everything would burn through data, hit the API's rate limits and fill a small phone. The first page of each area is the newest, which is what a driver is most likely to want. A custom date range that was never opened online has nothing saved, so offline it shows the "can't load" message instead of a blank screen.
- A bad cache never costs the driver their data. If the database cannot be opened, the app deletes it and starts a new one, and if even that fails it carries on in memory for that session. If a saved response turns out to be unreadable, the app fetches it fresh once, ignoring the stored copy, so a corrupt entry can't keep coming back through a 304.

### Unreliable networks

All of this lives in `lib/core/network`.

- Every request has a 15 second timeout.
- Failed requests are retried up to 3 times with exponential backoff and a bit of random jitter, so many phones don't all retry at the same second. If the server sends a `Retry-After`, the app waits that long (up to 20 seconds) instead of guessing.
- Only the failures that are worth retrying are retried. A 400 or a 403 will not get better by asking again.
- Taps are de-duplicated. Hammering Refresh ten times sends one request, and tapping Sign in twice sends one login.
- Redirects are switched off, and a "successful" reply that turns out to be an HTML page (a hotel Wi-Fi sign-in page, for example) is treated as no connection instead of being parsed as data.
- A late answer that arrives after the driver signed out is thrown away.

### Scalability

I took this to mean two things: what happens when many drivers use the app against the same API, and what happens when the app itself has to grow.

**Many drivers, one API**

- The app asks for as little as it can. ETags turn most refreshes into an empty 304 reply. Records come in pages of ten, and only the first page of each area is saved up front, never the whole history (see Working offline).
- Each thing is fetched once and shared. Home, the area screens and Settings all read the same saved copy of the driver's numbers and profile, so opening another screen doesn't send another request.
- A bad minute on the server doesn't turn into a flood. Retries back off with random jitter, `Retry-After` is obeyed, repeated taps are collapsed into one request, and a 400 or a 403 is never retried.
- Nothing about a driver is hard-coded. Targets and bands come from the API, and an area, unit or direction the app has never seen is handled instead of crashing, so Klan can add or change measures without everyone having to update the app.

**An app that can grow**

- Code lives in feature folders (auth, performance, records, home, settings), each split into data, domain and presentation. A new feature is a new folder, and the network, storage and error code in `lib/core` is shared by all of them.
- Every dependency is behind a small interface (the session store, the cache store, the HTTP client), so tests can swap it, and so could a later change such as an encrypted database.

**What I haven't proved**

I could only test against Klan's single test account, so I have not load-tested anything, and I don't know the API's real rate limits for a few thousand drivers. The only limit I saw was a 429 when I signed in several times within a second. The app is built to behave well when it meets one, but it has not met one at scale.

### Sessions, and staying signed in

Drivers should not have to type a password every day, but the API limits how long a session can last, so the app has to be honest about it.

- The access token lasts 10 minutes. The app refreshes it quietly when needed.
- Refresh tokens rotate, and the API ends the whole session if one is used twice. So refreshing is done one at a time, and a refresh whose answer was lost on the network is never retried blindly.
- The session has a hard cap of four days, and refreshing never extends it. When less than 24 hours are left, Home shows a small "Sign in again soon to keep your data fresh" notice with Later and Sign in now buttons. If the session does end, the driver sees a "Welcome back" sheet with their username already filled in, and their saved numbers stay on screen behind it. They only have to type a password.
- Only a definite 401 ends the session. A timeout, a 503 or a bad signal never signs anyone out.
- The phone's clock is only used to decide when to show the "sign in again soon" notice. It never decides that a session is over. If the clock says the session has run out, the app asks the server, and only the server's answer signs the driver out. So a wrong or changed clock can't throw someone out, and with no signal the driver simply stays in with their saved numbers.
- Signing out clears the phone straight away. The server is told to close the session first, with a refreshed token if the old one has timed out. If there is no signal, the app keeps only the session's tokens in the secure storage, and closes the session the next time the app opens or a driver signs in with a connection. They are deleted as soon as the server confirms, or when the session would have ended anyway.
- The old session is always closed before a new sign-in is made, never after it, so closing an old session can never cut short the one the driver has just started. The previous driver's numbers are also cleared before the new session starts, not after.
- The session the driver is using is held in memory as well as in the secure storage, so a phone whose storage is slow, full or fails to hand back what was just saved cannot end a session that the server accepted. The saved data is removed key by key rather than with one wipe-everything call.
- The screens drop their saved state once the Home screen has gone, not while it is still showing. A screen that rebuilt itself in the middle of signing out would fetch with no session and keep that failure until the next sign-in (see "What running it on a phone found").
- Sign-in problems get their own wording. A wrong password says so, a locked account says the same thing, and a busy server or no signal is not blamed on the password.

### Security

- Tokens are stored with `flutter_secure_storage` (Android Keystore backed). The password is never saved anywhere, and it is cleared from the form as soon as it has been sent. Tokens are never logged.
- No secrets in the repo: no credentials, no keystore, no keys. The signing key lives only in the CI pipeline's secrets.
- HTTPS only. Cleartext traffic is switched off in the Android manifest, and cloud backup is off so the saved numbers don't leave the phone.
- The screen privacy switch: by default the app asks Android to block screenshots and hide its contents in the recent-apps view (`FLAG_SECURE`), because the numbers are personal. It can be turned off in Settings. I chose "on" as the default and let the driver choose, rather than the other way round.
- When a driver signs out, saved numbers and tokens are wiped. The database is set to overwrite deleted data and is compacted straight after, so the old numbers are not left behind in unused space. If a different driver signs in on the same phone, the previous driver's numbers are cleared first, even if the secure storage was lost in between.
- Errors never show raw exceptions, stack traces or server text. Every failure is a typed value that maps to plain wording and a recovery action.

What I decided not to do, and why:

- **No encrypted database.** The data is anonymised by Klan, it sits in app-private storage that other apps can't read, backups are off, and the screen is protected. Encrypting with SQLCipher adds size and a key to manage, and getting the key handling wrong could lock a driver out of their own saved numbers. I didn't have the time in one weekend to test that properly across different phones, so I left it out. I'd add it with more time.
- **No certificate pinning.** If the server's certificate rotates, a pinned app locks every driver out until they update, and many of them won't update quickly. For a test API I judged the lockout risk to be worse than the gain.
- **No inactivity lock or biometric prompt.** It wasn't in the brief, and the session cap and screen privacy already cover the main risks. It would be a good next step.

### Continuous integration and delivery

Two GitHub Actions workflows live in `.github/workflows`.

**`ci.yml`** runs on every push to `main` and on every pull request. It has four jobs that run side by side:

- **Format, analyze and test.** Checks `dart format`, runs `flutter analyze`, then runs the whole test suite with coverage and prints the line coverage in the job summary. Packages are installed with `--enforce-lockfile`, so the build uses exactly the versions in `pubspec.lock`.
- **Release build check.** Builds a release APK, so a change that breaks the real build (not just the tests) turns the run red.
- **Dependencies.** Fails if `pubspec.lock` is out of step with `pubspec.yaml`, and lists packages that have newer versions.
- **Secret scan.** Runs gitleaks over the whole history, because the one thing that must never be in this repository is a credential or a key.

**`release.yml`** runs when I push a tag like `v1.0.0` (and can be started by hand to get a test build without publishing). It:

1. checks that the tag matches the version in `pubspec.yaml`, so a release can't be labelled wrongly. Every release is named "Klan Driver App" plus its version, for example `Klan Driver App v1.0.0` with `klan-driver-app-1.0.0.apk`;
2. runs analyze and the tests again, because a release should never skip them;
3. rebuilds the signing key from repository secrets into a temporary file, builds the APK with `--obfuscate` and separate debug symbols, and deletes the key file straight afterwards;
4. runs `apksigner verify` and fails if the APK is signed with the debug key, so an unsigned or wrongly signed build can't be published by mistake;
5. writes a SHA-256 checksum, and creates the GitHub Release with the APK, the checksum and generated release notes. The debug symbols are kept as a build artifact (not in the public release), so a crash trace can be read later.

To make a new release I raise the version in `pubspec.yaml` (for example `1.0.1+2`, where the number after the plus must go up so Android accepts it as an update) and push a matching tag (`v1.0.1`). The latest release is always at the `releases/latest` address of this repository.

The signing key never touches the repository. It is stored as four repository secrets (`KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`), and `.gitignore` also blocks keystores and `key.properties` as a second guard. Locally, `android/app/build.gradle.kts` reads the same four values from a git-ignored `android/key.properties` or from environment variables. If neither exists, a local build falls back to the debug key, so anyone can still build the project without my key.

### Errors that don't leave the driver stuck

Every failure is a typed `Failure` (no connection, timed out, server busy, rate limited, session ended, unreadable response and so on). A single function turns it into a short human message and says what the driver can do next ("Try again", "Sign in", "Update my data"). So the same problem always reads the same way on every screen.

- If the driver has saved numbers, an error appears as a small strip above them. The numbers stay.
- If there is nothing saved, an error takes the whole screen, with a drawn truck, a plain sentence and a Try again button at the bottom.
- Nothing says "exception", "null", "HTTP" or a status code.

### State management and the rest of the dependencies

I try to keep dependencies few and each one defensible:

| Package | Why it is here |
|---|---|
| `http` | Small, standard and maintained by the Dart team. I wrap it in my own transport for timeouts, retries and redirects, so a bigger client wasn't needed. |
| `flutter_secure_storage` | The Android Keystore route for tokens. Plain shared preferences would leave them readable. |
| `sqflite` and `path` | SQLite is already on every Android phone, needs no code generation and is easy to inspect. A heavier database wasn't needed for key-value style caching plus lists. |
| `flutter_riverpod` | State without boilerplate, and tests can swap any dependency by overriding a provider, which is how the fake API tests work. |
| `flutter_lints` (dev) | Keeps the code consistent. |
| `flutter_launcher_icons` (dev) | Generates the launcher icon from the Klan logo. |

There is no analytics package, no crash reporter and no image-loading package.

### What I show

The brief leaves "what you show, and how" open. I settled on three tabs, because that is the least a driver needs and the quickest to learn:

- **Home**: the overall score with its bands, then one card per area with the measure that most needs attention.
- **Records**: the individual records behind the numbers, one area at a time, newest first.
- **Settings**: account details first, then how the app looks and the privacy switch.

A short first-time guide (four steps) appears once, the first time the app is opened on a phone, and it can be opened again from Settings.

## Things in the API that looked wrong or unclear

The brief said to note these. I checked them against the live test API as well as the documentation. The date of the checks was 11 December 2026.

| What I found | How the app handles it |
|---|---|
| The login and refresh responses are not wrapped in `data`, but `/me` and `/me/performance` are. | Each response is read according to its own shape. |
| The reporting period is fixed and in the past: 20 Dec 2023 to 17 May 2025, with `data_as_of` in December 2026. | Dates always show the year. Home says "Your numbers for 20 Dec 2023 – 17 May 2025" instead of something like "this month". Records opens with the driver's own period as its filter. |
| Most measures have a target but no bands. Only the overall score has bands and no target. | Status comes from the target and the direction. Bands are only used where they exist, and in the order the API sends them (best first). |
| Some count and day targets are fractional, for example 33.8398 days. | Shown as whole numbers, rounded up when higher is better and down when lower is better, so a driver is never told they met a target they didn't. |
| Percentages come as fractions (0.86 means 86%). | Converted for display. |
| Dates are shifted per driver, but times of day are real, on Kampala's clock. | Times always show in Kampala time (UTC+3), whatever time zone the phone is set to. |
| `/me/performance` has a weak ETag, and a 304 reply has an empty body. | The stored body is reused on a 304. |
| `/me/performance` returns 400 if you send `from` or `to`. | The app never sends them there. Only records are filtered by date. |
| A refresh token used twice ends the session. | Refreshing is one at a time, and a lost refresh answer is not retried. |
| `refresh_expires_in` counts down and refreshing doesn't extend it. | The app tracks it and warns the driver 24 hours before the end. |
| Some record fields are null: `litres_dropped` and `reading_valid` on fuel exceptions, `clock_out` and `hours` on attendance. | They are shown as a dash or left out, never as "null". |
| A locked or disabled account answers the login with a 401 that doesn't use the usual "invalid credentials" code. | Any 401 at sign-in is treated as "your username or password isn't right". |
| Fields can be missing or new. An unknown area, unit or direction shouldn't break the app. | Unknown areas are skipped, unknown units show as a plain number, an unknown direction shows no status. A single unreadable measure or record is skipped instead of failing the whole screen. The overall score is the one thing the screen can't do without. |
| `/me/performance/unstable` answers slowly and sometimes fails with 503. | The screens don't depend on it. The tests use it to prove that retries, timeouts and error states behave. |

## What I would do with more time

In rough order of how much I think they'd matter:

1. **Test on more real low-end phones.** It has run on one physical Android phone and an emulator, but not yet on a 2 GB device with the process killed, the screen rotated and the network flipping. It is also the only way to check the screen privacy flag and the real Keystore across makes.
2. **Automate the emulator run in CI.** I tried the app on an emulator by hand. With more time the pipeline would boot an emulator on every push and run integration tests that tap through sign in, sign out and the offline screens, and check the screen privacy flag, which a plain widget test can't see.
3. **Encrypt the local database** and think properly about key handling.
4. **Add an inactivity lock or biometric prompt** and think about shared phones.
5. **Let the offline cache go deeper** if Klan wants it, for example the first few pages per area, or a "save this month for offline" button, with a data-use warning.
6. **Refresh in the background** with WorkManager, so numbers are fresh when the driver opens the app.
7. **Add certificate pinning with backup pins**, once there is a plan for rotating certificates.
8. **Add Luganda and Swahili** (and a plain-language pass on every message), since the people using this may not read English comfortably.
9. **Add trends**, such as how this month compares with the last, once the API offers more than one period.
10. **Keep dependencies fresh automatically** with a scheduled update bot and a licence report, and pin the GitHub Actions to commit hashes instead of version tags.
11. **A TalkBack audit** by someone who relies on a screen reader, since I only checked labels and sizes in tests.

## A walk through the screens

These images are rendered by the widget tests with sample data shaped like the live responses (the real app shows Klan's anonymised driver, not this sample). They are drawn at a phone size of 360 × 760 dp.

### Signing in, and the first-time guide

<table>
  <tr>
    <td align="center"><img src="screenshots/sign-in.png" width="230" alt="Sign in screen"></td>
    <td align="center"><img src="screenshots/first-time-guide.png" width="230" alt="First-time guide"></td>
  </tr>
  <tr>
    <td align="center"><b>Sign in.</b> Two fields and one big button. The note under it says plainly that you need a signal to sign in and to update, and that the last numbers stay on the phone.</td>
    <td align="center"><b>First-time guide.</b> Four short steps that explain the score, the areas, the records and the display settings. It shows once per phone.</td>
  </tr>
</table>

### Home

<table>
  <tr>
    <td align="center"><img src="screenshots/home-top.png" width="230" alt="Home top"></td>
    <td align="center"><img src="screenshots/home-areas.png" width="230" alt="Home areas"></td>
    <td align="center"><img src="screenshots/home-dark.png" width="230" alt="Home in dark theme"></td>
  </tr>
  <tr>
    <td align="center"><b>Overall score.</b> The big card shows the points, a word ("Excellent") and the bands with a marker, so the meaning never depends on colour.</td>
    <td align="center"><b>Areas.</b> One card for each area, with the measure that most needs a look. Tapping opens the area.</td>
    <td align="center"><b>Dark theme.</b> Chosen in Settings, or follows the phone.</td>
  </tr>
</table>

The high contrast setting with Extra large text is below. It is the setting I would expect someone with poor eyesight to use:

<p align="center"><img src="screenshots/home-high-contrast-extra-large.png" width="230" alt="Home with high contrast and extra large text"></p>

### Areas

<table>
  <tr>
    <td align="center"><img src="screenshots/area-deliveries.png" width="230" alt="Deliveries area"></td>
    <td align="center"><img src="screenshots/area-safety.png" width="230" alt="Safety area"></td>
  </tr>
  <tr>
    <td align="center"><b>Deliveries.</b> A summary at the top, then each measure with its value, its target, its direction and a status with an icon and a word. A measure with no data says so, with a short reason.</td>
    <td align="center"><b>Safety.</b> The same layout for every area, so a driver learns it once. "See safety records" goes straight to the records behind it.</td>
  </tr>
</table>

### Records

<table>
  <tr>
    <td align="center"><img src="screenshots/records-deliveries.png" width="230" alt="Delivery records"></td>
    <td align="center"><img src="screenshots/records-fuel.png" width="230" alt="Fuel records"></td>
  </tr>
  <tr>
    <td align="center"><b>Delivery records.</b> Newest first, with a chip for each area (the selected one has a tick, and scrolls into view). The date range defaults to the driver's period and can be changed.</td>
    <td align="center"><b>Fuel records.</b> Each area shows the fields that matter for it. Missing values appear as a dash, not as "null".</td>
  </tr>
</table>

### Settings

<p align="center"><img src="screenshots/settings.png" width="230" alt="Settings"></p>

Account details come first, then colours, text size, high contrast, screen privacy, the guide and sign out. Sign out asks first, because it clears the saved numbers.

### When things go wrong

<table>
  <tr>
    <td align="center"><img src="screenshots/offline-saved.png" width="230" alt="Offline with saved numbers"></td>
    <td align="center"><img src="screenshots/session-ended.png" width="230" alt="Session ended"></td>
    <td align="center"><img src="screenshots/welcome-back.png" width="230" alt="Welcome back sheet"></td>
  </tr>
  <tr>
    <td align="center"><b>Offline.</b> A calm strip says "You're offline" and when the numbers were saved. The numbers stay and nothing is blocked.</td>
    <td align="center"><b>Session ended.</b> The numbers stay. The driver is told to sign in to update, nothing alarming.</td>
    <td align="center"><b>Welcome back.</b> Username already filled in, so only the password is needed. "Not now" keeps the saved numbers on screen.</td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/error-cant-load.png" width="230" alt="Can't load your numbers"></td>
    <td align="center"><img src="screenshots/error-unexpected.png" width="230" alt="Something unexpected"></td>
    <td></td>
  </tr>
  <tr>
    <td align="center"><b>Can't load.</b> Only when there is nothing saved to show. A short sentence, one button at the bottom, and it retries by itself.</td>
    <td align="center"><b>Something unexpected.</b> The catch-all. Still no technical words.</td>
    <td></td>
  </tr>
</table>

## How the code is laid out

```text
lib/
  main.dart                 starts the app, with a safe fallback screen if startup fails
  app/                      app wiring: theme, dependency setup, error boundary
  core/                     things every feature shares
    error/                  typed failures and the human wording for each
    network/                transport, API client, retry policy, response type
    storage/                SQLite cache, in-memory fallback, ETag-aware fetcher
    state/                  loading, saved, refreshing and failed states
    format/                 numbers, units, Kampala time
    widgets/                status chip, freshness strip, error view, truck scene
    json/                   careful JSON reading
    platform/               screen privacy
  features/
    auth/                   sign in, session manager, welcome back, session notice
    performance/            driver and performance data, Home areas
    home/                   the shell with the three tabs
    records/                records screens, paging, offline saving
    settings/               display settings, guide, privacy switch
      (each feature has data/, domain/ and presentation/ inside)
test/
  chaos/                    the "what if everything goes wrong" tests
  core/ features/ app/      tests next to what they test
  support/                  fake API, fake storage, helpers
```

Why it is like this:

- **Feature first.** Everything about records is in one place, so when I change records I'm in one folder. A layer-first layout (all screens together, all repositories together) would have meant jumping around for every change.
- **Data, domain, presentation inside each feature.** Domain holds plain Dart types and the rules (for example how a measure becomes a status), data talks to the API and the database, presentation draws screens. This keeps the rules testable without a phone and without a network.
- **`core` is only for what several features share**, and I try to keep it small.
- **One file that wires everything** (`app/dependencies.dart`), so the tests can replace the network and the storage with fakes in one place.
- **Small files.** Most files do one job.

## Testing, and the chaos folder

There are 227 tests and `flutter analyze` reports no issues. The tests cover roughly 88% of the lines in the files they touch.

| Where | What it checks |
|---|---|
| `test/core` | The retry policy, the transport (timeouts, 304s, redirects, captive portals), error wording, number and time formatting, the unstable endpoint. |
| `test/features/auth` | Signing in, every kind of sign-in failure, the session manager, token refresh and expiry. |
| `test/features/performance` | Reading the live response shape, how a measure becomes a status, the area summaries, the repositories and their cache behaviour. |
| `test/features/records` | Offline saving of the first pages. |
| `test/features/home`, `settings`, `app` | The main flows, the guide, settings, privacy switch and the theme. |
| `test/features/layout_stress_test.dart` | Every screen at large text sizes and small phone sizes, with no overflow. |
| `test/chaos` | See below. |

### The chaos folder

Most tests check that the happy path works. I added `test/chaos` because the real world isn't the happy path, and a driver's phone meets the unhappy ones most often. The idea was to list everything that could go wrong and then prove the app copes.

- `data_chaos_test.dart`: the API changes under the app. Unknown areas, units and directions, a broken measure or record, missing fields, a missing name, odd paging numbers, and values like `25.0` where a whole number was expected. The overall score is the only thing whose absence is allowed to be fatal.
- `session_chaos_test.dart`: the phone and the network misbehave. A broken keystore at launch, a full disk, signing out with a failing disk, a logout request that never answers, a captive portal, redirects, a corrupt cache entry coming back after a 304, five refreshes at once making one request, and a lost refresh answer that must not be retried.
- `sign_in_again_screen_test.dart`: sign in, sign out through Settings, then sign in again on the real screens, once with the server confirming the sign-out and once with no signal. The home screen must show the numbers and never the old "sign in to update" error.
- `session_storage_trouble_test.dart`: a phone whose secure storage forgets what was just saved, refuses to save, or refuses to clear. Signing in and out must still work, because the session the server accepted is kept in memory.
- `sign_out_then_in_test.dart`: signing out and straight back in, against a pretend server that is slow to confirm the sign-out, and one where closing a session ends every session of that driver. The new session must survive in both.
- `screen_chaos_test.dart`: the driver misbehaves, or the screen is odd. Ten refresh taps, double-tapping Sign in, an empty page that must stop the list, duplicate records, landscape, a 320 × 480 phone, a tablet, very long names, nonsense saved settings and a late answer after signing out.

Several of these failed when I first wrote them, and I fixed the app rather than the tests. That is how things like the blank screen on a corrupt database and the unreadable-measure crash got found.

### What running it on a phone found

My tests only check what I thought to check. So I also installed the signed release APK from the pipeline on a physical Android phone and on an emulator, and used it the way a driver would: signing in, signing out, closing the app, losing the signal.

That found a bug none of my tests had caught. After signing out and signing in again, the home screen said "Sign in to update your numbers" and showed no name, even though the password had just been accepted. Typing the password again in the Welcome back sheet made it go away.

I first suspected the API, so I wrote small scripts against it: sign out and straight back in, two sessions at once, closing an old session after a newer one had started, a refresh after ten minutes. All of them behaved. I then ran the app's own session code against the live API, and that was fine too. The cause was in the app. When a driver signs out, the screens' saved state is discarded. That was done while Home was still on screen, so Home rebuilt itself at once, asked for data with no session left, and kept that "session ended" failure until the next sign-in.

The fix was to discard the screens' state only after Home has gone. `sign_in_again_screen_test.dart` now signs in, signs out and signs in again on the real screens, and it failed before the fix. The tests for signing out and for signing in already existed, but none of them did one straight after the other, which is exactly what a driver on a shared phone does.

Around the same time I made a few smaller changes to sessions and sign-out: the phone's clock no longer decides that a session is over, only the server does; a sign-out that can't reach the server is finished later; the session in use is also kept in memory, so a slow secure storage can't end it; and the previous driver's numbers are cleared before the new session starts.

