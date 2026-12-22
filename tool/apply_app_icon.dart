// Installs the Hunter System app icon into the Android and iOS projects.
//
//   flutter create . --platforms=android,ios     (once, if you have not yet)
//   dart run tool/apply_app_icon.dart
//
// It only copies the ready-made files from app_icon/ over the default Flutter
// icons. Run it again any time after regenerating the icons with
// `python3 tools/make_icon.py`.
import 'dart:io';

void copyTree(Directory from, Directory to) {
  to.createSync(recursive: true);
  for (final entity in from.listSync(recursive: true)) {
    if (entity is! File) continue;
    final rel = entity.path.substring(from.path.length + 1);
    final target = File('${to.path}${Platform.pathSeparator}$rel');
    target.parent.createSync(recursive: true);
    entity.copySync(target.path);
  }
}

void main() {
  final root = Directory.current.path;
  final sep = Platform.pathSeparator;
  final source = Directory('$root${sep}app_icon');
  if (!source.existsSync()) {
    stderr.writeln('Run this from the project folder (the one with app_icon/).');
    exit(1);
  }

  var did = false;
  final android = Directory('$root${sep}android${sep}app${sep}src${sep}main${sep}res');
  if (android.existsSync()) {
    copyTree(Directory('${source.path}${sep}android${sep}res'), android);
    stdout.writeln('Android icon installed.');
    did = true;
  }
  final ios = Directory('$root${sep}ios${sep}Runner${sep}Assets.xcassets${sep}AppIcon.appiconset');
  if (ios.existsSync()) {
    // Only the PNGs: Flutter's own Contents.json already names these files.
    for (final f in Directory('${source.path}${sep}ios${sep}AppIcon.appiconset').listSync()) {
      if (f is File && f.path.endsWith('.png')) {
        f.copySync('${ios.path}$sep${f.uri.pathSegments.last}');
      }
    }
    stdout.writeln('iOS icon installed.');
    did = true;
  }
  if (!did) {
    stderr.writeln('No android/ or ios/ folder found. Run '
        '"flutter create . --platforms=android,ios" first.');
    exit(1);
  }
  stdout.writeln('Done. Uninstall the old app and run again to see the new icon.');
}
