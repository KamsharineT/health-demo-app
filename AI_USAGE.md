# AI Usage

## Tools Used

- **ChatGPT** (OpenAI) — initial scaffolding and architecture discussion
- **Claude Code** (Anthropic) — code review, bug detection, and infrastructure fixes

---

## How AI Was Used

| Area           | What AI Did                                                                     | What I Did Manually                                                                 |
| -------------- | ------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| API design     | Suggested endpoint structure and DRF serializer patterns                        | Decided the health/items/auth endpoint split and RBAC model                         |
| Security       | Generated JWT settings, CORS config, rate limiting boilerplate                  | Chose security stack (SimpleJWT, DRF throttling), validated each rule               |
| Terraform      | Wrote VPC/subnet/SG/RDS/ALB/WAF resource blocks from architecture description   | Designed the 3-tier network layout, chose instance types, reviewed IAM policies     |
| CI/CD pipeline | Generated the GitHub Actions YAML structure                                     | Decided Dev→QA→Stage gate model, branch rules, deployment options                   |
| Tests          | Scaffolded pytest fixtures and test cases                                       | Chose test scenarios (RBAC paths, invalid payloads), verified expected status codes |
| Bug fixes      | Identified cache invalidation bug, wrong docker-compose path, hardcoded API URL | Confirmed each fix made sense before applying                                       |

---

## High-Level Prompts Used

1. **App scaffold**: "Create a Django REST Framework app with JWT auth, an `/api/items` CRUD endpoint, and a `/health` endpoint. Add role-based permissions: staff can read/create, superuser can delete."

2. **Frontend**: "Build a React app that calls the Django backend. It should have a login form that stores JWT tokens in localStorage, a form to add items, a table to list items with a delete button, and a health check indicator."

3. **Security hardening**: "Review my Django settings and add: CORS lockdown to a specific origin, DRF rate throttling, input validation on the serializer for patient_name (min 2 chars), patient_age (1-120), and discharge_date (must not be in the past)."

4. **Terraform**: "Write Terraform for AWS: a VPC with 2 public subnets, 2 private app subnets, 2 private DB subnets, NAT gateways, an internet-facing ALB, a private EC2 app instance, a private RDS PostgreSQL instance, S3 with encryption, CloudWatch logs, WAF rate limiting, and Secrets Manager IAM role for the EC2."

5. **CI/CD**: "Write a GitHub Actions workflow with three jobs: Dev (lint + unit tests + docker build + push to GHCR), QA (docker-compose stack + integration tests), Stage (deploy to SSH host or AWS ECS on merge to main)."

6. **Code review**: "Review this project for missing pieces, bugs, and production-readiness issues. Check docker-compose wiring, Dockerfile correctness, cache invalidation, hardcoded values, and CI/CD gaps."

7. **AWS issue Fix**: "After executed Terraform plan and deployed everything, the end point http://synapxe-alb-2007417168.us-east-1.elb.amazonaws.com/ kept returning 503 Service Temporarily Unavailable. fixed that issue using AI"

Two issues:

1. The env var is ALLOWED_HOSTS in Terraform but settings.py reads
   DJANGO_ALLOWED_HOSTS — mismatch
2. Even if fixed, the ALB health check uses the container's
   private IP (10.0.x.x) which changes every deploy

---

## What I Changed Manually

- Verified all Terraform security group rules and subnet CIDRs against the intended architecture
- Reviewed and confirmed RBAC permission class logic (`IsStaffUser`, `IsAdminUser`)
- Adjusted JWT token lifetime to 30 minutes based on the sensitivity of patient data
- Chose `python:3.11-slim` base image to reduce attack surface over the full image
- Removed hardcoded 0.0.0.0/0 SSH CIDR defaults from Terraform after AI-generated code left them open
- Verified that `cache.delete("items_list")` was placed after `serializer.save()` and not before
