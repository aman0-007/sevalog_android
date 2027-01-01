# Humbloo app

The app for the students and coordinators of Humbloo, for Android and iPhone. The [website](https://github.com/aman0-007/sevalog) is for visitors only.
Both use the same [API](https://github.com/aman0-007/sevalog_backend).

[Flutter](https://docs.flutter.dev/get-started/install) 3.50.4. Android 8 or newer.

| Part | State |
| --- | --- |
| Intro, sign up, log in, forgotten password | done |
| Home with hours and rank, badges, ranks, own details | done |
| Outings, waitlist, check-in and check-out with the QR code | done |
| Check-in and check-out by sound ("Say hi"), Android only | done, try it with real phones |
| Tasks, certificates, who gives the most, changing own details and password | done |
| Organisers: outings, check-in code, attendance, tasks, people | done |
| Notice of a new version, notifications | not there |

Organisers see all statistics on the website, at `/admin`.

## Try it

```bash
flutter run
```

The debug app is installed next to the real one. To use an API on your own computer from the Android emulator:

```bash
flutter run --dart-define=API_URL=http://10.0.2.2:5000/api
```

Without `API_URL` the app talks to the live system.

## Check it

```bash
flutter analyze
```

```bash
flutter test --update-goldens
```

The tests also draw the screens to `test/screens`: usual phone, small phone with large letters, and dark. Look at them after a change.

## Say hi: check in by sound

Next to the QR code, two Android phones can talk by sound with [Noctule](https://pub.dev/packages/noctule).

1. The organiser opens **Show the code** and switches on **Listen for “hi”**. The code stays visible, so both ways work at the same time.
2. The member taps **Say hi to check in** and holds the phone close to the organiser's phone.
3. The organiser's phone checks the signature and tells the server who it was. The server decides, as with the QR code.

- Hold the phones within about 20 cm. Thick cases, headphones and noise get in the way.
- It takes a few seconds for each person. For a crowd the QR code is faster.
- Both phones need internet and the permission for the microphone.
- iPhones show only the QR code. There is no Noctule for iPhone yet.

The secrets come from the API for one outing at a time and are never stored on the phone.

## Publish a version

GitHub: **Actions > Release > Run workflow**, and enter a version that is higher than the last one, such as `1.0.1`.
The workflow tests, signs and publishes the app. The website's download button then leads to it:
`https://github.com/aman0-007/sevalog_android/releases/latest/download/SevaLog.apk`

The repository must be public. Otherwise volunteers cannot download the file.

### Signing key

Once, before the first release:

```bash
bash scripts/create-signing-key.sh
```

It explains the two secrets to add on GitHub. **Keep the key and its password safe.** Android only installs an update that is
signed with the same key. If it is lost, every volunteer has to remove the app and install it again.

### iPhone

The code is ready for iPhone, but it has not been built or tried there. That needs a Mac with Xcode and an Apple developer account.

## Structure

```
lib/data/api.dart            all requests and the login
lib/data/session_store.dart  the login token, encrypted by the phone
lib/data/member_api.dart     what members ask the server
lib/data/admin_api.dart      what organisers ask the server
lib/data/sound.dart          what can get in the way of checking in by sound
lib/data/honours.dart        the badges and ranks: how they look and how they are earned
lib/data/rules.dart          checks of the forms, the same as on the server
lib/theme.dart               colours, letters, light and dark
lib/widgets/buddy.dart       the friends: drawn by code, so they can move
lib/widgets/hello.dart       two friends who say hi
lib/widgets/medal.dart       the badges, drawn by code
lib/widgets/common.dart      buttons, fields, cards: use these for new screens
lib/widgets/page.dart        pages that load something, lists, sheets, questions
lib/widgets/form.dart        forms that show what the server refuses at the right field
lib/screens/                 one file per screen, organisers in admin/
```

- The server decides. The app only hides what would be refused.
- White, black and grey first. Colour is for badges, the next step, and the friends. The friends appear where something begins, is empty or is won.
- With "reduce motion" switched on in the phone, nothing bounces.
- The application ID `tech.sai9.sevalog` identifies the app on every phone. Changing it creates a different app.
- The font is Familjen Grotesk. Its licence is in `assets/fonts`.
