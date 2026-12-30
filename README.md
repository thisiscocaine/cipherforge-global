# CTF-arisksec Global Arena v2.0

**Organization:** CTF-arisksec  
**Frontend:** `https://www.sagarpanthi.com.np`  
**Backend API:** `https://api.sagarpanthi.com.np`  
**AWS Region:** `us-west-2` (Oregon)

A full-stack CTF platform release candidate built around a clean, dark graphite **neumorphic** React interface with light-green accents. The competitor-facing UI has no decorative terminal/CLI hero or terminal-style dashboard.

## Technology stack

- **Frontend:** React 19, TypeScript, JavaScript, CSS, Vite, AWS Amplify Hosting.
- **Identity:** Amazon Cognito, verified email sign-up, SRP password login, password recovery and optional TOTP authenticator-app MFA.
- **Passkeys:** WebAuthn/FIDO2 through the Rails API, using discoverable resident credentials, exact origin/RP binding, authenticator user verification, one-time challenges and sign-counter checks.
- **Backend API:** Ruby on Rails 8 with GraphQL plus REST endpoints for authentication sessions, passkeys and public credentials.
- **Database:** Amazon RDS MySQL 8 in private isolated subnets.
- **Infrastructure:** AWS CDK, ECS Fargate, Application Load Balancer, AWS WAF, Secrets Manager, S3 and CloudWatch.
- **Research languages/labs:** JavaScript/TypeScript, Ruby, GraphQL, SQL/MySQL and WebAssembly. The client-side WASM lab is for educational modules only; it is not a hostile-code VM.

## Included features

- Modern responsive dark-neumorphic UI with light green accent, accessible focus states and reduced-motion support.
- Email registration and verification, password sign-in, password recovery and password update.
- Authenticator app (TOTP) enrollment and verification; optional MFA setting in this release.
- Passkey registration and discoverable, email-independent WebAuthn sign-in with resident credentials and user verification required.
- API-only opaque server sessions using `__Host-` Secure, HttpOnly, SameSite=Strict cookies.
- CTF events, challenge arena, server-side HMAC flag verification, rate-limited submissions and unique solve constraints.
- Individual global ranking, Hall of Fame, event completion certificate and public credential verification.
- Team creation and six-person invitation/join flow. Team aggregate scoring and team tournament brackets are not complete; current rankings are individual.
- Organizer Studio for event creation, challenge creation, flag configuration and event lifecycle. Admin access comes from the Cognito `platform-admins` group.
- Twelve synthetic PQC, GraphQL, WASM, cloud and forensics research challenges. The event stays draft until an administrator configures flags and opens it.
- WebAssembly browser lab with module-size limit, no host imports and short worker timeout. It is not suitable for hostile binaries or malware.

## Architecture

`Amplify React frontend → ALB HTTPS → ECS Fargate Rails GraphQL API → private RDS MySQL`.

Cognito handles email/password identity, verified-email recovery and optional TOTP. Rails implements WebAuthn passkeys separately. Challenge artifacts are stored in a private encrypted/versioned S3 bucket. Secrets are held in Secrets Manager. WAF and CloudWatch cover edge protection and monitoring.

## Credentials and Credly

When the Rails API verifies all required challenge solves for an eligible event, it issues one completion credential with a public verification record and HMAC integrity proof. The website exposes the verification record and Open Badges-style JSON assertion.

**Automatic Credly issuance is not enabled.** CTF-arisksec must first have a verified Credly issuer organization, published badge template, organization ID and approved write authorization/API contract. The current Credly adapter deliberately fails closed; it does not call an undocumented endpoint. Do not present a locally issued credential as a Credly badge. See [Credly issuer FAQ](https://info.credly.com/credly-frequently-asked-question) and [Credly issued badges documentation](https://www.credly.com/docs/issued_badges).

## Local development

### Frontend

```bash
cd web
cp .env.example .env.local
npm install
npm run dev
```

`VITE_COGNITO_USER_POOL_ID` and `VITE_COGNITO_CLIENT_ID` are public IDs required for the frontend identity SDK; they are not AWS credentials. Never place API secrets, AWS keys or signing keys in a Vite variable.

### Rails API

Use Ruby 3.3+, Bundler 2.5+, MySQL 8 and OpenSSL:

```bash
cd api
bundle install
cp .env.example .env
bin/rails db:create db:migrate db:seed
bin/rails server -p 3000
```

For local development use `FRONTEND_ORIGIN=http://localhost:5173`, `API_PUBLIC_BASE=http://localhost:3000` and `WEBAUTHN_RP_ID=localhost`. Generate unique local secrets; never reuse production values.

## Deploy to AWS Amplify

Follow [docs/DEPLOYMENT-AWS-V2.md](docs/DEPLOYMENT-AWS-V2.md). The React frontend builds from `web/` and Amplify publishes `web/dist`. The backend is deployed separately through `infra-v2/` to ECS Fargate/RDS behind an HTTPS ALB. `api.sagarpanthi.com.np` is a DNS CNAME to the ALB output; it is not an Amplify branch subdomain.

This archive does not deploy into your AWS account automatically. You must review CDK changes, provide the ACM certificate ARN and Amplify build-time Cognito IDs, configure DNS, and run staging validation.

## Migration and risk notes

- This is a new v2 identity pool and MySQL schema. Existing v1.2.2 users, solves, teams and certificates are not migrated automatically. Keep old AWS resources and backups until a separate migration is designed and validated.
- Team create/join works, but team aggregate scoring/rankings are not finished.
- The browser WASM runner is educational only. Adversarial native/pwn/malware/network challenge execution requires a separately designed disposable microVM runner with hard OS resource and network controls.
- Optional TOTP is not enforced for all users. Organizer accounts should enroll TOTP and a passkey until a forced enrollment/recovery workflow exists.
- Credly auto-issue integration needs a verified issuer contract and approved API access.
- No software can guarantee zero vulnerabilities. This release is a staging candidate, not production-certified.

## Validation status

Ruby files pass `ruby -c`; TypeScript/TSX files are parsed with the TypeScript compiler API; project/source validation checks pass. Full `npm install`, `tsc --noEmit`, Rails bundle/runtime tests, CDK synthesis, Docker image build, browser end-to-end tests, load tests and live AWS deployment could not be performed in this build environment because dependency installation and AWS runtime access were unavailable. Do not interpret syntax validation as a successful production build.

See [Security Review](docs/SECURITY-REVIEW-AWS-V2.md) and [Release Checklist](docs/RELEASE-CHECKLIST-V2.md).
