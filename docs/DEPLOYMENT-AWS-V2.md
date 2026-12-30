# CTF-arisksec v2.0 — AWS Amplify + Rails deployment

This is a **new v2 architecture**, not an in-place update of the old v1.2.2 Lambda/DynamoDB stack. It uses Amplify Hosting for the React frontend and ECS Fargate + Rails GraphQL + MySQL for the API. Do not delete the old AWS stack, user pool or DynamoDB table until you have backed up and intentionally migrated any live participants, solves and certificates.

## Production names and Region

The prior Amplify domain settings showed the apex domain redirecting to `www`, so the default production frontend origin is:

- Frontend: `https://www.sagarpanthi.com.np`
- API: `https://api.sagarpanthi.com.np`
- AWS Region: `us-west-2` (Oregon)
- WebAuthn RP ID: `sagarpanthi.com.np`

The API subdomain is **not** an Amplify branch subdomain. Do not add `api` to Amplify's branch mapping. It is a DNS CNAME to the API Application Load Balancer created by CDK.

## 0. Prerequisites and cost warning

Use a protected Git repository, AWS CLI v2, Node.js 20+, npm, Docker, and a Linux/macOS shell. For local API development use Ruby 3.3+, Bundler 2.5+, and MySQL 8.

The API stack is not a free-tier-only design: it provisions a VPC with a NAT Gateway, an internet-facing Application Load Balancer, ECS Fargate tasks, an RDS MySQL instance, AWS WAF, Secrets Manager and CloudWatch. Review current prices for `us-west-2`, set AWS Budgets and billing alerts, and understand the expected monthly cost before deploying. Start in a non-production/staging AWS account if possible.

## 1. Back up the existing v1 deployment

Before changing DNS or Amplify's main branch:

1. Make a private copy of the current Git repository.
2. Export/backup the old DynamoDB data and preserve the v1.2.2 deployment outputs.
3. Record the current Amplify build settings and domain configuration.
4. Do not delete the v1 Cognito pool or DynamoDB table. v2 creates a new Cognito pool and new MySQL database; **there is no automatic v1 user/solve migration in this package**.

## 2. Request the API TLS certificate

Open AWS Certificate Manager in `us-west-2` and request a public certificate for:

`api.sagarpanthi.com.np`

Choose DNS validation. Add the exact validation CNAME record ACM provides at the DNS provider that is authoritative for `sagarpanthi.com.np`. Wait for the certificate status to become `Issued`. Do not guess the validation record or certificate ARN.

## 3. Install and deploy the AWS CDK backend

From the repository root:

```bash
cd infra-v2
npm install
```

Set the deployment environment. Replace only the certificate ARN and AWS account settings with values from your account:

```bash
export AWS_REGION=us-west-2
export CDK_DEFAULT_REGION=us-west-2
export CDK_DEFAULT_ACCOUNT="$(aws sts get-caller-identity --query Account --output text)"
export FRONTEND_ORIGIN=https://www.sagarpanthi.com.np
export API_DOMAIN=api.sagarpanthi.com.np
export API_CERTIFICATE_ARN=arn:aws:acm:us-west-2:YOUR_ACCOUNT_ID:certificate/YOUR_CERTIFICATE_ID
export API_TASK_COUNT=1
```

Bootstrap once for this AWS account and Region:

```bash
npx cdk bootstrap aws://$CDK_DEFAULT_ACCOUNT/us-west-2
```

Review the infrastructure diff first:

```bash
npx cdk diff
```

Then deploy:

```bash
npx cdk deploy
```

The stack provisions Cognito, a private RDS MySQL 8 instance, encrypted private S3, Secrets Manager keys, a VPC, ECS Fargate Rails API tasks, an HTTPS ALB and WAF. The API container runs `rails db:prepare` and idempotent seed data on boot. Keep `API_TASK_COUNT=1` for the first migration/bootstrap deployment. ECS Exec is disabled by default; enable it only for a time-limited operational need by explicitly setting `ENABLE_ECS_EXEC=true` and reviewing the associated IAM permissions. After `/up` is healthy and database setup is complete, you can scale to two or more tasks through the CDK environment and redeploy. For later schema changes, follow the release migration procedure; do not run destructive migrations automatically against live participant data.

Record these CDK outputs:

- `ApiLoadBalancerDnsName`
- `ApiCustomDomain`
- `CognitoUserPoolId`
- `CognitoWebClientId`
- `DatabaseEndpoint`
- `ChallengeAssetsBucket`
- `EcsClusterName`
- `EcsServiceName`
- `AdminGroupName`

## 4. Create the API DNS record

At your authoritative DNS provider (Route 53 only if Route 53 hosts the zone), create:

| Type | Name | Value |
|---|---|---|
| CNAME | `api` | Exact `ApiLoadBalancerDnsName` CDK output |

Do not point `api` at Amplify. Do not put an `api` branch row in Amplify Domain Management. Wait for DNS to resolve and verify:

```bash
curl -i https://api.sagarpanthi.com.np/up
```

Expected health body includes `"ok":true`, service `ctf-arisksec-api`, version `2.0.0`.

## 5. Configure Amplify build-time environment variables

