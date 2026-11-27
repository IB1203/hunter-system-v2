// Turns on phone notifications, Apple Health / Health Connect sync (including
// watch sleep and resting heart rate) and live Bluetooth heart rate.
//
//   dart run tool/enable_native_features.dart
//
// The default build runs on any Flutter install with no native setup. This
// script swaps in the real plugin code and adds the plugins. It needs
// Flutter 3.32 or newer. Then follow NOTIFICATIONS.md and HEALTH_SETUP.md for
// the one-time Android and iOS settings.
import 'dart:io';

Future<void> main() async {
  final root = Directory.current;
  if (!File('${root.path}/pubspec.yaml').existsSync() ||
      !Directory('${root.path}/optional_plugins').existsSync()) {
    stderr.writeln('Run this from the project folder (the one with pubspec.yaml).');
    exit(1);
  }

  Future<void> run(List<String> args) async {
    stdout.writeln('> flutter ${args.join(' ')}');
    final result = await Process.run('flutter', args,
        workingDirectory: root.path, runInShell: true);
    stdout.write(result.stdout);
    stderr.write(result.stderr);
    if (result.exitCode != 0) {
      stderr.writeln('Failed. Nothing was changed in lib/.');
      exit(result.exitCode);
    }
  }

  // Add the plugins first so a version problem stops us before any file moves.
  await run([
    'pub',
    'add',
    'flutter_local_notifications',
    'timezone',
    'health',
    'flutter_reactive_ble',
    'permission_handler',
  ]);

  for (final name in [
    'notification_service.dart',
    'health_service.dart',
    'heart_rate_service.dart',
  ]) {
    File('${root.path}/optional_plugins/$name')
        .copySync('${root.path}/lib/state/$name');
    stdout.writeln('Enabled lib/state/$name');
  }

  await run(['pub', 'get']);
  stdout.writeln('\nDone. Now apply the Android/iOS settings in '
      'NOTIFICATIONS.md, HEALTH_SETUP.md and WATCH_SETUP.md, then run the app.');
}
