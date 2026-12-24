# TicketRouter

TicketRouter is an AI-assisted support-ticket application. The repository
contains a FastAPI backend and a React/Vite frontend. The backend loads the
trained model from `models/` and exposes ticket and report APIs.

## Architecture

- **Backend:** FastAPI, served by Uvicorn on port `8000` (or Render's `PORT`).
- **Frontend:** React/Vite. During local development, Vite proxies API requests
  to the backend. In production, `VITE_API_BASE_URL` points to the backend.
- **Model:** model assets are supplied by the GitHub Release
  `model-v1.0.0`; they are not committed to this repository.
- **Database:** SQLite. The default database is `ticketrouter.db` in the
  project directory.

On Render, deploy the API as a Docker Web Service and the UI as a Static Site.
They are two Render services connected by the frontend API URL and backend CORS
setting.

## Requirements

- Git
- Python 3.11
- Node.js 22 and npm
- Docker Desktop for local container builds
- GitHub CLI (`gh`) to download the model release for local runs and builds
- `unzip` on macOS/Linux to extract the model release

## Clone the repository

```shell
git clone https://github.com/Sairam-720/ticketrouter.git
cd ticketrouter
```

## Get the model files

The backend cannot start without `config.json`, `featurizer.json`, and
`model.pt` in `models/`. The directory is ignored by Git, so download the
release before starting the backend or building the Docker image.

Authenticate GitHub CLI if needed (`gh auth login`), then from the repository
root run:

```shell
mkdir -p release models
gh release download model-v1.0.0 \
  --repo Sairam-720/ticketrouter \
  --pattern ticketrouter-model-v1.zip \
  --dir release
unzip -o release/ticketrouter-model-v1.zip -d models
```

On Windows PowerShell, use:

```powershell
New-Item -ItemType Directory -Force release, models | Out-Null
gh release download model-v1.0.0 `
  --repo Sairam-720/ticketrouter `
  --pattern ticketrouter-model-v1.zip `
  --dir release
Expand-Archive -Path .\release\ticketrouter-model-v1.zip -DestinationPath .\models -Force
```

Confirm these files exist before continuing:

```text
models/config.json
models/featurizer.json
models/model.pt
```

## Run locally

### Start the backend

Create and activate a virtual environment from the repository root.

Windows PowerShell:

```powershell
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
python -m pip install -r requirements-serve.txt
python -m pip install torch --index-url https://download.pytorch.org/whl/cpu
python -m uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

macOS/Linux:

```shell
python3.11 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r requirements-serve.txt
python -m pip install torch --index-url https://download.pytorch.org/whl/cpu
python -m uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

The backend API is available at:

- Health check: <http://127.0.0.1:8000/health>
- Interactive API docs: <http://127.0.0.1:8000/docs>

### Start the frontend

In a second terminal:

```shell
cd frontend
npm ci
npm run dev
```

Open <http://localhost:5173>. The Vite development proxy forwards `/api` and
`/health` requests to `http://127.0.0.1:8000`.

### Build the frontend

For a production build, set `VITE_API_BASE_URL` to the backend's base URL before
building. The variable is embedded in the frontend at build time.

Windows PowerShell:

```powershell
cd frontend
npm ci
$env:VITE_API_BASE_URL = "http://127.0.0.1:8000"
npm run build
```

macOS/Linux:

```shell
cd frontend
npm ci
VITE_API_BASE_URL=http://127.0.0.1:8000 npm run build
```

The generated static site is in `frontend/dist/`.

## Build and run the Docker image

Run these commands from the repository root after downloading the model files:

```shell
docker build -t ticketrouter:latest .
docker volume create ticketrouter-data
docker run -d \
  --name ticketrouter \
  -p 8000:8000 \
  -e TICKETROUTER_DB=/data/ticketrouter.db \
  -v ticketrouter-data:/data \
  ticketrouter:latest
```

Open <http://localhost:8000/docs> or check
<http://localhost:8000/health>. `EXPOSE 8000` documents the container port;
`-p 8000:8000` publishes it on the host. `0.0.0.0` is the container's bind
address, not the URL to enter in your browser.

To see container logs:

```shell
docker logs -f ticketrouter
```

To stop and remove the container (the named database volume is retained):

```shell
docker stop ticketrouter
docker rm ticketrouter
```

If port `8000` is already in use, publish a different host port, for example
`-p 8001:8000`, and visit <http://localhost:8001/docs>.

## Deploy on Render

The GitHub Actions workflow builds and publishes the Docker image to GitHub
Container Registry (GHCR) when a commit reaches `main`. It downloads the model
release before building, so the model files do not need to be committed.

> **Important:** A direct Render build from a fresh Git checkout will not have
> the ignored `models/` directory. Deploy the image published by CI instead of
> asking Render to build the Dockerfile from source.

### 1. Publish the backend image

1. Push the code to the repository's `main` branch.
2. In GitHub, open **Actions** and wait for the **TicketRouter CI** workflow to
   pass. Its Docker job publishes
   `ghcr.io/sairam-720/ticketrouter:latest`.
3. Ensure the GHCR package is public, or configure Render with registry
   credentials that can read the private package. Do not put a token in the
   repository or in this README.

### 2. Create the backend Web Service

1. In Render, choose **New + → Web Service → Existing Image**.
2. Enter `ghcr.io/sairam-720/ticketrouter:latest` as the image URL and configure
   GHCR credentials if the package is private.
3. Set the health check path to `/health`.
4. Add the environment variable `TICKETROUTER_CORS_ORIGINS`. You can set it to
   the frontend's Render URL after creating the Static Site in the next step.
5. Create the service and wait until it is healthy. Render provides `PORT`;
   the container uses it automatically.

### 3. Create the frontend Static Site

1. In Render, choose **New + → Static Site** and connect this repository.
2. Set the branch to `main` and the root directory to `frontend`.
3. Set the build command to `npm ci && npm run build`.
4. Set the publish directory to `dist`.
5. Add the environment variable `VITE_API_BASE_URL` with the backend service
   URL, for example `https://ticketrouter-api.onrender.com` (no trailing slash).
   This value is used during the frontend build.
6. Create the Static Site and wait for its deploy to finish.

### 4. Connect the services and verify

1. Copy the Static Site's public URL, for example
   `https://ticketrouter-frontend.onrender.com`.
2. In the backend Web Service's environment settings, set
   `TICKETROUTER_CORS_ORIGINS` to that exact frontend origin (scheme and host,
   with no trailing slash), then redeploy the backend.
3. Open the frontend URL. Verify the backend at
   `https://<backend-service>.onrender.com/health` and its API docs at
   `https://<backend-service>.onrender.com/docs`.

After a new commit reaches `main`, wait for CI to publish the new image, then
deploy the latest image in Render.

### Keep ticket data between deployments

The default SQLite database is stored in the container filesystem, which is
ephemeral on Render. If the Render plan supports persistent disks, attach one
to the backend service at `/var/data` and set:

```text
TICKETROUTER_DB=/var/data/ticketrouter.db
```

Without persistent storage, local SQLite data can be lost when the service is
replaced or restarted.

## Tests and checks

From the repository root, with the Python environment activated and model
files available:

```shell
python -m pytest
```

For frontend checks:

```shell
cd frontend
npm ci
npm run lint
npm run build
```

## API endpoints

- `GET /health`
- `POST /api/tickets`
- `GET /api/tickets`
- `GET /api/tickets/{ticket_id}`
- `PATCH /api/tickets/{ticket_id}`
- `GET /api/reports/summary`
- `GET /api/reports/queues`
