import 'models.dart';

/// Where an exercise works, for filtering the library.
enum BodyPart {
  abs('Abs'),
  obliques('Obliques / waist'),
  chest('Chest'),
  back('Back'),
  shoulders('Shoulders'),
  arms('Arms'),
  glutes('Glutes'),
  legs('Legs'),
  fullBody('Full body'),
  cardio('Cardio');

  const BodyPart(this.label);
  final String label;
}

/// Works out the body parts for an exercise from its muscle list, so every
/// exercise can be filtered without tagging each one by hand.
class BodyParts {
  const BodyParts._();

  static final Map<String, Set<BodyPart>> _cache = {};

  static Set<BodyPart> of(Exercise e) => _cache.putIfAbsent(e.id, () => _compute(e));

  static bool _has(String m, List<String> words) => words.any(m.contains);

  static Set<BodyPart> _compute(Exercise e) {
    final m = e.muscles.toLowerCase();
    final out = <BodyPart>{};
    if (_has(m, ['abs', 'abdominal', 'core']) || e.pattern == MovementPattern.core) {
      out.add(BodyPart.abs);
    }
    if (_has(m, ['oblique', 'waist', 'sides'])) out.add(BodyPart.obliques);
    if (_has(m, ['chest', 'pec'])) out.add(BodyPart.chest);
    if (_has(m, ['back', 'lats'])) out.add(BodyPart.back);
    if (_has(m, ['shoulder', 'delt', 'traps'])) out.add(BodyPart.shoulders);
    if (_has(m, ['bicep', 'tricep', 'forearm', 'arms', 'grip'])) out.add(BodyPart.arms);
    if (m.contains('glute')) out.add(BodyPart.glutes);
    if (_has(m, ['quad', 'hamstring', 'calves', 'calf', 'thigh', 'legs', 'hips', 'ankle'])) {
      out.add(BodyPart.legs);
    }
    if (_has(m, ['full body', 'whole'])) out.add(BodyPart.fullBody);
    if (e.category == ExerciseCategory.cardio || m.contains('heart')) out.add(BodyPart.cardio);

    if (out.isEmpty) {
      switch (e.pattern) {
        case MovementPattern.squat:
        case MovementPattern.lunge:
        case MovementPattern.hinge:
          out.add(BodyPart.legs);
        case MovementPattern.horizontalPush:
          out.add(BodyPart.chest);
        case MovementPattern.verticalPush:
          out.add(BodyPart.shoulders);
        case MovementPattern.horizontalPull:
        case MovementPattern.verticalPull:
          out.add(BodyPart.back);
        default:
          out.add(BodyPart.fullBody);
      }
    }
    return out;
  }

  /// The "belly fat and abs" goal: ab and waist work plus cardio and
  /// full-body conditioning that burns calories.
  static bool isAbsOrFatBurn(Exercise e) {
    final parts = of(e);
    return parts.contains(BodyPart.abs) ||
        parts.contains(BodyPart.obliques) ||
        parts.contains(BodyPart.cardio);
  }
}
