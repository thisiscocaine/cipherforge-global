import React from 'react';
import ReactDOM from 'react-dom/client';

import { Amplify } from 'aws-amplify';
import { cognitoUserPoolsTokenProvider } from 'aws-amplify/auth/cognito';
import { sessionStorage as amplifySessionStorage } from 'aws-amplify/utils';

import { config } from './config';
import App from './App';

import './styles.css';

// Configure Amazon Cognito authentication.
if (config.userPoolId && config.userPoolClientId) {
  Amplify.configure({
    Auth: {
      Cognito: {
        userPoolId: config.userPoolId,
        userPoolClientId: config.userPoolClientId,
        loginWith: {
          email: true,
        },
      },
    },
  });

  // Store Cognito tokens only for the current browser tab.
  // Amplify's sessionStorage implements the required async interface.
  cognitoUserPoolsTokenProvider.setKeyValueStorage(
    amplifySessionStorage
  );
}

// Ensure the React root element exists.
const rootElement = document.getElementById('root');

if (!rootElement) {
  throw new Error(
    'CipherForge initialization failed: root element was not found.'
  );
}

// Initialize the React application.
ReactDOM.createRoot(rootElement).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>
);
