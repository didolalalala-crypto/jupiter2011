# DidIt!, the phone app

The web app in [`../tan`](../tan) packed as an Android app with [Capacitor](https://capacitorjs.com). The phone's own voice speaks for the coaches, and reminders ring while the app is closed (`../tan/js/native.js`).

Needs Node 24, JDK 21 and the Android SDK.

    npm install
    npm run apk      # android/app/build/outputs/apk/debug/app-debug.apk

`android/debug.keystore` signs test builds only, so that a new test build can be installed over the old one. A store release needs its own key, which must never be committed.
