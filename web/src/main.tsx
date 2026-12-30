import React from 'react';
import ReactDOM from 'react-dom/client';
import { Amplify } from 'aws-amplify';
import { cognitoUserPoolsTokenProvider } from 'aws-amplify/auth/cognito';
import { config } from './config';
import App from './App';
import './styles.css';

if (config.userPoolId && config.userPoolClientId) {
  Amplify.configure({Auth:{Cognito:{userPoolId:config.userPoolId,userPoolClientId:config.userPoolClientId,loginWith:{email:true}}}});
  // Keep temporary Cognito tokens scoped to the current tab. The Rails API then
  // exchanges them for an HttpOnly server-side session cookie.
  cognitoUserPoolsTokenProvider.setKeyValueStorage(sessionStorage);
}

ReactDOM.createRoot(document.getElementById('root')!).render(<React.StrictMode><App /></React.StrictMode>);
