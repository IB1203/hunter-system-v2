# Smartwatches and heart-rate sensors

> Optional. First run `dart run tool/enable_native_features.dart` (needs Flutter 3.32+), then do the steps below.

There are two ways a watch connects, and together they cover almost any watch.

## 1. Through your phone's health data (any watch)

Almost every watch syncs to Health Connect (Android) or Apple Health (iPhone):
Galaxy Watch, Pixel Watch, Wear OS watches, Fitbit, Garmin, Amazfit (Zepp),
Xiaomi / Mi Band (via Zepp Life), Apple Watch, Oura, Whoop and more. Where a
watch's own app does not write to Health Connect or Apple Health, turn that
option on in the watch's app.

With **Health sync** switched on in Profile, Hunter System reads:

- steps (paid as gold),
- last night's sleep, shown on Home. A short night nudges you to check in,
- your latest resting heart rate,

and writes your finished quests back as workouts. Follow `HEALTH_SETUP.md` for
the Android and iOS settings. For sleep and heart rate add these to
`AndroidManifest.xml` too:

```xml
<uses-permission android:name="android.permission.health.READ_SLEEP"/>
<uses-permission android:name="android.permission.health.READ_RESTING_HEART_RATE"/>
```

Data arrives when the watch syncs to the phone, so it can be a few minutes (or
until you open the watch app) behind.

## 2. Live heart rate over Bluetooth (watches and sensors that share it)

During a workout the app can show your heart rate and zone live, and save the
average and peak on the quest summary. It uses the standard Bluetooth "Heart
Rate" profile, which is supported by chest straps and arm bands (Polar, Wahoo,
Garmin HRM, Coospo, Scosche...) and by watches that have a heart-rate sharing
or broadcast mode.

Pair it in **Profile -> Watch and sensors -> Find a sensor**. Switch the watch
to heart-rate sharing first (the setting is called "broadcast heart rate", "HR
push", "share heart rate" or similar depending on the brand).

**Be aware:** some watches do not share live heart rate with other apps at all.
Apple Watch and most Samsung Galaxy Watches are examples. Use route 1 for those,
or add a cheap chest strap or arm band for live numbers. The app cannot run
*on* a watch; that needs a separate native watch app.

### Android

Add to `AndroidManifest.xml`, inside `<manifest>`:

```xml
<uses-permission android:name="android.permission.BLUETOOTH_SCAN"
    android:usesPermissionFlags="neverForLocation"/>
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT"/>
<uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30"/>
<uses-permission android:name="android.permission.BLUETOOTH_ADMIN" android:maxSdkVersion="30"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" android:maxSdkVersion="30"/>
```

### iOS

Add to `ios/Runner/Info.plist`:

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>Hunter System connects to your heart-rate sensor during workouts.</string>
```

### Heart-rate zones

Zones are shares of your maximum heart rate (set it, or estimate it from your
age, in Profile): under 60% easy, 60-70% light, 70-80% moderate, 80-90% hard,
90%+ peak. The 220-minus-age estimate is rough; use a tested value if you have
one. This is a training aid, not medical advice.

## Phone notifications on a watch

Quest reminders, emergency quests and boss warnings are normal phone
notifications (see `NOTIFICATIONS.md`), so a paired watch shows them
automatically.
