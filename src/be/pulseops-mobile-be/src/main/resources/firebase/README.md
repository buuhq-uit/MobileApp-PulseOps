# Firebase Service Account Key

Place your `serviceAccountKey.json` file in this directory.

## How to obtain:
1. Go to https://console.firebase.google.com/
2. Open your project → Project Settings → Service accounts
3. Click "Generate new private key"
4. Rename to `serviceAccountKey.json` and place here

## IMPORTANT:
- This file is listed in `.gitignore` and must NEVER be committed to git
- Required only when `pulseops.fcm.enabled=true` in application.yml
