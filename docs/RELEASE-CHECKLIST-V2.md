# CTF-arisksec v2.0 staging and release checklist

## AWS and domains
- [ ] v1.2.2 Amplify settings, Cognito users, DynamoDB and all solve/certificate data backed up.
- [ ] ACM certificate for `api.sagarpanthi.com.np` is `Issued` in `us-west-2`.
- [ ] CDK diff reviewed and deployed to a staging account or isolated environment.
- [ ] API `api` CNAME points to the CDK `ApiLoadBalancerDnsName` output, not Amplify.
- [ ] `https://api.sagarpanthi.com.np/up` returns a healthy 200 response.
- [ ] Amplify has `VITE_API_BASE`, `VITE_AWS_REGION`, `VITE_COGNITO_USER_POOL_ID` and `VITE_COGNITO_CLIENT_ID` set.
- [ ] Amplify deploys `web/dist`; `www.sagarpanthi.com.np` remains the canonical frontend origin.
- [ ] AWS Budgets and billing alerts configured; expected ECS/RDS/ALB/NAT/WAF cost reviewed.

## Identity and session
- [ ] Verified email registration, email confirmation, SRP sign-in and logout tested.
- [ ] Password recovery and password change tested.
- [ ] TOTP setup QR, initial verification, subsequent login challenge and lost-device support procedure tested.
- [ ] Passkey add, passkey login, credential removal and revoked-session behavior tested on Android, Chrome, Firefox, Safari and supported desktop authenticator.
- [ ] Browser cookies show `Secure`, `HttpOnly`, `SameSite=Strict`, `Path=/`, and no `Domain` attribute.
- [ ] CSRF and Origin rejection tested from a disallowed origin.
- [ ] Cognito group membership controls admin access; non-admin cannot access organizer GraphQL mutations.

## Competition engine
- [ ] Every challenge flag set by an administrator; no plaintext flags appear in GraphQL or logs.
- [ ] Event cannot move to registration/live without at least one required challenge and configured flags.
- [ ] Unregistered user cannot submit flags.
- [ ] Incorrect, correct, repeated and simultaneous flag submissions tested.
- [ ] Duplicate correct submissions cannot grant points twice.
- [ ] Certificate issues only after every required challenge is solved.
- [ ] Hall of Fame entries require completed event certificates.
- [ ] Team size limit and invite-code flow tested; team aggregate score not advertised until implemented.
- [ ] WASM lab clearly warns that browser execution is not a hostile-code VM.

## Credentials and operations
- [ ] Public credential verification record signature validated independently.
- [ ] Credly auto-issuance remains disabled until verified issuer organization, badge template and authorized API contract are configured.
- [ ] MySQL backup and restore drill completed.
- [ ] CloudWatch alerts, error monitoring, rate-limit and WAF false positives reviewed.
- [ ] Independent penetration test and remediation retest completed.
- [ ] Privacy policy, retention/deletion process and monitored security contact published.
- [ ] Rollback plan and old v1 infrastructure retained until migration accepted.
