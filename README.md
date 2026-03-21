## How to run locally

### Backend

1. `cd backend`
2. Create and activate venv:
   - `python3 -m venv .venv`
   - `source .venv/bin/activate`
3. Install requirements:
   - `pip install -r requirements.txt`
4. Create `.env` or `.env.local` values:
   - `DJANGO_SECRET_KEY=...`
   - `DJANGO_DEBUG=True`
   - `DJANGO_ALLOWED_HOSTS=localhost`
   - DB settings etc (or SQLite local)
5. Apply migrations:
   - `python manage.py migrate`
6. Start server:
   - `python manage.py runserver`

### Frontend

1. `cd my-frontend`
2. Install dependencies:
   - `npm ci`
3. Run dev server:
   - `npm start`
4. Build production bundle:
   - `npm run build`

### Optional Docker/local stack

1. `docker compose up --build`
2. On browser:
   - backend: `http://localhost:8000/health`
   - frontend: `http://localhost:3000`

## How to trigger pipeline

### GitHub Actions (main / dev)

- Push new commits to `main` or `dev`.
- Create/merge a PR into `main`/`dev`.
- Workflow triggers:
  - `dev` job: lint/test/build/docker
  - `qa` job (needs dev): stack + integration tests
  - `stage` job (needs qa, main only): deploy to stage host or AWS

### Manual trigger

- In GitHub repo → Actions → `Synapxe CI/CD` → Run workflow
- Choose branch (`main` or `dev`)

### Branch gates

- `main`: full dev→qa→stage promotion
- `dev`: dev + qa for fast verification

### Status feedback

- passes: green tick
- fails: red with logs and failing step (Python/JS test or infra)

## URLS

Frontend : https://d2z82cuppk71qz.cloudfront.net
Backend : http://synapxe-alb-2007417168.us-east-1.elb.amazonaws.com
