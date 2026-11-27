# Hunter System

## Quick start (3 commands)

You need Flutter 3.27 or newer (`flutter --version`). From this folder:

```bash
flutter create . --platforms=android,ios   # once: generates the android/ and ios/ folders
flutter pub get
dart run tool/apply_app_icon.dart          # installs the app icon (optional)
flutter run
```

That is all. The default build has no native plugins beyond `shared_preferences`,
so it needs no Android or iOS configuration. Phone notifications and Apple
Health / Health Connect sync are optional: when you want them run
`dart run tool/enable_native_features.dart` and follow `NOTIFICATIONS.md` and
`HEALTH_SETUP.md`. Until then the System inbox and in-app banners work as
normal, and the Profile switches explain that those two are not enabled.

If something fails, copy the first red error line and send it over.


A fitness RPG for Android and iOS, built with Flutter. Real training earns XP,
levels and hunter rank. The System hands you a daily quest sized to your time,
equipment and how you feel, guides you through it set by set, and pays you for
the work you actually do.

This is the playable core of the product described in the planning documents,
not all 60 modules. See "What is and isn't built" below.

## Run it

You need Flutter 3.32 or newer (`flutter --version`).

```
cd hunter_system
flutter create --platforms=android,ios --project-name hunter_system --org com.example .
flutter pub get
flutter run
```

