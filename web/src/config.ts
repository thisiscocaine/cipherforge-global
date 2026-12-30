export const config = {
  apiBase: (import.meta.env.VITE_API_BASE as string | undefined)?.replace(/\/$/, '') || 'https://api.sagarpanthi.com.np',
  region: import.meta.env.VITE_AWS_REGION || 'us-west-2',
  userPoolId: import.meta.env.VITE_COGNITO_USER_POOL_ID || '',
  userPoolClientId: import.meta.env.VITE_COGNITO_CLIENT_ID || '',
  issuerName: 'CTF-arisksec',
  version: '2.0.0'
};
export const isAuthConfigured = Boolean(config.userPoolId && config.userPoolClientId);
