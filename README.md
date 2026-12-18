# GetFly Personal To-Do App

A full-stack personal task management application built for the **GetFly Technologies** internship assignment. It pairs a secure **Node.js / Express / MongoDB** REST API with a **Flutter (Material 3)** mobile client using **Riverpod**, **Dio**, and **Flutter Secure Storage**.

---

## 1. Project Overview

The GetFly Personal To-Do App enables individual users to register private accounts, sign in securely using JWT authentication, manage personal tasks with priorities and due dates, monitor overdue and upcoming work from a live dashboard, and maintain their profile and password.

**Privacy-first design:** Every task is strictly owned by its creator (`userId` derived exclusively from the verified JWT). All reads, searches, summaries, updates, completions, reopenings, and deletions enforce `{ _id, userId }` ownership on the backend. There is no admin login, task sharing, or task assignment to other users.

---

## 2. Features

### Authentication & Account Security
- User registration with normalized email addresses and duplicate-email rejection (`409 Conflict`)
- User login with bcrypt password verification and generic login errors (`401 Unauthorized`)
- Persistent JWT storage in **Flutter Secure Storage** (iOS Keychain / Android Keystore)
- Automatic 401 session-expiration handling via Dio interceptor
- Profile viewing & updating (`name`, `email`)
- Change password flow that increments `tokenVersion` in MongoDB, immediately invalidating all previously issued JWTs
- Logout clears local secure storage and revokes the active `tokenVersion` on the server

### Task Management & Dashboard
- Full CRUD: Create, view, edit, delete (with confirmation), mark completed, and reopen tasks
- Task fields: `title`, `description`, `priority` (`Low`, `Medium`, `High`), `dueDate` (date & time), `isCompleted`, `completedAt`
- **Dashboard overview** displaying live counts and previews for:
  - **Pending tasks**
  - **Completed tasks**
  - **Overdue tasks**
  - **Upcoming tasks**
- Search across task titles and descriptions
- Filter by completion/status (`all`, `pending`, `overdue`, `upcoming`, `completed`) and priority (`Low`, `Medium`, `High`)
- Sort by `dueDate`, `priority` (High > Medium > Low), `createdAt`, `updatedAt`, or `title` in ascending or descending order
- Server-side pagination

---

## 3. Technology Stack

### Mobile Application (`mobile/`)
- **Flutter & Dart** (Material 3 UI)
- **flutter_riverpod** for reactive state management
- **dio** for REST API communication and JWT interceptors
- **flutter_secure_storage** for encrypted JWT persistence
- **intl** for localized date and time formatting

### Backend (`backend/`)
- **Node.js & Express.js** (JavaScript, modular layered architecture)
- **MongoDB Atlas & Mongoose ODM** with compound indexes
- **jsonwebtoken** for JWT signing and verification
- **bcrypt** for password hashing
- **express-validator** for input validation and sanitization
- **helmet**, **cors**, and **express-rate-limit** for HTTP security

### Testing
- **Jest**, **Supertest**, and **mongodb-memory-server** for automated backend integration & security tests
- **flutter_test** for mobile unit and widget tests

---

## 4. Architecture Overview

```
┌───────────────────────────┐         HTTPS / JSON + Bearer JWT         ┌─────────────────────────────┐
│   Flutter Mobile Client   │  ──────────────────────────────────────►  │   Express.js REST API       │
│  - Riverpod Providers     │                                           │  - Helmet / CORS / RateLimit│
│  - Dio + Auth Interceptor │  ◄──────────────────────────────────────  │  - Express Validators       │
│  - Flutter Secure Storage │         Standardized JSON Envelope        │  - JWT Auth Middleware      │
└───────────────────────────┘                                           │  - Services & Controllers   │
                                                                        └──────────────┬──────────────┘
                                                                                       │ Mongoose ODM
                                                                                       ▼
                                                                        ┌─────────────────────────────┐
                                                                        │       MongoDB Atlas         │
                                                                        │  - Users (tokenVersion)     │
                                                                        │  - Tasks (indexed userId)   │
                                                                        └─────────────────────────────┘
```

---

## 5. Folder Structure

