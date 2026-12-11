# EthioHub

Social networking and event management platform for Ethiopia.

Three parts:

| Folder | What it is | Stack |
| --- | --- | --- |
| `server/` | REST API + realtime chat | Node.js, Express 4, PostgreSQL, Socket.IO |
| `mobile/` | Mobile app (Android, iOS, web) | Flutter 3, Material 3 |
| `admin/` | Admin portal | React 18, Vite, Recharts |

## Features

- **Accounts** — sign up, log in, edit profile, account types (personal, professional, business, organizer, community).
- **Feed** — posts with images, likes, comments, bookmarks, hashtags.
- **Stories** — 24 hour stories shown in a horizontal bar.
- **Events and meetups** — discover, filter by category, create, register, paid and free tickets, approval flow, QR ticket codes, check-in, reviews.
- **Communities** — join, post inside a community, member lists.
- **People** — discover people, follow, connect.
- **Messaging** — direct chats and event group chats, realtime with Socket.IO.
- **Notifications** — likes, comments, follows, event updates.
- **Gamification** — points and badges.
- **Admin portal** — dashboard charts, users, events, reports, communities.

## Requirements

- Node.js 18 or newer
- Docker (for PostgreSQL) or a local PostgreSQL 16
- Flutter 3.19 or newer (for the mobile app)

## 1. Start the database

```bash
docker compose up -d
```

This starts PostgreSQL 16 in a container named `ethiohub-db` on host port **5437**.

## 2. Start the API

```bash
cd server
npm install
cp .env.example .env      # then edit the values if you need to
npm run db:setup          # create the tables
npm run db:seed           # add demo data
npm start
```

The API listens on **http://127.0.0.1:4100**. Check it:

```bash
curl http://127.0.0.1:4100/health
```

### Environment (`server/.env`)

| Key | Meaning |
| --- | --- |
| `ETHIOHUB_PORT` | API port. Default `4100`. |
| `HOST` | Listen address. Default `127.0.0.1`. Use `0.0.0.0` on a server. |
| `DATABASE_URL` | PostgreSQL connection string, e.g. `postgresql://postgres:postgres@127.0.0.1:5437/ethiohub` |
| `JWT_SECRET` | Secret used to sign tokens. Change it in production. |
| `JWT_EXPIRES_IN` | Token lifetime, e.g. `7d` |
| `PUBLIC_BASE_URL` | Public base URL used in upload links |
| `CORS_ORIGIN` | Allowed origin, `*` for development |
| `DEV_OTP` | `true` returns the OTP code in the API response (development only) |

## 3. Start the admin portal

```bash
cd admin
npm install
npm run dev
```

Open **http://127.0.0.1:5174**. Vite proxies `/api` and `/uploads` to port 4100.
Change `server.port` in `admin/vite.config.js` if you need another port.

Build for production:

```bash
npm run build     # output in admin/dist
```

## 4. Run the mobile app

```bash
cd mobile
flutter pub get
flutter run                          # connected device or emulator
flutter run -d chrome                # web
flutter build web --release          # web release, output in build/web
flutter build apk --release          # Android APK
flutter build ios --release          # iOS (needs macOS and Xcode)
```

The release APK is in `mobile/build/app/outputs/flutter-apk/app-release.apk` (56.0 MB, signed with the debug key). The iOS build needs a Mac with Xcode.

On Windows, `mobile/android/gradle.properties` sets `kotlin.incremental=false`. Without it the Gradle build fails with "Could not close incremental caches". If the error comes back, delete `mobile/build` and build again.

The app finds the API like this:

- Android emulator: `http://10.0.2.2:4100`
- Everything else: `http://127.0.0.1:4100`

To use another address (a real phone on your network, a deployed API):

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:4100
```

## Maps and navigation

The app uses OpenStreetMap. No API key is needed.

- Map tiles: `https://tile.openstreetmap.org/{z}/{x}/{y}.png` (package `flutter_map`).
- Road route and ETA: the OSRM demo server, `https://router.project-osrm.org`.
- Live position: `geolocator`. Android permissions are in `AndroidManifest.xml`; the iOS text is in `Info.plist`.

Where the map shows up:

- Event details: map card with the event pin and a "Navigate to this event" button.
- Navigate screen: your live position, the road route, distance and ETA. It updates as you move, and the follow button keeps the camera on you.
- Create event / meetup: "Pick location on map" stores the pin (`lat`, `lng`) with the event.

If the phone, or the browser, gives no position, the Navigate screen still draws the route. It starts from the city centre and shows a warning. The "Use my location" button tries the position again.

Screenshots: `docs/screenshots/nav-route.png`, `docs/screenshots/nav-no-location.png`.

