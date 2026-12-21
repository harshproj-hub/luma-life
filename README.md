# Luma Life — responsive personal life platform

Luma Life is a multi-user personal life-management web application for desktop and mobile browsers. It combines planning, habits, journaling, wellness, cycle care, sleep tracking, goals, a personal library, vision-board entries, reminders, and progress insights.

## Implemented in this project

- React + Vite responsive client and Express API.
- Multi-user registration/login with bcrypt password hashing and signed JWT sessions.
- User-scoped records, calendar events, sleep logs, cycle profile/check-ins, vision-board entries, and reminders.
- Optional companion pairing with expiring one-time invite codes.
- Pair-sharing is consent-first: period dates, symptoms, and mood each have separate opt-in switches; all sharing defaults to off.
- Cycle and sleep data are queried only for the authenticated owner unless the owner has explicitly enabled the corresponding paired sharing preference.
- PostgreSQL schema and repeatable `CREATE TABLE IF NOT EXISTS` migration script.
- Render Blueprint for the API, static client, and PostgreSQL database.

## Local setup

Requirements: Node.js 20+ and PostgreSQL 14+.

1. Create a PostgreSQL database named `luma_life`.
2. Copy `server/.env.example` to `server/.env` and set `DATABASE_URL` and a long random `JWT_SECRET`.
3. From the repository root, run `npm install`.
4. Run `npm run migrate -w server` to create/update the schema.
5. Run `npm run dev` and open `http://localhost:5173`.

The API health endpoint is `http://localhost:4000/api/health`.

## GitHub preparation and Render deployment

The repository root contains `render.yaml`. Push the project to GitHub, then create a Render Blueprint from that repository. The Blueprint provisions an API service, static frontend, and PostgreSQL database.

During the initial Blueprint setup, provide:

- `CLIENT_ORIGIN`: the deployed static-site origin, e.g. `https://your-client.onrender.com`.
- `VITE_API_URL`: the deployed API base URL including `/api`, e.g. `https://your-api.onrender.com/api`.

Render generates `JWT_SECRET` and supplies `DATABASE_URL` from the managed database. The API runs the repeatable schema migration before starting. The free Render Postgres tier is intended for evaluation only; check current retention/expiry limits before storing important personal data.

## Important limitations before a public launch

This is an active development build, not a completed health-data product. Before inviting real users, implement and security-test: email verification, password reset, session revocation/rotation, rate limiting, CSRF-safe session strategy, account export/deletion, audit logging, backups/retention, and an independent security review. The current browser client stores its JWT in localStorage; this should be replaced with a hardened httpOnly-cookie session architecture before production use.

Paired mode currently supports opt-in read access to selected cycle fields. It does not expose journal notes or other private records. Invite codes are single-use and expire after 24 hours. A companion can be paired with only one active account at a time.

Vision-board entries currently accept image URLs; a secure object-storage upload pipeline is not included. Reminders are stored in the database, but email/push delivery workers and quiet-hour scheduling are not yet implemented. Google Calendar sync uses Google OAuth and imports primary-calendar events into the private Luma calendar. Set `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET` in Render and register `https://luma-life-api-j6e6.onrender.com/api/google/oauth/callback` as an authorized redirect URI in Google Cloud Console. OAuth tokens are AES-256-GCM encrypted at rest using a generated `GOOGLE_TOKEN_ENCRYPTION_KEY`. The app currently imports events from Google into Luma; it does not yet write Luma events back to Google. Wearable integrations and medical-grade cycle predictions are not included. Cycle/fertility windows are rough estimates, not contraception or medical advice.
