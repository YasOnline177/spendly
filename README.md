# Spendly

![CI](https://github.com/YasOnline177/spendly/actions/workflows/ci.yml/badge.svg)
![Flutter](https://img.shields.io/badge/Flutter-Android-02569B?logo=flutter&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-green)

**An offline-first expense tracker for Android that keeps working without internet and syncs across devices when you're back online.**

Track income and expenses, set monthly budgets per category, and see where your money goes. Your data lives on the phone first (SQLite), then syncs to your private cloud space (Firestore), so it also survives reinstalling the app or switching phones.

**[⬇ Download the APK](https://github.com/YasOnline177/spendly/releases/latest)** (Android; you may need to allow installs from unknown sources)

## Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/login.png" width="200" alt="Sign in"><br><sub>Sign in</sub></td>
    <td align="center"><img src="docs/screenshots/home.png" width="200" alt="Home with search"><br><sub>Balance, search and transactions</sub></td>
    <td align="center"><img src="docs/screenshots/filter.png" width="200" alt="Filters and sorting"><br><sub>Filters and sorting</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/add-transaction.png" width="200" alt="Add a repeating transaction"><br><sub>Repeating transactions</sub></td>
    <td align="center"><img src="docs/screenshots/recurring.png" width="200" alt="Recurring transactions"><br><sub>Recurring rules</sub></td>
    <td align="center"><img src="docs/screenshots/budgets.png" width="200" alt="Monthly budgets"><br><sub>Monthly budgets</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/alert.png" width="200" alt="Budget alert notification"><br><sub>Budget alerts</sub></td>
    <td align="center"><img src="docs/screenshots/lock.png" width="200" alt="App lock screen"><br><sub>App lock</sub></td>
    <td align="center"><img src="docs/screenshots/reports.png" width="200" alt="Reports"><br><sub>Reports</sub></td>
  </tr>
</table>

## Features

- **Accounts:** email and password sign-up with **email verification**, sign-in, password reset
- **Transactions:** add, edit and delete with **undo**; categories for income and expenses
- **Search, filter and sort:** by text, type, categories and date range
- **Recurring transactions:** repeat weekly or monthly (rent, salary, subscriptions); missed repeats are created automatically and sync across devices without duplicates
- **Budgets:** monthly limit per category with progress bars that turn orange near the limit and red when exceeded
- **Budget alerts:** a notification when a category reaches 80% and 100% of its monthly budget, once per category per month, with an on/off switch
- **Reports:** spending-by-category donut chart with a month picker, and a 6-month income vs. expense bar chart
- **Offline-first:** everything works without a connection; changes sync automatically when online
- **Cloud sync:** two-way sync with conflict resolution, plus a manual sync button and status line
- **Per-user data:** each account gets its own local database, so users on a shared phone never see each other's data
- **App lock:** fingerprint, face or phone PIN to open the app, and again after 30 seconds away, with a lock screen that covers every screen
- **CSV export:** share all transactions, or just the current search results, as a spreadsheet-ready CSV file
- **Polished UI:** Material 3, light and dark themes, empty/loading/error states, input validation

## Tech stack

| Area             | Choice                                                  |
| ---------------- | ------------------------------------------------------- |
| Framework        | Flutter (Dart), Android                                 |
| State management | Riverpod (`Notifier`, `AsyncNotifier`)                  |
| Local database   | Drift (SQLite) with versioned migrations                |
| Auth             | Firebase Authentication (email/password + verification) |
| Cloud            | Cloud Firestore with per-user security rules            |
| Charts           | fl_chart                                                |
| Testing          | flutter_test, in-memory Drift databases, fake cloud     |
| CI               | GitHub Actions (analyze, test, build APK)               |
| Monitoring       | Firebase Crashlytics (release builds only)              |

## Architecture

The app is layered so the UI never touches a database or the network directly. Repositories and the cloud are hidden behind interfaces, which is what makes the data layer testable with fakes.

```mermaid
flowchart TD
    UI[Screens and widgets] --> P[Riverpod providers]
    P --> R[Repository interfaces]
    R --> D[(Drift / SQLite<br/>one database per user)]
    P --> SC[SyncController]
    SC --> SS[SyncService]
    SS --> D
    SS --> RS[RemoteStore interface]
    RS --> F[(Cloud Firestore)]
    AG[AuthGate] --> AU[Firebase Auth]
    AG --> UI
```

```
lib/
  core/        theme, constants, formatters
  data/
    database/      Drift tables, schema versions and migrations
    models/        plain Dart models
    repositories/  interfaces + Drift / Firebase implementations
    sync/          SyncService, RemoteStore interface, Firestore store
  features/
    auth/  budgets/  reports/  sync/  transactions/  shell/
      application/   providers and business logic
      presentation/  screens and widgets
```

## How sync works

Local writes never wait for the network. Every row carries sync metadata: a UUID (`syncId`), an `updatedAt` timestamp, a `deleted` flag and a `dirty` flag.

1. **Pull:** download the user's cloud data and merge it. For the same item, the version with the newer `updatedAt` wins (last-write-wins).
2. **Push:** upload every row still marked `dirty`, then mark it clean (only if it wasn't edited again during the upload).
3. **Deletes** are soft deletes (`deleted = true`) so they can propagate to other devices.
4. Pull runs _before_ push, so an offline device fails fast instead of queueing writes that hang.

Sync runs when the app opens, about 2 seconds after any change (debounced), and on demand.

The conflict, deletion and two-device scenarios are covered by tests that run two simulated phones against a shared fake cloud.

**Known limitations** (deliberate trade-offs for this version):

- Each sync downloads the full collection. That's fine for personal-finance volumes; a larger app would use a server-timestamp cursor to download only changes.
- Conflict resolution trusts device clocks.
- Soft-deleted rows are never purged.

## Security

- Firestore rules (see [`firestore.rules`](firestore.rules)) only allow a user to read and write `users/{their uid}/**`, and only if the account's email is **verified**.
- The app also gates the UI behind verification, but the server-side rule is what actually enforces it.
- Firebase client config files in this repo are identifiers, not secrets. Access is controlled by the rules above.

## Privacy

Crash reports are sent only from release builds. They contain technical details (the error, stack trace, device model and app version) and the anonymous account id. The app does not attach email addresses or transaction data to them.

## Testing

```bash
flutter analyze
flutter test
```

140+ tests, including:

- repository tests against real in-memory SQLite databases
- a **schema migration test** that builds an old database and verifies it upgrades to the latest schema without losing data
- **sync tests** with two simulated devices: uploads, downloads, edits, conflicts, deletions, budgets and recurring rules
- **recurring transaction tests**: month ends, leap years, catching up after time away, and two devices generating the same repeat without duplicates
- logic tests for search and filters, budget alerts (thresholds, once per month), app lock timing and CSV escaping
- widget tests for the add-transaction, login, auth-gate, lock-screen and export flows

CI runs analyze and tests on every push and builds a release APK.

## Run it yourself

**Prerequisites:** Flutter SDK, Android Studio (emulator or a device), a Google account for Firebase.

```bash
git clone https://github.com/YasOnline177/spendly.git
cd spendly
flutter pub get
```

The committed Firebase config points to the author's project, so to run your own copy:

1. Create a Firebase project and enable **Authentication → Email/Password**.
2. Create a **Firestore database** (production mode) and publish the rules from `firestore.rules`.
3. Run `flutterfire configure` and choose your project (Android only). This regenerates `lib/firebase_options.dart` and `android/app/google-services.json`.
4. Run the app:

```bash
flutter run
```

If you change a Drift table, regenerate the database code with `dart run build_runner build --delete-conflicting-outputs`.

## Roadmap

- [x] Recurring transactions
- [x] CSV export
- [x] Budget alerts
- [x] App lock
- [ ] Sinhala and Tamil localization
- [ ] Spending insights (month-over-month comparison, end-of-month forecast)
- [ ] Google sign-in
- [ ] Receipt scanning
- [ ] Server-timestamp sync cursor and cleanup of old deletions
- [ ] Play Store release with a proper signing key

## Author

**Yasara Samaraweera** · [Portfolio](https://yasara-samaraweera.vercel.app) · [LinkedIn](https://www.linkedin.com/in/yasara-samaraweera-3a4341333) · [GitHub](https://github.com/YasOnline177)

Built as a portfolio project while studying Computer Science.
