# Taskly — task manager

<img src="docs/flyer.png" alt="taskly flyer" width="420">

**[Download the Android APK](https://github.com/kwyankson10-crypto/taskly/releases/latest)**

A Flutter (Material 3) task manager with an indigo/violet identity.

## Features
- Add, edit and delete tasks (swipe left to delete, with **Undo**)
- Priority (Low / Medium / High) and optional deadline (date picker)
- Tap the circle to mark complete; overdue tasks are flagged in red
- Filters: All / Active / Done; smart sort (open → priority → deadline)
- Animated progress ring with completion summary
- Data persists locally with `shared_preferences`

## Run
```
flutter pub get
flutter run            # on an Android emulator or device
flutter test
flutter build apk --release
```
