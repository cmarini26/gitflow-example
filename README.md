# gitflow-example

A deliberately tiny PHP app for demonstrating a team git workflow: local development in a
container, feature branches, pull requests, a dev and staging environment, and production deploys.

The page shows a coloured banner for the environment it runs in, plus the version, branch and
commit, so it is always obvious what code is running where.

| Branch      | Environment | URL                   | How it gets there                 |
|-------------|-------------|-----------------------|-----------------------------------|
| `feature/*` | local       | http://localhost:8080 | `docker compose up` (your laptop) |
| `develop`   | dev         | http://localhost:8081 | `./scripts/deploy.sh dev`         |
| `staging`   | staging     | http://localhost:8082 | `./scripts/deploy.sh staging`     |
| `main`      | production  | http://localhost:8083 | `./scripts/deploy.sh production`  |

```
feature/*  ──PR──▶  develop  ──PR──▶  staging  ──PR──▶  main
  (local)            (dev)           (staging)       (production)
                                                        ▲
hotfix/*  ───────────────────────────────PR─────────────┘  then merged back down
```

## Quick start

Requirements: Git, Docker (Docker Desktop on Windows/Mac, or Colima on Mac), PHP 8.x on the host
for the deploy scripts, and optionally ngrok and the GitHub CLI (`gh`).

```bash
git clone https://github.com/cmarini26/gitflow-example.git
cd gitflow-example
docker compose up          # → http://localhost:8080
```

Windows: run the `scripts/*.sh` commands from **Git Bash** or **WSL**.

See [DEMO.md](DEMO.md) for the full presenter walkthrough.
