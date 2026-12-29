# SevaLog for Android

The app for volunteers: sign in, find events, check in and out with the QR code, work on tasks, and share certificates.
Admins use the [website](https://github.com/aman0-007/sevalog). Both use the same [API](https://github.com/aman0-007/sevalog_backend) and database.

Kotlin, Jetpack Compose, CameraX and ML Kit. Android 8 or newer.

## Try it

Open the folder in Android Studio and press Run, or:

```bash
./gradlew installDebug
```

The debug app is installed next to the real one. To use an API on your own computer from the emulator:

```bash
./gradlew installDebug -Psevalog.apiUrl=http://10.0.2.2:5000/api -Psevalog.webUrl=http://10.0.2.2:3000
```

The addresses of the live system are in `gradle.properties`.

## Check it

```bash
./gradlew lintRelease testDebugUnitTest -Proborazzi.test.record=true
```

The tests also draw the screens, to `app/build/outputs/roborazzi`. The camera itself can only be tested on a phone.

## Publish a version

GitHub: **Actions > Release > Run workflow**, and enter a version that is higher than the last one, such as `1.0.1`.
The workflow tests, signs and publishes the app. The website's download button and the notice in older apps then lead to it:
`https://github.com/aman0-007/sevalog_android/releases/latest/download/SevaLog.apk`

The repository must be public. Otherwise volunteers cannot download the file.

### Signing key

Once, before the first release:

```bash
bash scripts/create-signing-key.sh
```

It explains the two secrets to add on GitHub. **Keep the key and its password safe.** Android only installs an update that is
signed with the same key. If it is lost, every volunteer has to remove the app and install it again.

## Structure

```
data/SevaApi.kt         all requests, the session, and saved answers for bad reception
data/SessionStore.kt    the login token, encrypted with a key of the phone
data/EventRules.kt      what a volunteer can do with an event, as on the website
data/QrCode.kt          tells check-in from check-out codes
data/Updates.kt         looks for a newer version
ui/VolunteerViewModel   the state shared by all screens
ui/Theme.kt             colours and font of the website
ui/Common.kt            cards, buttons, fields, segments: use these for new screens
ui/Page.kt              large title, header, pull to refresh, loading and errors
ui/BottomNavigation.kt  the floating bar of the website
ui/*Screen.kt           one file per screen
```

- The server decides. The app only hides buttons that would be refused.
- Event times are Indian times, wherever the phone is.
- ML Kit reads the code on the phone. No camera picture is stored or sent.
- Icons are from [Lucide](https://lucide.dev), as on the website, and stored in `res/drawable`. The font is Plus Jakarta Sans. Their licences are in `assets/licenses`.
- The application ID `tech.sai9.sevalog` identifies the app on every phone. Changing it creates a different app.
