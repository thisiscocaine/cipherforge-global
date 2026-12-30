# Security policy — CTF-arisksec

CTF-arisksec is a security education and competition platform. Report vulnerabilities privately to the monitored security contact configured by the operator. Replace the placeholder security contact with an address that is actively monitored before public registration.

## Scope

- React frontend and Amplify-hosted static assets.
- Rails GraphQL/API service, Cognito authentication integration, WebAuthn passkeys, MySQL data model, scoring and certificate verification.
- AWS infrastructure provisioned by `infra-v2/` in an account controlled by CTF-arisksec.

Only test systems and accounts for which you have explicit authorization. Do not access competitor data, attempt service disruption, run malware against the platform, or upload hostile binaries to the browser WASM lab.

## Security controls

See `docs/SECURITY-REVIEW-AWS-V2.md`. Secrets must remain in AWS Secrets Manager or operator-managed secure stores. Never commit passwords, AWS keys, signing keys, API tokens, participant recovery codes, plaintext flags or private challenge artifacts.

## Known limitations

The release is not penetration-tested or security-certified. TOTP is optional; team aggregate scoring is incomplete; Credly issuance awaits issuer authorization; and the browser WASM lab is not a hostile-code sandbox. Do not advertise zero risk.
