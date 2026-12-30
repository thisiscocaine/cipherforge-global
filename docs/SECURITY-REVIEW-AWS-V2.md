# CTF-arisksec v2.0 — security review and residual risk

**Review type:** Source-level design review and syntax checks. This is not an independent penetration test, a production deployment review, or a certification.

## Controls represented in source

| Surface | Controls | Remaining limitation |
|---|---|---|
| Identity | Cognito email verification, SRP password authentication, 15-character minimum password policy, email password recovery | TOTP is optional; no enforced admin recovery workflow |
| TOTP | Cognito software-token association, QR enrollment, code verification, preferred TOTP setting | User must enroll; no SMS fallback; lost-authenticator recovery needs operator support |
| Passkeys | WebAuthn challenge, exact origin/RP configuration, required user verification, signature verification, credential sign counter, short-lived one-use challenges | Needs browser/device matrix testing and real WebAuthn deployment verification |
| API sessions | Opaque random session cookie, SHA-256 stored session digest, `__Host-` prefix, Secure, HttpOnly, SameSite=Strict, two-hour expiry | No idle sliding renewal or user self-service session inventory/revocation UI |
| CSRF/CORS | Exact frontend origin, credentialed CORS, CSRF token on mutations, no wildcard origin | Must match the exact canonical Amplify origin (`www` in the current domain settings) |
| GraphQL | Depth and complexity bounds; authenticated endpoint; organizer role authorization | Full query fuzzing, schema review and query timeouts remain outstanding |
| CTF flags | HMAC-SHA256 keyed flag digests, Secrets Manager key, constant-time digest comparison, attempt limits, unique solve index | Flag rotation and anti-collusion monitoring are not automated |
| Scoring | Server-side checks for event state/registration, duplicate-solve uniqueness, required-challenge certificate gate | Team aggregate scoring and event-specific team rankings not complete |
| Data | Private encrypted RDS MySQL, private DB subnet, DB SG only accepts Rails tasks, backups and deletion protection | Restore drills and RDS performance testing not run |
| Assets | S3 block-public-access, TLS, encryption, versioning | Challenge artifact upload/authorization workflow is not yet complete |
| Edge | HTTPS ALB, HTTP-to-HTTPS redirect, AWS WAF common/bad-input rule groups and IP rate rule | WAF tuning, false-positive review and DDoS/load test not run |
| Operations | CloudWatch logs, retention, ECS circuit breaker and health check | Alert routing, incident response playbook, SOC monitoring and cost anomaly runbook remain to be configured |
| Credentials | Unique credential UUID, server-side HMAC proof, public verification JSON | This custom HMAC record is not itself a Credly-issued badge; Credly adapter is disabled until issuer authorization is supplied |

## Important design choices

- Cognito is used for password + verified-email + optional TOTP. Passkeys are implemented separately with Rails WebAuthn. This avoids pretending Cognito's independent passwordless/passkey and TOTP preference paths can always be combined without authentication-flow constraints. The WebAuthn path requires authenticator user verification.
- Cognito access and ID tokens are exchanged server-side for an opaque Rails session. The API session is not stored in JavaScript-accessible browser storage.
- `sessionStorage` is used only for temporary Cognito client tokens. The API's session credential is HttpOnly and host-only.
- The `api.sagarpanthi.com.np` DNS name must resolve to the Rails Application Load Balancer, not to Amplify frontend hosting.

## Known implementation gaps

1. Automatic Credly issue API adapter is deliberately not implemented without CTF-arisksec's verified Credly issuer agreement, organization ID, badge template and approved API contract.
2. Team create/join endpoints and the UI are present; team aggregate scoring, team competition brackets and team Hall of Fame are not complete.
3. The WebAssembly browser lab is for constrained educational modules only. It is not a hard isolation boundary against malicious modules and is not a remote pwn/malware sandbox.
4. TOTP MFA is optional. Organizer users should be required operationally to enable TOTP and register a passkey until an enforced enrollment flow is implemented.
5. No independent penetration test, browser WebAuthn compatibility test, GraphQL fuzz test, concurrency/load test, disaster recovery exercise or live AWS deployment was performed in the build environment.
6. v1.2.2 data are not automatically migrated. A separately reviewed export/import plan is required if the old site already has users, solves, teams or certificates.
7. Security email, privacy/retention policy, account deletion, notifications, SIEM alerting and abuse-reporting workflow need operator completion.

## Release decision

**Staging candidate only.** Do not advertise the platform as zero-risk or security-certified. Before public CTF competitions, deploy to staging, verify TLS/CORS/cookie attributes, test password recovery, TOTP and passkeys on multiple browsers/devices, test organizer authorization and duplicate solve concurrency, run a restore drill, complete independent penetration testing, and fix all critical/high findings.
