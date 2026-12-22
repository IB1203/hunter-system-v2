import 'dart:convert';
import 'dart:io' show gzip;

import 'models.dart';

/// Turns the whole save into one short text code and back, so progress can be
/// kept in a note, an email or a message and restored on another phone.
///
/// Format: `HSBK1.<checksum>.<base64url of gzip of the save JSON>`. The
/// checksum catches a code that was cut off or edited while copying.
class Backup {
  const Backup._();

  static const String prefix = 'HSBK1';

  static String encode(AppState state) {
    final json = utf8.encode(jsonEncode(state.toJson()));
    final body = base64Url.encode(gzip.encode(json));
    return '$prefix.${stableHash(body).toRadixString(36)}.$body';
  }

  /// Returns the restored state, or throws a [FormatException] whose message
  /// is safe to show to the player.
  static AppState decode(String code) {
    // Copying often adds spaces, line breaks or quotes around the text.
    final clean = code.replaceAll(RegExp(r'\s+'), '').replaceAll('"', '');
    if (clean.isEmpty) throw const FormatException('Paste your backup code first.');
    final parts = clean.split('.');
    if (parts.length != 3 || parts[0] != prefix) {
      throw const FormatException('That is not a Hunter System backup code.');
    }
    final body = parts[2];
    if (stableHash(body).toRadixString(36) != parts[1]) {
      throw const FormatException(
        'The code looks damaged or cut off. Copy it again in full.',
      );
    }
    try {
      final bytes = gzip.decode(base64Url.decode(body));
      final map = jsonDecode(utf8.decode(bytes));
      if (map is! Map<String, dynamic>) throw const FormatException('bad');
      final state = AppState.fromJson(map);
      if (state.player == null) {
        throw const FormatException('That backup has no hunter in it.');
      }
      return state;
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('The backup could not be read.');
    }
  }
}
