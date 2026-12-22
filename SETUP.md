# Setup

## Android (ready to run)

The `android/` folder is already configured: notification, Health Connect,
Bluetooth and activity-recognition permissions, the Health Connect activity
and queries, the boot receivers, Android 8+ (API 26), Android SDK 37, core
library desugaring and `FlutterFragmentActivity`. Nothing to add.

```
flutter pub get
flutter run
```

The first build downloads Gradle and Android SDK 37 and can take several
minutes. Accept the Android licences if asked: `flutter doctor --android-licenses`.

The Android project was generated for the newest stable Flutter (3.50: Gradle
9.5, Android Gradle Plugin 9.3.1, Kotlin 2.4.20). If your Flutter is much older
and Gradle complains about those versions, run `flutter upgrade`.

### First run

- Profile -> **Health sync**: allow Health Connect. Android 14+ has it built in;
  on older Android the switch opens its Play Store page.
- Profile -> **System notifications**: allow notifications when asked. On
  Xiaomi, Oppo, Vivo and similar phones also allow *autostart* and set battery
  to *No restrictions* for this app, or the system may delay reminders.
- Profile -> **Watch and sensors**: pair a Bluetooth heart-rate sensor.

### Smartwatches

Any watch works through the phone's health data: it must sync to Health Connect
(Android) or Apple Health. Galaxy Watch, Pixel Watch, Wear OS, Fitbit, Garmin,
Amazfit, Xiaomi / Mi Band, Apple Watch, Oura and Whoop all can. Turn that option
on in the watch's own app. Steps, last night's sleep and resting heart rate then
show up in Hunter System, and finished quests are saved back as workouts.

Live heart rate during a workout needs a watch that shares heart rate over
Bluetooth (its setting is called "broadcast heart rate", "HR push" or "share
heart rate") or a chest strap / arm band. Apple Watch and most Galaxy Watches do
not share live heart rate with other apps; use the health-data route for those.

## iPhone

There is no `ios/` folder (building for iPhone needs a Mac). On a Mac:

```
flutter create --platforms=ios .
```

then add to `ios/Runner/Info.plist`:

```xml
<key>NSHealthShareUsageDescription</key>
<string>Hunter System reads your steps, sleep and resting heart rate.</string>
<key>NSHealthUpdateUsageDescription</key>
<string>Hunter System saves your finished quests as workouts.</string>
<key>NSBluetoothAlwaysUsageDescription</key>
<string>Hunter System connects to your heart-rate sensor during workouts.</string>
```

and in Xcode (Runner target -> Signing & Capabilities) add the **HealthKit**
capability. Then `dart run tool/apply_app_icon.dart` installs the icon.

## Heart-rate zones

Zones are shares of your maximum heart rate (Profile): under 60% easy, 60-70%
light, 70-80% moderate, 80-90% hard, 90%+ peak. The 220-minus-age estimate is
rough. This is a training aid, not medical advice.