These are free public servers. They are fine for demos and small use, but they have usage limits. For production, host your own tiles and OSRM, or use a paid tile provider.

## Demo logins

| Role | Login | Password |
| --- | --- | --- |
| Admin | `admin@ethiohub.app` | `Admin1234` |
| Organizer | `hanna@ethiohub.app` | `Password123` |
| User | `selam@ethiohub.app` | `Password123` |
| Business | `hello@merkato.coffee` | `Password123` |

You can log in with the email, the username or the phone number.

## Live deployment

| What | URL |
| --- | --- |
| API | http://196.189.155.179:4100 |
| Admin portal | http://196.189.155.179:8087 |
| Android APK | http://196.189.155.179:8087/EthioHub-1.0.0.apk |

On the VPS the code is in `~/ethiohub`. PM2 runs `ethiohub-api` (API, port 4100) and `ethiohub-admin` (admin portal and `/api` proxy, port 8087). The database is the Docker container `ethiohub-db` on port 5437.

Build an APK that uses the live API:

```bash
cd mobile
flutter build apk --release --dart-define=API_BASE_URL=http://196.189.155.179:4100
```

## API overview

Base path `/api`. Send `Authorization: Bearer <token>` for protected routes.

| Group | Routes |
| --- | --- |
| Auth | `POST /auth/register`, `POST /auth/login`, `GET /auth/me`, `PATCH /auth/me`, `POST /auth/password`, `POST /auth/verify/request`, `POST /auth/verify/confirm` |
| Users | `GET /users/search`, `GET /users/discover`, `GET /users/:username`, `POST /users/:id/follow`, `POST /users/:id/block`, `GET /users/:id/followers`, `GET /users/:id/following`, `GET /users/connections/pending`, `POST /users/connections/:userId`, `POST /users/connections/:id/:action` |
| Posts | `GET /posts/feed`, `GET /posts/explore`, `GET /posts/saved`, `POST /posts`, `GET /posts/:id`, `DELETE /posts/:id`, `POST /posts/:id/like`, `POST /posts/:id/bookmark`, `GET /posts/:id/comments`, `POST /posts/:id/comments`, `POST /posts/:id/report` |
| Stories | `GET /stories`, `POST /stories`, `POST /stories/:id/view`, `GET /stories/:id/views` |
| Events | `GET /events`, `GET /events/my`, `GET /events/created`, `GET /events/:id`, `POST /events`, `PATCH /events/:id`, `DELETE /events/:id`, `POST /events/:id/tickets`, `POST /events/:id/register`, `DELETE /events/:id/register`, `GET /events/:id/registrations`, `POST /events/:id/registrations/:registrationId/:action`, `POST /events/:id/checkin`, `POST /events/:id/announce`, `POST /events/:id/discussion` |
| Communities | `GET /communities`, `GET /communities/:slug`, `POST /communities`, `POST /communities/:id/join`, `POST /communities/:id/posts`, `GET /communities/:id/members`, `POST /communities/:id/announce` |
| Messages | `GET /messages/conversations`, `POST /messages/conversations`, `GET /messages/conversations/:id/messages`, `POST /messages/conversations/:id/messages`, `POST /messages/conversations/:id/read`, `POST /messages/conversations/:id/members` |
| Notifications | `GET /notifications`, `POST /notifications/read-all`, `POST /notifications/:id/read`, `GET /notifications/preferences` |
| Reviews | `GET /reviews/event/:eventId`, `POST /reviews` |
| Uploads | `POST /uploads` (one file), `POST /uploads/multiple` (up to 8 files) |
| Admin | `GET /admin/stats`, `GET /admin/users`, `PATCH /admin/users/:id`, `POST /admin/users/:id/verify`, `GET /admin/events`, `PATCH /admin/events/:id`, `GET /admin/reports`, `PATCH /admin/reports/:id`, `GET /admin/communities`, `GET /admin/audit` |

## Database

The schema is in `server/src/schema.sql` and is applied by `npm run db:setup`.
`npm run db:seed` **drops and recreates** all tables, so run it only on a demo database.

Tables: users, follows, connection_requests, posts, comments, post_likes, bookmarks,
stories, events, ticket_types, event_registrations, reviews, communities,
community_members, conversations, conversation_members, messages, notifications,
badges, user_badges, reports, audit_logs, otp_codes.

## Notes

- Media is given as URLs (Unsplash in the demo data). The app has no native image picker in this version; `POST /api/uploads` accepts a multipart file if you need real uploads.
- The API binds to `127.0.0.1`. To reach it from a phone, change the listen address in `server/src/index.js` and allow the port in your firewall.
- Change `JWT_SECRET` and turn off `DEV_OTP` before you deploy.
