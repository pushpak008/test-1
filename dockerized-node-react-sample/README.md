# Dockerized Node.js (Express) + React (static) sample

This project contains a minimal, ready-to-run example of:
- backend: Node.js + Express (multi-stage Dockerfile)
- frontend: simple static site (React via CDN) packaged with a tiny build step, served by nginx (multi-stage Dockerfile)
- nginx reverse proxy to expose both frontend and backend on port 80
- docker-compose.yml to run everything on a Linux host

## Quick start (on a Linux host with Docker)

1. (Optional) Make the project folder available on your host. If you downloaded the ZIP, unzip it.

2. From the project root, build and start:
```bash
docker compose up -d --build
```

3. Visit `http://localhost/` in your browser. Click the button to call the backend API at `/api/hello`.

4. Stop:
```bash
docker compose down
```

## Notes
- The frontend's `build` script simply copies `public/` to `build/` so the Dockerfile can proceed without needing a full React toolchain.
- The backend uses `express` and listens on `/api/*`.
- This is a minimal demo; replace the frontend with your real React app and adjust the Dockerfile build step to use `react-scripts`, Vite, or similar as required.