```text
GetFly-task/
├── .gitignore
├── README.md
├── backend/
│   ├── .env.example
│   ├── package.json
│   ├── src/
│   │   ├── config/
│   │   │   ├── db.js
│   │   │   └── env.js
│   │   ├── controllers/
│   │   │   ├── authController.js
│   │   │   ├── profileController.js
│   │   │   └── taskController.js
│   │   ├── middleware/
│   │   │   ├── auth.js
│   │   │   ├── errorHandler.js
│   │   │   ├── rateLimiter.js
│   │   │   └── validate.js
│   │   ├── models/
│   │   │   ├── Task.js
│   │   │   └── User.js
│   │   ├── routes/
│   │   │   ├── authRoutes.js
│   │   │   ├── profileRoutes.js
│   │   │   └── taskRoutes.js
│   │   ├── services/
│   │   │   ├── authService.js
│   │   │   ├── profileService.js
│   │   │   └── taskService.js
│   │   ├── utils/
│   │   │   ├── ApiError.js
│   │   │   ├── apiResponse.js
│   │   │   ├── asyncHandler.js
│   │   │   └── jwt.js
│   │   ├── validators/
│   │   │   ├── authValidators.js
│   │   │   ├── profileValidators.js
│   │   │   └── taskValidators.js
│   │   ├── app.js
│   │   └── server.js
│   └── tests/
│       ├── auth.test.js
│       ├── profile.test.js
│       ├── setup.js
│       ├── tasks.edgeCases.test.js
│       └── tasks.security.test.js
└── mobile/
    ├── pubspec.yaml
    ├── lib/
    │   ├── core/
    │   │   ├── constants/api_constants.dart
    │   │   ├── network/
    │   │   │   ├── api_exception.dart
    │   │   │   ├── dio_client.dart
    │   │   │   └── network_providers.dart
    │   │   ├── storage/secure_storage_service.dart
    │   │   ├── theme/app_theme.dart
    │   │   └── utils/
    │   │       ├── date_formatter.dart
    │   │       └── validators.dart
    │   ├── features/
    │   │   ├── auth/
    │   │   │   ├── data/auth_repository.dart
    │   │   │   ├── models/user_model.dart
    │   │   │   ├── providers/auth_provider.dart
    │   │   │   ├── screens/
    │   │   │   │   ├── login_screen.dart
    │   │   │   │   └── register_screen.dart
    │   │   │   └── widgets/auth_header.dart
    │   │   ├── profile/
    │   │   │   ├── data/profile_repository.dart
    │   │   │   ├── providers/profile_provider.dart
    │   │   │   └── screens/
    │   │   │       ├── change_password_screen.dart
    │   │   │       └── profile_screen.dart
    │   │   └── tasks/
    │   │       ├── data/task_repository.dart
    │   │       ├── models/task_model.dart
    │   │       ├── providers/task_provider.dart
    │   │       ├── screens/
    │   │       │   ├── create_task_screen.dart
    │   │       │   ├── dashboard_screen.dart
    │   │       │   ├── edit_task_screen.dart
    │   │       │   ├── home_shell_screen.dart
    │   │       │   ├── task_detail_screen.dart
    │   │       │   └── task_list_screen.dart
    │   │       └── widgets/
    │   │           ├── summary_card.dart
    │   │           ├── task_card.dart
    │   │           └── task_form.dart
    │   ├── shared/widgets/
    │   │   ├── confirm_delete_dialog.dart
    │   │   ├── empty_state_view.dart
    │   │   ├── error_view.dart
    │   │   ├── loading_view.dart
    │   │   └── priority_badge.dart
    │   └── main.dart
    └── test/
        └── widget_test.dart
```

---

## 6. MongoDB Atlas Setup

