# Security

## 1. Secrets Strategy

### Local Development
Secrets are loaded from a `.env` file in the backend root via `python-dotenv`.
The `.env` file is listed in `.gitignore` and is never committed.
A `.env.example` (or inline docs in README) describes required keys without real values.

### CI/CD (GitHub Actions)
All secrets are stored as **GitHub Actions repository secrets** (Settings → Secrets and variables → Actions).
They are injected at runtime as environment variables and are never printed in logs.

Variables used:
- `DJANGO_SECRET_KEY` — Django cryptographic signing key (JWT, sessions, CSRF)
- `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` — AWS deploy credentials (long-lived; planned migration to OIDC — see ENHANCEMENT.md)
- `STAGE_SSH_USER` / `STAGE_HOST` — SSH deployment target (Option A: VM deploy)
- `STAGE_URL` — stage environment health-check URL for smoke test

No secret values appear in any committed file, pipeline YAML, or Docker image layer.

### Production (AWS)
Secrets are stored in **AWS Secrets Manager** under a named secret (JSON key-value pairs).
`DJANGO_SECRET_KEY` and other runtime secrets are injected into the ECS Fargate task via `secrets:` in the ECS task definition — the container never writes them to disk or logs.
The ECS task execution role accesses Secrets Manager via an **IAM task execution role** (no long-lived keys inside the container).
The Terraform IAM policy grants only `secretsmanager:GetSecretValue` and `secretsmanager:DescribeSecret` on the specific secret ARN — least privilege.

---

## 2. Security Measures Implemented

| Measure | Implementation |
|---------|----------------|
| **JWT Authentication** | `djangorestframework-simplejwt` — 30-min access tokens, Bearer scheme |
| **Role-Based Access Control** | `IsStaffUser` (health + items), `IsAdminUser` (delete) permission classes |
| **Rate Limiting** | DRF throttling: 1000 req/day for auth users, 100 req/day for anonymous |
| **Input Validation** | Server-side: `ItemSerializer` validates name length, age range, future discharge date. Client-side: mirrors same rules before API call |
| **CORS Lockdown** | `CORS_ALLOW_ALL_ORIGINS = False`; allowed origins loaded from `CORS_ALLOWED_ORIGINS` env var |
| **Password Hashing** | Django default PBKDF2-SHA256 via `create_user()` |
| **WAF** | AWS WAFv2 attached to ALB — rate-limit rule blocks >1000 req/IP, CloudWatch metrics enabled |
| **Network Isolation** | EFS and ECS Fargate tasks in private subnets; only ALB is public; bastion EC2 for maintenance access; EFS security group allows NFS (2049) from app_sg only |
| **Debug Off in Production** | `DJANGO_DEBUG` defaults to `False`; must be explicitly enabled |

---

## 3. Risk Notes and Mitigations

| Risk | Severity | Mitigation |
|------|----------|------------|
| Long-lived AWS IAM keys in CI | High | Mitigation: use GitHub OIDC + short-lived tokens via `aws-actions/configure-aws-credentials` (planned enhancement — see ENHANCEMENT.md) |
| SSH open to 0.0.0.0/0 on bastion | High | Fixed: `ssh_cidr` and `bastion_ssh_cidr` Terraform variables now have no default — must be explicitly set to a restricted IP range |
| HTTP only on ALB | High | Mitigated: `acm_certificate_arn` Terraform variable added; when set, HTTP listener auto-redirects to HTTPS 443 with TLS 1.3 policy |
| JWT tokens stored in localStorage | Medium | Tokens are accessible to JS; acceptable for this scope. Production improvement: use HttpOnly cookies with CSRF protection |
| No JWT refresh token rotation | Medium | `ROTATE_REFRESH_TOKENS` not enabled. Enhancement: enable `BLACKLIST_AFTER_ROTATION` in SimpleJWT settings |
| SQLite on EFS — no automated backups | Medium | EFS stores the SQLite database file. AWS Backup policy not yet configured — data loss risk on accidental EFS deletion. Planned: enable AWS Backup for EFS in ENHANCEMENT.md |
| Docker images run as root | Low | Fixed: non-root `appuser` added to backend Dockerfile |
| Superuser created manually | Low | Document that initial superuser must be created via `manage.py createsuperuser` post-deploy — not seeded in code |