The `flutter create` line generates the `android/` and `ios/` folders for your
machine. It leaves `lib/`, `pubspec.yaml` and the assets alone. If it adds a
`test/widget_test.dart`, delete that file (it refers to a template app that
doesn't exist here). Change `com.example` to your own identifier before you
publish. Building for iOS needs a Mac with Xcode.

Run the tests with `flutter test`.

## What is and isn't built

Built and working together:

| Area | What you get |
| --- | --- |
| Awakening | Boot sequence, five-question assessment, "player awakened" reveal |
| Status | Rank emblem, level, XP bar, streak, last-7-days figures, System messages |
| Daily quests | Generated from experience, goal, equipment, time, flagged body areas, check-in and recent training load, with a plain-language "why this quest" |
| Readiness | Energy, soreness and sleep check-in; low readiness or 3 training days in a row schedules recovery; reporting pain forces gentle movement and protects the streak |
| Workout | Set-by-set guide, rep counter, hold and rest timers, how-to sheet, replace with a reason, skip, finish early, progress saved after every set |
| Rewards | XP proportional to work done, streak bonus, levels with carry-over, ranks E to S, 26 achievements with earnable titles, personal bests, attribute points |
| Missed days | One missed day puts the streak at risk and a comeback quest saves it; longer breaks reset the streak only. See "Penalties" below: a missed quest can now cost a little XP and a curse, but never a level |
| Bonus quests | Request by time and focus, half XP, two a day |
| Library | 267 exercises written for this app (149 need no equipment; gym equipment covers barbell, dumbbell, kettlebell, cables, machines, treadmill, bands, bench and pull-up bar), each with a live animated demonstration, with search, filters, steps, cues and alternatives |
| Emergency quests | Surprise 5-minute quests that open on some evenings and expire after 3 hours: 1.5x XP plus bonus gold, 10 XP lost if ignored |
| Penalty quests | Short, low-impact quests issued after a missed day that lift the curse |
| Weekly boss | A boss with HP; every quest you finish deals its XP as damage; defeat it for XP, gold and a Streak Shield |
| Gates | 23 ready-made workouts (home, plus gym gates that unlock with the equipment you pick) (HIIT, floor core, glutes, bodyweight total, stretching, dumbbells, wind-down) that unlock after the daily quest |
| Gold and Armory | Gold from quests; spend it on Streak Shields and XP boosts |
| System inbox | Every quest, penalty, reward and boss event is logged, with slide-in banners for urgent ones |
| Health sync | Optional: saves finished quests to Apple Health / Health Connect as workouts and reads steps (1 gold per 1,000, max 10 a day). See HEALTH_SETUP.md |
| Equipment checklist | Starting any quest opens a "Before you start" popup: tick the equipment you have today, see which exercises use it, and flip quick settings (vibration, animations, show this popup). New gear refreshes an untouched daily quest and unlocks more exercises; unticking gear swaps exercises that need it. Turn the popup off in Profile |
| Smartwatch support | Works with any watch that syncs to Apple Health or Health Connect (steps, sleep, resting heart rate, workouts written back), plus live Bluetooth heart rate with zones from straps and watches that share heart rate. Home shows last night's sleep and nudges a check-in after a short night. See WATCH_SETUP.md |
| Lift logging | Weighted exercises (barbell, dumbbell, kettlebell, cables, machines) get a weight stepper in the workout. Sets are saved, the next weight is suggested when you hit every rep, and new personal records are flagged. kg or lb |
| History | Calendar heatmap of the last 16 weeks, this week vs last week, per-lift charts and body measurements (History on Home) |
| My routines | Build your own workouts (exercises, sets, reps) and run them like gates |
| Plans | Multi-week plans (Push-up 20, Plank to 2 minutes, Squat builder, Walk to jog, 30-day core). The next session unlocks as you finish |
| Skills | One skill point per level for permanent bonuses: XP, gold, shields, smaller penalties, boss damage, step gold |
| Water | Daily water tracker with a gold reward for reaching your goal |
| Accessibility | Text size (90 to 150 percent), high-contrast panels, sound cues, a first-run guide you can replay |
| Backup | Copy your whole save as one text code and restore it on another phone or after reinstalling (Profile -> Backup). The code is checksummed so a damaged copy is refused instead of wiping your progress |
| Notifications | Phone notifications for the daily reminder, streak at risk, emergency quests, boss escape, penalties and comebacks. See NOTIFICATIONS.md |
| Performance | The glass panels use a translucent fill with no live blur, tabs are built only when first opened, saves are batched, exercise thumbnails are still images and only the detail and workout screens animate the figure. The moving background is off by default (Profile -> Comfort). If a very old phone still feels slow, also turn off "Reward animations" |
| Glass look | Frosted-glass panels, buttons, chips, tags and nav bar over a warm brown, amber and peach backdrop of soft, slowly drifting light, with cream and peach tiles, pill tabs, orange switches and a floating glass nav pill. Each panel blurs what is behind it and has a light-catching edge. Turning off animations (or the phone's reduce-motion) also turns off the live blur, which helps older phones |
| App icon | A frosted-glass hexagon with a glowing double chevron on warm amber, in every Android (including adaptive) and iOS size. Install with `dart run tool/apply_app_icon.dart` |
| Motion | Animated aurora background, staggered entrances, count-ups, glowing emblem, page transitions, ring timers, celebration sparks. All off with one switch or the phone's reduce-motion setting |
| Profile | Edit training profile (rebuilds today's quest), emblem style, animation and vibration switches, delete all data |

Not built yet: accounts and cloud sync, the Spring Boot backend, step/GPS tracking and wearables, weight logging for gym lifts,
dungeon floors, skill tree, world map, companions, storyline,
nutrition, sleep, habits, social features, voice, camera form analysis, and the
AI coach. The app is fully offline: all data lives on the device.

## How the code is organised

```
lib/
  core/        game_rules.dart (every balance number), theme, shared widgets
  domain/      pure Dart, no Flutter imports
    models.dart            player, quest, readiness, save format
    exercise_catalog.dart  the exercise library
    quest_generator.dart   fitness logic: what to do today
    engine.dart            reward logic: XP, levels, streaks, achievements
  state/       app_controller.dart (Riverpod notifier + save store)
  features/    onboarding, home, quests, workout, library, progress, profile
test/          game_logic_test.dart (26 tests on the domain layer)
```

Two rules from the planning documents are enforced by this structure:

- **Fitness decisions and rewards are separate.** `quest_generator.dart`
  decides what is suitable; `engine.dart` decides what it is worth. The reward
  side cannot override a recovery day or a flagged body area.
- **Nothing is hardcoded in screens.** To rebalance the game, edit
  `core/game_rules.dart`. When a backend exists, that file is the one to
  replace with remote config.

Saving goes through the small `SaveStore` interface in `app_controller.dart`,
so a database or synced store can replace `shared_preferences` later without
touching the screens.

## Things to know before releasing

- The exercise difficulty and "loads this body area" labels are my training
  filters, not medical clearance. Have a qualified coach review the library
  and progression numbers.
- The exercise datasets named in the planning notes (Kinetic, RepDB,
  OpenExerciseDB) are not bundled. Check that each exists and read its licence
  yourself before importing; map records onto the `Exercise` class.
- The screen can dim during long holds. Adding the `wakelock_plus` package and
  enabling it in `WorkoutScreen` fixes that.
- Rajdhani is bundled under the SIL Open Font License (`assets/fonts/OFL.txt`).
- All names, art and copy are original. Keep it that way: don't add characters
  or assets from Solo Leveling.


## Penalties

The first version never took anything away. This one adds consequences, with
limits so it stays safe and fair:

- Ending a day with the daily quest untouched costs 20 XP (never below zero
  and never a level) and curses you: quest XP is cut by 25%.
- A short **penalty quest** appears the next day. Finish every set and the
  curse lifts. It pays no XP.
- **Streak Shields** absorb a penalty completely. You earn one every 7 streak
  days and from bosses, or buy them in the Armory.
- No penalty on recovery days, when you report pain (pending penalty and
  emergency quests are removed), for bonus quests and gates, or in your first
  3 days.
- An emergency quest you ignore costs 10 XP and no curse.

Every number is in `lib/core/game_rules.dart`.

## Exercise animations

The demonstrations are drawn live with a `CustomPainter`, so there are no video
or image files. Poses are written in `tools/poses.py` using simple forward and
inverse kinematics, then `python3 tools/gen_dart.py` regenerates
`lib/core/exercise_poses.dart`. `lib/core/exercise_figure.dart` maps every
exercise to an animation and plays it. They are stylised stick figures; to
upgrade to Lottie or Rive later, replace `ExerciseFigure` and keep the same
call sites.

## Adding exercises

Gym and extra-equipment exercises live in `tools/gym_spec.py` (one line each). Add a line, then run `python3 tools/gen_gym.py` to regenerate `lib/domain/exercise_catalog_gym.dart` and the animation map. Use an existing animation name from `tools/poses.py`, or draw a new one there and run `python3 tools/gen_dart.py`.

## Not included (needs more than this app can do alone)

- **Cloud sync and friends / co-op raids:** needs a backend (Firebase, Supabase or your own server) and sign-in.
- **Camera rep counting:** needs a camera and pose-detection plugin, which is native code.
- **An app that runs on the watch itself (Wear OS / watchOS) and a home-screen widget:** native code. Watches connect through health data and Bluetooth heart rate instead.
- **Spoken coaching:** needs a text-to-speech plugin. Sound cues use the built-in system click instead.
- **Real exercise videos and extra languages:** need video assets and translations.