1. Sign in to [MongoDB Atlas](https://www.mongodb.com/cloud/atlas) and create a free **M0** cluster.
2. Under **Database Access**, create a database user with **Read and write to any database** permissions and save the username and password.
3. Under **Network Access**, add your current IP address (or `0.0.0.0/0` for development testing).
4. Click **Connect -> Drivers**, copy the `mongodb+srv://...` connection string, and replace `<username>`, `<password>`, and the database name (`getfly_todo`) in `backend/.env`.

---

## 7. Required Environment Variables

Copy `backend/.env.example` to `backend/.env` and fill in your real values (never commit `.env`):

| Variable | Description | Example / Default |
|---|---|---|
| `NODE_ENV` | Runtime environment (`development`, `production`, `test`) | `development` |
| `PORT` | HTTP port for Express server | `5000` |
| `MONGODB_URI` | MongoDB Atlas connection URI | `mongodb+srv://user:pass@cluster.mongodb.net/getfly_todo` |
| `JWT_SECRET` | Secret key for signing JWTs (min 16 chars; use 64+ random chars in prod) | *(random secret)* |
| `JWT_EXPIRES_IN` | JWT lifetime | `7d` |
| `BCRYPT_SALT_ROUNDS` | Bcrypt work factor | `12` |
| `CORS_ORIGIN` | Allowed origins (comma-separated or `*` in dev) | `*` |
| `AUTH_RATE_LIMIT_WINDOW_MS` | Rate-limit window for auth routes (ms) | `900000` |
| `AUTH_RATE_LIMIT_MAX` | Max auth attempts per window per IP | `20` |

---

## 8. Backend Installation & Startup

```bash
cd backend
npm install
cp .env.example .env   # On Windows PowerShell: Copy-Item .env.example .env
# Edit backend/.env with your MONGODB_URI and JWT_SECRET
npm start
```

For development with auto-reload:
```bash
npm run dev
```

Verify health endpoint:
```bash
curl http://localhost:5000/api/health
```

---

## 9. Flutter Installation & Startup

```bash
cd mobile
flutter pub get
```

### API Base URL Configuration (`--dart-define`)

Do **not** hardcode secrets or production URLs in Dart source. Configure `API_BASE_URL` at build/run time using `--dart-define`:

- **Android Emulator** (default if omitted): `10.0.2.2` routes to the host machine's `localhost`:
  ```bash
  flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000/api
  ```
- **iOS Simulator / macOS / Windows Desktop**:
  ```bash
  flutter run --dart-define=API_BASE_URL=http://localhost:5000/api
  ```
- **Physical Device (Android / iOS)**: Ensure your phone and development machine are on the same Wi-Fi network, allow port `5000` through your firewall, and pass your machine's LAN IP:
  ```bash
  flutter run --dart-define=API_BASE_URL=http://192.168.1.42:5000/api
  ```

---

## 10. API Endpoint Documentation

All responses follow a consistent JSON structure:
- Success: `{ "success": true, "message": "...", "data": { ... } }`
- Error: `{ "success": false, "message": "...", "errors": [ ... ] }`

Protected endpoints require header: `Authorization: Bearer <jwt>`

### Health
- `GET /api/health` — Public health check (`200 OK`)

### Authentication (`/api/auth`)
| Method | Endpoint | Auth | Description |
|---|---|---|---|
| `POST` | `/api/auth/register` | Public | Register a new user (`name`, `email`, `password` min 8 chars). Returns `201` with `{ token, user }`. Rejects duplicate email (`409`). |
| `POST` | `/api/auth/login` | Public | Authenticate (`email`, `password`). Returns `200` with `{ token, user }`, or generic `401 Invalid email or password`. |
| `GET` | `/api/auth/me` | Bearer | Returns the authenticated user (`200`). |
| `POST` | `/api/auth/logout` | Bearer | Increments user's `tokenVersion` (`200`) and invalidates active tokens. |

### Tasks (`/api/tasks`)
| Method | Endpoint | Auth | Description |
|---|---|---|---|
| `GET` | `/api/tasks/summary` | Bearer | Returns dashboard counts (`total`, `pending`, `completed`, `overdue`, `upcoming`) and top 5 `overdueTasks` / `upcomingTasks` (`200`). |
| `POST` | `/api/tasks` | Bearer | Creates a task (`title`, optional `description`, `priority` in `Low\|Medium\|High`, `dueDate` ISO 8601). Owner is always `req.userId`. Returns `201`. |
| `GET` | `/api/tasks` | Bearer | Lists authenticated user's tasks with `search`, `status`, `isCompleted`, `priority`, `sortBy`, `sortOrder`, `page`, `limit`. Returns `200`. |
| `GET` | `/api/tasks/:id` | Bearer | Retrieves a single owned task (`200`). Returns `400` on invalid ID, `404` if missing or owned by another user. |
| `PUT` | `/api/tasks/:id` | Bearer | Updates an owned task (`title`, `description`, `priority`, `dueDate`, `isCompleted`). Returns `200` or `404`. |
| `PATCH` | `/api/tasks/:id/complete` | Bearer | Marks owned task complete (`isCompleted: true`, sets `completedAt`). Returns `200`. |
| `PATCH` | `/api/tasks/:id/reopen` | Bearer | Reopens owned task (`isCompleted: false`, `completedAt: null`). Returns `200`. |
| `DELETE` | `/api/tasks/:id` | Bearer | Deletes owned task (`200`). |

### Profile (`/api/profile`)
| Method | Endpoint | Auth | Description |
|---|---|---|---|
| `GET` | `/api/profile` | Bearer | Returns authenticated user's profile (`200`). |
| `PUT` | `/api/profile` | Bearer | Updates `name` and/or `email` (`200`). Rejects duplicate email (`409`). |
| `PATCH` | `/api/profile/password` | Bearer | Verifies `currentPassword` (`400` if wrong), hashes `newPassword`, increments `tokenVersion`, and invalidates all existing JWTs (`200`). |

---

## 11. Authentication & Task Ownership Explanation

1. **JWT Binding:** Upon login or registration, the backend signs a JWT with `{ sub: userId, tokenVersion }`.
2. **Middleware Verification:** `requireAuth` verifies the JWT signature and expiration, fetches the user, and confirms `user.tokenVersion === payload.tokenVersion`.
3. **Session Invalidation & Stateless Logout:**
   - JWTs are stateless by nature; logging out in the Flutter app immediately deletes the token from `FlutterSecureStorage`.
   - Additionally, `POST /api/auth/logout` and `PATCH /api/profile/password` increment `user.tokenVersion` in MongoDB, so any previously issued JWT fails `requireAuth` with `401` even before its `exp` timestamp.
4. **Strict Task Ownership:**
   - Client-supplied `userId` fields in request bodies or query parameters are ignored via `express-validator` `matchedData` whitelisting.
   - Every task read, summary, update, completion, reopening, and deletion filters directly by `{ _id: taskId, userId: req.userId }`. If another user attempts to access a task ID, MongoDB returns no match and the API responds `404 Task not found` without leaking existence.

---

## 12. Search, Filter, Overdue & Upcoming Definitions

- **Overdue:** An **incomplete** task (`isCompleted: false`) whose `dueDate` is strictly in the past (`dueDate < now`). Completed tasks never appear as overdue. Reopening a completed task whose `dueDate` is in the past immediately restores it to overdue status.
- **Upcoming:** An **incomplete** task (`isCompleted: false`) whose `dueDate` falls between `now` and `now + 7 days` (`now <= dueDate <= now + 7 days`).
- **Search (`search`):** Case-insensitive, regex-escaped substring match against both `title` and `description`, scoped exclusively to the authenticated user's tasks.
- **Filters:** Combine `status` (`all`, `pending`, `overdue`, `upcoming`, `completed`) or `isCompleted` (`true`/`false`), `priority` (`Low`, `Medium`, `High`), and sorting (`sortBy`: `dueDate`, `priority`, `createdAt`, `updatedAt`, `title`; `sortOrder`: `asc`, `desc`) with pagination (`page`, `limit`).

---

## 13. Running Tests

### Backend Automated Tests (Jest + Supertest + In-Memory MongoDB)
```bash
cd backend
npm test
```
Test suites included:
- `tests/auth.test.js` — registration, email normalization, duplicate rejection, generic login errors, missing/invalid/expired JWT, logout invalidation
- `tests/tasks.security.test.js` — full User A vs User B isolation across retrieve, list, summary, update, complete, reopen, delete, `userId` spoofing attempts, and unauthenticated requests
- `tests/tasks.edgeCases.test.js` — empty/long titles, invalid priority, invalid ObjectId, nonexistent task, negative/zero pagination, empty list, zero-result search, past due dates, completed overdue task, reopened overdue task, 7-day upcoming window, priority sorting
- `tests/profile.test.js` — profile view/update, duplicate email conflict, password change, and `tokenVersion` invalidation of old JWTs

### Flutter Static Analysis & Tests
```bash
cd mobile
flutter analyze
flutter test
```

---

## 14. Screenshots

> Add screenshots from an emulator or physical device run before final submission:

| Screen | Preview |
|---|---|
| Login & Registration | `docs/screenshots/login.png` |
| Dashboard Overview | `docs/screenshots/dashboard.png` |
| Task List & Filters | `docs/screenshots/tasks.png` |
| Create / Edit Task | `docs/screenshots/create_task.png` |
| Task Detail View | `docs/screenshots/task_detail.png` |
| Profile & Change Password | `docs/screenshots/profile.png` |
