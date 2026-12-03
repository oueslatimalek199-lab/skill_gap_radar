# Final corrections

## API (server/)
- New `DELETE /api/offers/:id`.
- Input validation: texts trimmed and limited, offer links must be http(s) (no `javascript:` links), skill lists cleaned.
- Rate limiting on login and register, JSON errors return 400, unknown routes return 404.
- `PORT`, `MONGO_URI`, `JWT_SECRET` read from the environment. `npm start` and `npm test` added, with unit tests.

## App (lib/)
- Network calls time out after 8 seconds, so the app never hangs on a slow or offline API.
- Expired or invalid sessions (HTTP 401) now log the user out and return to the welcome screen instead of showing empty data.
- Loading data cannot leave score tracking paused (try/finally).
- Offers can be deleted (menu on each offer, with confirmation).
- Statistics: new "Applications" overview.
- "Forgot password" now explains it is not available, instead of doing nothing.
- Lint fixes (import order, unnecessary underscores), dialogs use their own context.

## Android
- `INTERNET` permission added (release builds could not reach the API without it).
- `usesCleartextTraffic` enabled so http://10.0.2.2 and LAN addresses work.
- The two `<queries>` blocks merged into one, app label fixed.

## Tests
- `test/scoring_test.dart`: 19 tests (skill detection, score with levels, averages, missing skills, offer actions).
