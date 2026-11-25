# Phone notifications

> Optional. First run `dart run tool/enable_native_features.dart` (needs Flutter 3.32+), then do the steps below.


The app uses `flutter_local_notifications`. What to send is decided by
`lib/domain/notification_planner.dart` (pure Dart, covered by tests); the
phone side is `lib/state/notification_service.dart`. The whole schedule for
the next 7 days is rebuilt about 2 seconds after any change, so finishing a
quest removes that day's reminders.

Notifications are local: nothing is sent from a server. After `flutter create`,
do this once.

## Android

1. `android/app/src/main/AndroidManifest.xml`, inside `<manifest>`:

```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```

2. Inside `<application>`:

```xml
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
  <intent-filter>
    <action android:name="android.intent.action.BOOT_COMPLETED"/>
    <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
    <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
    <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
  </intent-filter>
</receiver>
```

3. Follow the plugin's current Android setup notes for core library
   desugaring and `compileSdk`:
   https://pub.dev/packages/flutter_local_notifications

Alerts are scheduled as inexact, so they can arrive a few minutes late and no
exact-alarm permission is needed.

## iOS

No manifest changes. The first time the player switches alerts on (Profile ->
System notifications) iOS shows its permission prompt. Add to
`ios/Runner/AppDelegate.swift`, inside `didFinishLaunchingWithOptions`, before
`return`:

```swift
if #available(iOS 10.0, *) {
  UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
}
```

## Testing

Profile -> System notifications -> "Send a test alert" shows one immediately.
To check scheduling, set the daily reminder a couple of minutes ahead and
background the app.

## Limits

- The emergency quest itself is created when the app next opens after its
  time; the notification tells the player it is waiting. It always has a
  3-hour window from the planned time.
- Turning alerts off in Profile cancels everything. Turning them off in phone
  settings is respected by the OS.
