# Enhancement Roadmap

## Completed

| Item | Notes |
|------|-------|
| Migrate to ECS Fargate | EC2 replaced with ECS Fargate; auto-scaling ready |
| CloudFront + S3 for frontend | React assets served from CDN via CloudFront distribution |
| Hardcoded secrets removed | docker-compose uses env_file / env var substitution |
| docker-compose.ci.yml | SQLite-based CI stack; no PostgreSQL dependency |
| docker-compose.stage.yml | Pulls pre-built GHCR images for stage deployment |
| Trivy image scanning | CRITICAL vulnerability scan on backend and frontend images in CI |
| ECS deploy in CI | Full task definition update + `ecs wait services-stable` in stage job |
| Smoke test fixed | Cypress (not installed) replaced with `curl http://localhost:3000/` |

---

## Next 10 Improvements

### 1. Security and Hardening

- **GitHub OIDC for CI** — replace long-lived `AWS_ACCESS_KEY_ID`/`AWS_SECRET_ACCESS_KEY` secrets with OIDC short-lived credentials via `aws-actions/configure-aws-credentials`; eliminates static key rotation risk
- **RBAC refinement** — add role-based doctor/nurse/admin user model field; enforce on endpoints (not just `is_staff`)
- **JWT refresh automation** — axios interceptor to auto-refresh access token and retry 401 responses
- **WAF custom rules** — SQLi/XSS protection rules in WAFv2; enable OWASP Core Rule Set via AWS managed rules
- **CORS production lock-down** — whitelist only the real production domain via `CORS_ALLOWED_ORIGINS` env var (already env-driven, just needs real domain set)

### 2. API Correctness and Validation

- **Add `GET /api/items/<id>/` and `PATCH /api/items/<id>/`** — individual item retrieval and update
- **Soft delete and archiving** — set `is_deleted=True` instead of removing rows; support restore
- **Pagination and filtering** — DRF `PageNumberPagination`; filter by `patient_name`, `discharge_date` range
- **Cache invalidation** — bust the 60s `GET /api/items` cache on POST/DELETE so new data appears immediately

### 3. Testing

- **Backend integration tests** — tests/integration/ directory referenced in CI but does not exist yet; add at minimum login + CRUD flow
- **Boundary tests** — invalid age (0, 121), past discharge dates, empty/single-char patient names
- **Frontend unit tests** — expand `App.test.js` to cover all components with mocked API
- **Cypress E2E tests** — cover login/logout, add item, delete item, and unauthorized error flows (requires adding cypress to package.json)

### 4. Infrastructure and Deploy

- **Terraform remote state** — S3 backend + DynamoDB state locking to support team workflows; prevents state file conflicts on concurrent applies
- **EFS backup policy** — enable AWS Backup for EFS to protect SQLite data; currently no backups configured
- **desired_count > 1 (read replicas)** — SQLite single-writer limit means only one writable task; consider migrating to PostgreSQL on RDS if multi-instance needed in future

### 5. Observability and Reliability

- **CloudWatch alarms** — CPU > 80%, HTTP 5xx rate > 1%, 429 rate spikes
- **Structured logging** — JSON log format for backend; ship to CloudWatch Logs Insights
- **Separate liveness/readiness endpoints** — `/health/live` (process running) and `/health/ready` (DB + cache connected)

### 6. UX and Features

- **Edit item form** — PUT/PATCH form in `ItemList` per row
- **Pagination UI** — page controls in `ItemList` tied to backend pagination
- **Patient detail view** — click a row to see full record; export as CSV

### 7. Developer Experience

- **Pre-commit hooks** — Black, isort, flake8 for Python; ESLint for JS; enforced before commit
- **`.env.example`** — committed template showing all required env var keys without values

---

## Timeline

### Week 1 (Immediate — before production launch)

| Priority | Task |
|----------|------|
| Critical | Replace CI AWS long-lived keys with OIDC |
| Critical | Add CloudWatch alarms for 5xx rate and CPU |
| Critical | Create backend integration tests (tests/integration/) — CI references them but they don't exist |
| Critical | Enable EFS backup policy for SQLite data protection |
| High | Add `GET /api/items/<id>/` and `PATCH /api/items/<id>/` |
| High | Add Terraform remote state (S3 + DynamoDB lock) |
| High | Fix cache invalidation on POST/DELETE /api/items |
| Medium | Add pre-commit hooks (Black, flake8, ESLint) |

### Month 1 (Stabilization and Quality)

| Priority | Task |
|----------|------|
| High | Add JWT refresh token rotation and axios interceptor |
| High | Implement soft delete with archive/restore |
| High | Add pagination and filtering on `GET /api/items` |
| Medium | WAF managed rule groups (OWASP CRS via AWS) |
| Medium | Structured JSON logging + CloudWatch Logs Insights dashboard |
| Medium | Cypress E2E tests (add cypress to package.json first) |
| Low | Role model expansion (doctor/nurse/admin roles) |
| Low | Patient detail page + CSV export |
