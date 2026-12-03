# Skill Gap Radar

A mobile app that compares your skills with job offers, shows what you are missing, and helps you close the gap and track your applications.

Paste a job offer, get a **match score** and a **radar chart**, follow a **learning path**, and track each application from "saved" to "offer".

Built with **Flutter**, **Node.js / Express** and **MongoDB**.

## Features

- **Accounts**: sign up and log in (bcrypt-hashed passwords, JWT sessions that expire after 7 days). Each user only sees their own data. A **guest mode** works without an account (data stays in memory).
- **My skills**: add skills and set a level for each one (beginner, intermediate, advanced).
- **Analyze an offer**: paste an offer text (and optionally its link), the app detects the required skills and computes your match score.
- **Dashboard**: average match, radar chart (you vs market demand), top missing skills, and every saved offer with its score.
- **Apply and track**: the **Apply** button opens the offer link, then you confirm "I applied". Each offer has a status (Saved, Applied, Interview, Offer, Rejected) with the application date. Offers can be deleted.
- **Statistics**: most demanded skills, score history curve, and an applications overview.
- **Learning path**: for each missing skill, links to official docs and video tutorials, and an "I learned it" button that updates your profile and score.
- **Light and dark themes.**

## How the score works

For each skill an offer requires, a skill you have counts for:

- **100%** if your level is intermediate or advanced,
- **50%** if your level is beginner,
- **0%** if you do not have it.

The match score of an offer is the average of these values. The dashboard average is the mean over all saved offers.

## Tech stack

| Layer | Technology |
|---|---|
| App | Flutter (Dart), `fl_chart`, `http`, `shared_preferences`, `url_launcher` |
| API | Node.js, Express, Mongoose, `bcryptjs`, `jsonwebtoken` |
| Database | MongoDB (browse it with MongoDB Compass) |

```
Flutter app  ->  Node/Express API  ->  MongoDB  <-  MongoDB Compass
```

## Getting started

### Prerequisites

- [Flutter](https://docs.flutter.dev/get-started/install) (stable channel)
- [Node.js](https://nodejs.org) 18 or later
- [MongoDB Community Server](https://www.mongodb.com/try/download/community) running locally (and optionally MongoDB Compass)

### 1. Start the API

```bash
cd server
npm install
npm start
```

You should see `MongoDB connected` and `API on http://localhost:3000`.

Optional environment variables: `PORT`, `MONGO_URI` (default `mongodb://127.0.0.1:27017/skill_gap_radar`) and `JWT_SECRET` (always set it outside local development).

### 2. Start the app

In a second terminal, from the project root:

```bash
flutter pub get
flutter run -d chrome --web-port 5000
```

Use a fixed web port so the browser keeps your session between launches.

### Run on an Android emulator

Start the emulator (Android Studio, Device Manager), keep the API running, then `flutter run`. The app reaches the API through `10.0.2.2` (handled in `lib/data/api_config.dart`).

### Run on a real phone

The phone and the PC must be on the same Wi-Fi. Find the IPv4 address of the PC (`ipconfig` on Windows), allow Node.js in the Windows firewall (private networks), then:

```bash
flutter run --dart-define=API_URL=http://<PC-IP>:3000/api
```

To install an APK:

```bash
flutter build apk --release --dart-define=API_URL=http://<PC-IP>:3000/api
```

The file is `build/app/outputs/flutter-apk/app-release.apk`. The app allows plain HTTP (`usesCleartextTraffic`) so it can talk to a local API. For a real deployment, serve the API over HTTPS and remove that setting from `android/app/src/main/AndroidManifest.xml`.

## Tests

```bash
flutter test          # score, skill detection, offers logic
cd server && npm test # API helpers (validation, rate limiter)
```

## Project structure

```
lib/
  data/        stores (skills, offers, stats), API client, auth, session
  pages/
    welcome/   welcome screen
    auth/      login and sign up
    home/      navigation shell, home tab, dashboard (apply, status, delete)
    skills/    my skills (with levels)
    analyze/   paste and analyze an offer
    stats/     statistics (demand, progress curve, applications)
    learn/     learning path
  theme/       colors, spacing, light and dark themes
  widgets/     shared widgets
server/
  index.js     Express API
  helpers.js   validation helpers and rate limiter
  test/        API helper tests
test/          Flutter unit tests
```

## API

All routes are under `/api`. Routes other than `/auth/*` need `Authorization: Bearer <token>`.

| Method | Route | Purpose |
|---|---|---|
| POST | `/auth/register` | Create an account |
| POST | `/auth/login` | Log in |
| GET, POST | `/skills` | List and add skills |
| PUT, DELETE | `/skills/:name` | Change the level of, or remove, a skill |
| GET, POST | `/offers` | List and save offers |
| PUT, DELETE | `/offers/:id` | Change the status of, or delete, an offer |
| GET, POST | `/snapshots` | Score history |

Login and register are rate limited (20 attempts per 15 minutes per IP).

## Roadmap

- Password reset by email
- Skill level expected by each offer (instead of a single assumed level)
- Import an offer from its link
- Deployment (HTTPS, hosted MongoDB), iOS build

## Credits

This project started from [toumi-amall/skill_gap_radar](https://github.com/toumi-amall/skill_gap_radar). This fork adds skill levels, the dashboard, offer analysis, application tracking, statistics, the learning path, the Node/MongoDB API and user accounts.

Academic project, ISGS Sousse. Author: Loulou.
