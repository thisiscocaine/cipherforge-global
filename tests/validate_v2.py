from pathlib import Path
import json, re, sys
root = Path(__file__).resolve().parents[1]
failures=[]
def require(condition, message):
    if not condition: failures.append(message)

required_paths = [
    'amplify.yml','customHttp.yml','web/package.json','web/src/App.tsx','web/src/theme.css',
    'web/src/lib/auth.ts','web/src/lib/graphql.ts','web/public/wasm-runner.js','web/public/security.html',
    'api/Gemfile','api/config/routes.rb','api/app/controllers/sessions_controller.rb',
    'api/app/controllers/passkeys_controller.rb','api/app/graphql/ctf_arisksec_schema.rb',
    'api/app/services/challenge_engine.rb','api/app/services/certificate_issuer.rb',
    'infra-v2/lib/ctf-arisksec-stack.ts','docs/DEPLOYMENT-AWS-V2.md','docs/SECURITY-REVIEW-AWS-V2.md'
]
for p in required_paths: require((root/p).is_file(), f'missing required file: {p}')
require(not (root/'site').exists(), 'stale v1 static site directory remains')
require(not (root/'infra').exists(), 'stale v1 Cloudflare/Worker infrastructure remains')

app=(root/'web/src/App.tsx').read_text()
theme=(root/'web/src/theme.css').read_text()
auth=(root/'web/src/lib/auth.ts').read_text()
controller=(root/'api/app/controllers/application_controller.rb').read_text()
passkeys=(root/'api/app/controllers/passkeys_controller.rb').read_text()
engine=(root/'api/app/services/challenge_engine.rb').read_text()
stack=(root/'infra-v2/lib/ctf-arisksec-stack.ts').read_text()
credly=(root/'api/app/services/credly_issuer.rb').read_text()
seeds=(root/'api/db/seeds.rb').read_text()

require('CTF-arisksec' in app, 'organization branding missing')
require(all(v in theme for v in ['--bg:#101914','--green:#a7efbb','--shadow:']), 'dark green neumorphic theme tokens missing')
require('terminal' not in app.lower() and 'command prompt' not in app.lower(), 'terminal-style UI text remains')
require("from 'react'" in app and 'Hall of Fame' in app and 'Account security' in app, 'React UI modules missing')
require(all(v in auth for v in ['signUp','signIn','resetPassword','setUpTOTP','navigator.credentials.create','navigator.credentials.get']), 'authentication controls incomplete')
require("setKeyValueStorage(sessionStorage)" in (root/'web/src/main.tsx').read_text(), 'Cognito browser token storage is not tab-scoped')
require('__Host-ctfarisksec' in controller and 'HttpOnly' in controller and 'SameSite=Strict' in controller and 'Secure' in controller, 'secure session cookie attributes missing')
require('require_exact_origin!' in controller and 'secure_compare' in controller and 'require_csrf!' in controller, 'origin/CSRF controls missing')
require("user_verification: 'required'" in passkeys, 'WebAuthn user verification not required')
require('FLAG_HMAC_KEY' in engine and 'secure_compare' in engine and 'MAX_ATTEMPTS_PER_MINUTE' in engine, 'server-side flag verification controls missing')
require('max_depth 12' in (root/'api/app/graphql/ctf_arisksec_schema.rb').read_text(), 'GraphQL depth limit missing')
require('wafv2' in stack and 'PRIVATE_ISOLATED' in stack and 'deletionProtection: true' in stack and 'BLOCK_ALL' in stack and "ENABLE_ECS_EXEC === 'true'" in stack, 'AWS security infrastructure controls missing')
require('Cognito' in stack and 'TOTP' in (root/'docs/DEPLOYMENT-AWS-V2.md').read_text(), 'identity configuration docs missing')
require('Credly API adapter must be configured' in credly and 'approved' in credly, 'Credly adapter should fail closed before issuer contract')
require('not_connected' in (root/'api/app/services/certificate_issuer.rb').read_text(), 'Credly status should be honest when not configured')
require('flag_hmac = nil' in seeds, 'seeded challenge plaintext flags should not be shipped')
require(len(re.findall(r"\['[a-z0-9-]+','[^']+','(?:PQC|WEB|REVERSE|CLOUD|FORENSICS)'", seeds)) >= 10, 'synthetic challenge catalogue appears incomplete')
require('AWS_REGION' in stack and 'us-west-2' in stack, 'AWS Region guard missing')
require('security.html' in app, 'security policy link is not routed to a real page')

# Ensure archive does not include accidental local secrets or build outputs.
for p in root.rglob('*'):
    if p.is_file() and p.name in {'.env','.env.production','.env.local','credentials','id_rsa'}:
        failures.append(f'potential secret file included: {p.relative_to(root)}')

if failures:
    print('VALIDATION FAILED')
    for item in failures: print(' -', item)
    sys.exit(1)
print(f'CTF-arisksec v2 source validation PASS ({len(required_paths)} required files, security/config contracts checked).')
