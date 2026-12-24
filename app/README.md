# DidIt!, the phone app

The web app in [`../tan`](../tan) packed as an Android app with [Capacitor](https://capacitorjs.com). Each coach's recorded voice is fetched from this repository the first time that coach is chosen and kept on the phone; reminders ring while the app is closed (`../tan/js/native.js`).

`HomePlugin.java` saves a backup where the person says and feeds the four home screen widgets (`Tile.java` holds what they share, `WidgetState.java` what they show at a given moment). `./gradlew testDebugUnitTest` draws them at every hour of a day into `android/app/build/widget` and checks that streaks are counted as in the app.

`store/` holds what Google Play asks for: texts, pictures, the privacy page and the answers for its forms.

Needs Node 24, JDK 21 and the Android SDK.

    npm install
    npm run apk      # android/app/build/outputs/apk/debug/app-debug.apk

`android/debug.keystore` signs test builds only, so that a new test build can be installed over the old one. A store release needs its own key: put it beside `android/upload.properties` (both are ignored by git) and run `./gradlew bundleRelease`.