Open AWS Amplify → your `cipherforge-global` app → Hosting → Environment variables. Add:

| Variable | Value |
|---|---|
| `VITE_API_BASE` | `https://api.sagarpanthi.com.np` |
| `VITE_AWS_REGION` | `us-west-2` |
| `VITE_COGNITO_USER_POOL_ID` | CDK `CognitoUserPoolId` output |
| `VITE_COGNITO_CLIENT_ID` | CDK `CognitoWebClientId` output |

These are public Cognito identifiers, not secrets. Never add AWS access keys, database passwords, Cognito client secrets, Rails keys, flag keys or Credly tokens to Amplify frontend variables.

Connect your private Git repository and production branch `main`. Keep repository root as the app root. Amplify reads the root `amplify.yml`; it installs the React dependencies in `web/`, runs `npm run build`, and deploys `web/dist`.

Keep the existing `www.sagarpanthi.com.np` frontend domain mapping and apex-to-www redirect. Do not create the `api` subdomain in Amplify. Trigger a new deployment after adding the four environment variables.

## 6. First administrator

1. Register a new account through `https://www.sagarpanthi.com.np` and verify its email.
2. Find its exact Cognito username (normally the email) in the v2 user pool.
3. Add that account to the `platform-admins` group:

```bash
aws cognito-idp admin-add-user-to-group \
  --region us-west-2 \
  --user-pool-id YOUR_COGNITO_USER_POOL_ID \
  --username 'YOUR_VERIFIED_EMAIL' \
  --group-name platform-admins
```

4. Sign out and sign in again so the ID token includes the group claim.
5. Verify non-admin users receive an authorization failure for all organizer mutations.

Do not make an account administrator by changing a browser-side role or database row manually.

## 7. Prepare the first CTF event

The Rails seed file creates a **draft** PQC/research event and 12 synthetic educational challenge records. No plaintext flags are shipped in the archive. As an administrator:

1. Open Organizer Studio.
2. Configure unique flags for all required challenges. Only HMAC digests are persisted.
3. Confirm the event has at least one required challenge and every required challenge has a flag.
4. Open registration, register competitors, and then move the event to live.
5. Test correct, incorrect, repeated and concurrent submissions in staging before the public launch.

The challenge records are synthetic learning tasks. They do not claim to break production ML-KEM, ML-DSA, Falcon or other real cryptographic systems.

## 8. Security settings for users

- Sign-up requires a verified email and a password with at least 15 characters plus the configured complexity rules.
- Password recovery uses Cognito's verified-email flow.
- Authenticator-app TOTP is opt-in in this release. Users enable it in Account Security and confirm a first code.
- Passkeys are discoverable WebAuthn credentials managed by Rails, with resident credentials and user verification required. Passkey sign-in does not ask for an email first, reducing account-enumeration leakage. It is an alternate phishing-resistant path, not Cognito's native passwordless passkey flow.
- The API exchanges Cognito tokens server-side for a two-hour host-only `__Host-ctfarisksec` cookie. The browser cannot read this cookie. Mutating GraphQL requests require an exact Origin and CSRF token.

For high-privilege organizer accounts, enforce TOTP enrollment operationally and require a passkey. The application currently offers opt-in TOTP rather than forcing enrollment for every user.

## 9. Certificates and Credly

When the server confirms every required challenge for a registered competitor is solved, Rails creates a unique public verification record with a signed integrity proof and an Open Badges 2.0-style assertion. The `Certificates` page links to the verification record and assertion JSON.

Automatic Credly issuance is intentionally disabled. It requires CTF-arisksec to have a verified Credly issuer organization, a published badge template, the issuer organization ID, and an approved write authorization/API contract. Do not invent endpoint payloads or place tokens in frontend code. Credly's own FAQ says issuer organizations pass a legal contracting/verification process before issuing credentials. After the issuer contract is supplied, complete and test the Credly adapter server-side; keep its token in Secrets Manager. Until then the website must show `Credly not connected`, not claim a badge was transferred.

## 10. Known boundaries before public launch

- Existing v1.2.2 DynamoDB users, scores and certificates are not migrated automatically to v2 MySQL/Cognito.
- Team creation and invitation are available; team aggregate scoring and team tournament brackets are not complete. Current rankings are individual.
- The browser WASM lab is bounded for educational modules, but it is not a hostile-code VM and has no hard OS-level memory/process quota. Do not run malware, native pwn binaries or network services there.
- A separate disposable microVM runner, network egress deny-by-default policy, CPU/memory/PID quotas, ephemeral credentials and teardown verification are required for genuinely hostile CTF workloads.
- TOTP is currently optional. Account deletion, email notifications, full admin recovery workflow, Credly API issuance and independent SOC monitoring are not implemented in this package.
- No source code can guarantee zero vulnerabilities. Complete staging penetration testing, concurrency/load tests, backup restore drills and independent review before inviting external participants.

## 11. Rollback

Keep the old Amplify branch and v1 AWS resources until v2 is accepted. To roll back the frontend, redeploy the previous Git commit in Amplify. To roll back the API DNS, restore the prior DNS record only if it exists and is healthy. Do not delete the retained RDS or S3 resources during rollback; investigate and restore from backups.
