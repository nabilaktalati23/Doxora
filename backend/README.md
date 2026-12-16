# Doxora document assistant service

A small FastAPI service between the app and Gemini. The app sends the text of one
document (after the person agrees); the service asks Gemini for a summary or an
answer, kept to the document, and returns it. It stores nothing: the text is not
written to disk and not logged. The Gemini key lives only here.

## Set up (once)

```powershell
cd backend
.venv\Scripts\python.exe -m pip install -r requirements.txt
copy .env.example .env      # then put the key in .env:  GEMINI_API_KEY=...
.venv\Scripts\python.exe scripts\check_gemini.py   # lists the models, tests the key
```

`.env` is ignored by git. Set `GEMINI_MODEL` to a model that `check_gemini.py`
lists (the default is `gemini-3.5-flash-lite`).

## Run

```powershell
cd backend
.\run.ps1          # same as: python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

The phone must reach the computer: both on the same Wi-Fi, the computer's address
(`ipconfig`, for example `192.168.1.103`) typed in the app under
Assistant > Server address as `http://192.168.1.103:8000`, and Windows Firewall
must allow port 8000 (run `.\run.ps1 -OpenFirewall` once, as administrator).

## Endpoints

| Method | Path | Body | Answer |
|---|---|---|---|
| GET | `/v1/health` (`?deep=true` also asks Gemini) | | `{status, model, configured, gemini_reachable}` |
| POST | `/v1/assistant/summary` | `{text, language: ar/tr/en, title?}` | `{summary}` |
| POST | `/v1/assistant/ask` | `{text, question, history[{role,text}], language, title?}` | `{answer}` |

Errors are `{code, message}`: `not_configured` 503, `too_large` 413,
`invalid_request` 422, `upstream_busy` 429, `upstream_rejected` 502,
`upstream_unavailable` 502, `upstream_timeout` 504, `blocked` 422,
`empty_answer` 502, `server_error` 500. The message never contains the key or
the text of the document.

## Tests

```powershell
.venv\Scripts\python.exe -m pip install -r requirements-dev.txt
.venv\Scripts\python.exe -m pytest -q
```

The tests use a fake Gemini; they need no key and no network.

## Put it on the internet (HTTPS) with Render

The APK can only reach a computer on its own Wi-Fi unless the service is hosted.
The app accepts plain HTTP only for addresses of the phone's own network, so a
hosted service must be **HTTPS**; Render gives that on `https://<name>.onrender.com`.
The Gemini key is set **in the Render dashboard**, never in the image, the
repository or the app.

**What is already prepared (do not add a second configuration):**
`render.yaml` (at the repository root), `backend/Dockerfile`, `backend/requirements.txt`.
The service listens on `0.0.0.0` and the port Render gives in `PORT` (10000 by
default); the health check is `GET /v1/health`; it needs no build or start command
because the Docker runtime uses the `Dockerfile`.

**Steps from the Render dashboard**

1. Put the project on GitHub (commit and push; `backend/.env` is ignored by git
   and must never be pushed).
2. Render > **New** > **Blueprint** > choose the repository. It reads `render.yaml`
   and proposes one web service, `doxora-assistant`, region Frankfurt, plan Free.
3. It asks for the two secrets (marked `sync: false`):
   - `GEMINI_API_KEY`: your Google AI Studio key.
   - `ASSISTANT_ACCESS_TOKEN`: a long random secret. The app is built with the same
     one. (`backend/.env` already has one made for this; any long random text works.)
4. Apply and wait for the deploy. Then open `https://<name>.onrender.com/v1/health`:
   it must show `"configured": true` and `"protected": true`.
5. Build the app for that address, from the repository root:
   ```powershell
   .	oolsuild_release.ps1 -AssistantUrl https://<name>.onrender.com
   ```
   The script accepts only an HTTPS address of a public host (never 192.168.x.x,
   10.x.x.x or localhost), builds the Release APK, then searches the compiled app and
   **fails if it finds a private address or the Gemini key or the access token**. The
   result is `delivery\Doxora-<version>.apk` with its SHA-256. The address is the only
   thing given to the build; it is not a secret.
6. **The access code is typed once on the phone, not built into the app:** open
   Document Assistant > menu (the three dots) > Server address > Access code, enter the
   value of `ASSISTANT_ACCESS_TOKEN`, Save. (Give it to the doctor with the APK, by a
   message.) Until it is set, the assistant's first screen says the code is missing.

**Environment variables** (names only)

| Name | Where it comes from |
|---|---|
| `GEMINI_API_KEY` | secret, you type it in the dashboard |
| `ASSISTANT_ACCESS_TOKEN` | secret, you type it in the dashboard |
| `REQUIRE_ACCESS_TOKEN` | `true` in `render.yaml`: without a token the service refuses every request |
| `GEMINI_MODEL`, `GEMINI_FALLBACK_MODELS`, `GEMINI_THINKING_LEVEL` | in `render.yaml` |
| `PORT` | set by Render; do not set it |
| `RATE_LIMIT_PER_MINUTE`, `DAILY_REQUEST_CAP` | optional (defaults 20 and 500) |

**If you choose Render's Python runtime instead of Docker** (not needed): Root
Directory `backend`; Build Command `pip install -r requirements.txt`; Start Command
`python -m uvicorn app.main:app --host 0.0.0.0 --port $PORT`; Health Check Path
`/v1/health`; environment variable `PYTHON_VERSION` `3.13.5` or the closest 3.13.

**The free plan sleeps** after 15 minutes without a request. The first request
afterwards takes about a minute to wake it (the app waits up to two minutes).
Free instances also lose their memory when they sleep, which is fine here: the
service keeps nothing.

**Any other host** (Google Cloud Run, Fly.io, a VPS): the same `Dockerfile` and the
same environment variables.

**Protection**

- Every assistant request needs `x-doxora-token`; with `REQUIRE_ACCESS_TOKEN=true` a
  forgotten token makes the service refuse everything instead of leaving it open.
- One address may ask `RATE_LIMIT_PER_MINUTE` times a minute and the whole service
  `DAILY_REQUEST_CAP` times a day, so a stranger who finds the address cannot use up
  the Gemini quota.
- No CORS (no web page may call it), no interactive docs, no OpenAPI file.
- The access code is **not in the APK** (it is typed on the phone), and the key is never in
  the app either. A person who has the code can use the service, so give it only to the
  people who should.
- Nothing about a document is stored or logged.
