# Health sync (Apple Health and Health Connect)

> Optional. First run `dart run tool/enable_native_features.dart` (needs Flutter 3.32+), then do the steps below.


What it does, only when the player switches it on in Profile -> Health sync:

- Every finished quest is saved to the phone's health data as a workout
  (strength, interval or "other", with the planned time scaled by how much was
  done). No calories are guessed.
- Steps since midnight are read and paid as gold: 1 per 1,000 steps, up to 10 a
  day, never taken back. Steps are shown on Home.

Nothing is sent to a server. Code: `lib/state/health_service.dart` (phone side)
and `Engine.claimStepGold` in `lib/domain/engine.dart` (rules, covered by tests).
It uses the `health` package (carp.dk).

## Android (Health Connect)

Needs Android 8 (API 26) or newer and the Health Connect app (built into
Android 14+; a Play Store install on older versions. The switch offers to open
the store page).

1. `android/app/src/main/AndroidManifest.xml`, inside `<manifest>`:

```xml
<uses-permission android:name="android.permission.health.READ_STEPS"/>
<uses-permission android:name="android.permission.health.READ_EXERCISE"/>
<uses-permission android:name="android.permission.health.WRITE_EXERCISE"/>

<queries>
  <package android:name="com.google.android.apps.healthdata"/>
  <intent>
    <action android:name="androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE"/>
  </intent>
</queries>
```

2. Inside `<application>`: add an alias so Health Connect can link to your
   privacy policy (required to pass Play review for health permissions):

```xml
<activity-alias
    android:name="ViewPermissionUsageActivity"
    android:exported="true"
    android:targetActivity=".MainActivity"
    android:permission="android.permission.START_VIEW_PERMISSION_USAGE">
  <intent-filter>
    <action android:name="android.intent.action.VIEW_PERMISSION_USAGE"/>
    <category android:name="android.intent.category.HEALTH_PERMISSIONS"/>
  </intent-filter>
</activity-alias>
```

3. Inside your `MainActivity` `<activity>`:

```xml
<intent-filter>
  <action android:name="androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE"/>
</intent-filter>
```

4. `MainActivity.kt` must extend `FlutterFragmentActivity`:

```kotlin
import io.flutter.embedding.android.FlutterFragmentActivity
class MainActivity : FlutterFragmentActivity()
```

5. `android/app/build.gradle`: `minSdkVersion 26` (or higher).

If step counts come back empty on a real device, add
`<uses-permission android:name="android.permission.ACTIVITY_RECOGNITION"/>`
and request it at runtime (the `permission_handler` package); the plugin's
README lists it for step data.

## iOS (Apple Health)

Needs iOS 15 or newer.

1. `ios/Runner/Info.plist`:

```xml
<key>NSHealthShareUsageDescription</key>
<string>Hunter System reads your steps to reward you with gold.</string>
<key>NSHealthUpdateUsageDescription</key>
<string>Hunter System saves your finished quests as workouts.</string>
```

2. Xcode -> Runner target -> Signing & Capabilities -> + Capability -> HealthKit.

3. The phone must be unlocked when data is read, otherwise iOS refuses.
   Apple also hides whether read access was granted, so a denied permission
   simply shows 0 steps.

## Notes

- Health Connect only returns the last 30 days by default. The app only reads
  today's steps, so that does not matter.
- Manually typed steps are counted too; the app does not try to detect them.
- Turning the switch off stops reading and writing. Existing data in the
  health app is not deleted; remove it there if you want.
- Step gold is a small bonus, not a way to farm: the daily cap is in
  `lib/core/game_rules.dart`.
