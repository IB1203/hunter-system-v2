import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/models.dart';
import 'exercise_poses.dart';
import 'motion.dart';
import 'theme.dart';

/// Which animation shows an exercise. Anything not listed falls back to a
/// generic one for its movement pattern.
class ExerciseAnimations {
  const ExerciseAnimations._();

  static const Map<String, String> _byExercise = {
    'wall_push_up': 'wall_push_up', 'incline_push_up': 'incline_push_up',
    'knee_push_up': 'knee_push_up', 'push_up': 'push_up',
    'decline_push_up': 'decline_push_up', 'diamond_push_up': 'push_up',
    'db_floor_press': 'floor_press', 'db_bench_press': 'floor_press',
    'band_chest_press': 'band_press', 'pike_push_up': 'pike_push_up',
    'db_shoulder_press': 'press', 'band_overhead_press': 'press_band',
    'wall_slide': 'wall_slide', 'superman': 'superman', 'prone_y_raise': 'superman',
    'band_row': 'row_band', 'band_pull_apart': 'pull_apart', 'db_row': 'row',
    'db_bent_over_row': 'row', 'dead_hang': 'dead_hang',
    'band_lat_pulldown': 'band_pulldown', 'chin_up': 'pull_up', 'pull_up': 'pull_up',
    'chair_squat': 'chair_squat', 'bodyweight_squat': 'squat', 'wall_sit': 'wall_sit',
    'goblet_squat': 'squat_weighted', 'jump_squat': 'jump_squat', 'step_up': 'step_up',
    'reverse_lunge': 'lunge', 'split_squat': 'lunge', 'bulgarian_split_squat': 'lunge',
    'glute_bridge': 'glute_bridge', 'good_morning': 'hinge',
    'single_leg_bridge': 'single_leg_bridge', 'db_rdl': 'hinge_weighted',
    'dead_bug': 'dead_bug', 'bird_dog': 'bird_dog', 'knee_plank': 'knee_plank',
    'plank': 'plank', 'crunch': 'crunch', 'side_plank': 'plank',
    'bicycle_crunch': 'bicycle_crunch', 'mountain_climber': 'mountain_climber',
    'leg_raise': 'leg_raise', 'hollow_hold': 'hollow_hold', 'walk': 'walk',
    'march_in_place': 'march', 'step_jack': 'step_jack', 'shadow_boxing': 'shadow_box',
    'jumping_jack': 'jumping_jack', 'jog_in_place': 'jog', 'high_knees': 'high_knees',
    'burpee': 'burpee', 'cat_cow': 'cat_cow', 'childs_pose': 'childs_pose',
    'thoracic_rotation': 'thoracic_rotation', 'cobra': 'cobra',
    'shoulder_stretch': 'shoulder_stretch', 'chest_opener': 'chest_opener',
    'arm_circles': 'arm_circles', 'hip_flexor_stretch': 'hip_flexor',
    'hamstring_stretch': 'seated_fold', 'calf_stretch': 'calf_stretch',
    'ankle_circles': 'ankle_circles', 'worlds_greatest': 'worlds_greatest',
    'box_breathing': 'breath',
    // Home additions
    'sumo_squat': 'squat', 'squat_pulse': 'squat_pulse', 'deep_squat_hold': 'deep_squat',
    'forward_lunge': 'lunge', 'walking_lunge': 'lunge', 'jump_lunge': 'jump_lunge',
    'single_leg_rdl': 'single_leg_rdl', 'donkey_kick': 'donkey_kick',
    'calf_raise': 'calf_raise', 'tricep_dip': 'dip', 'inchworm': 'inchworm',
    'plank_shoulder_tap': 'shoulder_tap', 'flutter_kick': 'flutter_kick',
    'reverse_crunch': 'reverse_crunch', 'situp': 'situp', 'jump_rope_air': 'jump_rope',
    'butt_kicks': 'butt_kicks', 'tuck_jump': 'tuck_jump', 'neck_rolls': 'neck_roll',
    'quad_stretch': 'quad_stretch', 'triceps_stretch': 'triceps_stretch',
    'seated_forward_fold': 'seated_fold', 'db_curl': 'curl', 'db_lateral_raise': 'raise',
    'db_front_raise': 'raise', 'db_thruster': 'thruster', 'db_lunge': 'lunge_weighted',
    'band_curl': 'curl_band', 'belly_breathing': 'breath',
    // More no-equipment training
    'close_grip_push_up': 'push_up', 'wide_push_up': 'push_up', 'slow_push_up': 'push_up',
    'squat_pause': 'squat', 'split_squat_pulse': 'lunge',
    'single_leg_calf_raise': 'calf_raise', 'glute_bridge_hold': 'glute_bridge',
    'bridge_march': 'single_leg_bridge', 'hip_hinge_drill': 'hinge',
    'superman_hold': 'superman', 'swimmer': 'superman', 'forearm_plank': 'plank',
    'scissor_kick': 'flutter_kick', 'toe_touch_crunch': 'crunch', 'crunch_hold': 'crunch',
    'leg_lowering': 'leg_raise', 'hollow_rock': 'hollow_hold',
    'cross_body_climber': 'mountain_climber', 'bird_dog_hold': 'bird_dog',
    'seal_jacks': 'jumping_jack', 'fast_feet': 'jog', 'sprint_in_place': 'high_knees',
    'squat_thrust': 'burpee', 'overhead_reach': 'reach', 'standing_forward_fold': 'fold',
    'low_lunge_stretch': 'hip_flexor', 'thread_the_needle': 'thoracic_rotation',
    'sphinx_pose': 'cobra', 'neck_side_stretch': 'neck_roll', 'ankle_rocks': 'calf_stretch',
    'slow_breathing_478': 'breath',
    // Third batch
    'sit_to_stand': 'chair_squat', 'single_leg_bridge_hold': 'single_leg_bridge',
    'plank_walkout': 'inchworm', 'plank_knee_drive': 'mountain_climber',
    'reverse_snow_angel': 'superman', 'half_jack': 'step_jack',
    'high_plank_hold': 'plank', 'lunge_hold': 'lunge', 'jab_cross': 'shadow_box',
    'uppercut_combo': 'shadow_box', 'boxer_shuffle': 'shadow_box',
    'standing_knee_strike': 'high_knees', 'step_touch': 'march',
    'hamstring_scoop': 'fold', 'doorway_chest_stretch': 'chest_opener',
    'shoulder_rolls': 'arm_circles', 'lunge_with_reach': 'hip_flexor',
    'walking_knee_hug': 'march',
    // Fourth batch
    'slow_step_down': 'step_up', 'tempo_squat': 'squat', 'narrow_squat': 'squat',
    'single_leg_sit_to_stand': 'chair_squat', 'glute_bridge_pulse': 'glute_bridge',
    'pause_push_up': 'push_up', 'staggered_push_up': 'push_up',
    'incline_close_push_up': 'incline_push_up', 'knee_close_push_up': 'knee_push_up',
    'slow_dead_bug': 'dead_bug', 'leg_raise_hold': 'leg_raise',
    'bird_dog_crunch': 'bird_dog', 'slow_climbers': 'mountain_climber',
    'speed_jacks': 'jumping_jack', 'boxing_rounds': 'shadow_box',
    'chin_tucks': 'neck_roll', 'brisk_walk': 'walk', 'cooldown_walk': 'walk',
    // Gym and extra equipment
    'barbell_back_squat': 'barbell_squat',
    'barbell_front_squat': 'barbell_squat',
    'barbell_deadlift': 'hinge_weighted',
    'barbell_romanian_deadlift': 'hinge_weighted',
    'barbell_bench_press': 'bench_press',
    'barbell_incline_press': 'bench_press',
    'barbell_floor_press': 'floor_press',
    'barbell_overhead_press': 'press',
    'barbell_bent_over_row': 'row',
    'barbell_hip_thrust': 'glute_bridge',
    'barbell_curl': 'curl',
    'barbell_lunge': 'lunge_weighted',
    'barbell_good_morning': 'hinge_weighted',
    'barbell_upright_row': 'raise',
    'barbell_split_squat': 'lunge_weighted',
    'db_hammer_curl': 'curl',
    'db_overhead_tricep_extension': 'press',
    'db_incline_press': 'bench_press',
    'db_chest_fly': 'floor_press',
    'db_arnold_press': 'press',
    'db_reverse_fly': 'pull_apart',
    'db_step_up': 'step_up',
    'db_sumo_squat': 'squat_weighted',
    'db_calf_raise': 'calf_raise',
    'db_glute_bridge': 'glute_bridge',
    'db_single_arm_row': 'row',
    'db_farmer_carry': 'walk_weighted',
    'db_pullover': 'floor_press',
    'db_deadlift': 'hinge_weighted',
    'db_skull_crusher': 'floor_press',
    'kb_swing': 'kb_swing',
    'kb_goblet_squat': 'squat_weighted',
    'kb_deadlift': 'hinge_weighted',
    'kb_clean_press': 'press',
    'kb_row': 'row',
    'kb_farmer_walk': 'walk_weighted',
    'kb_halo': 'arm_circles',
    'kb_sumo_deadlift': 'hinge_weighted',
    'kb_lunge': 'lunge_weighted',
    'kb_thruster': 'thruster',
    'cable_row': 'row_band',
    'lat_pulldown': 'band_pulldown',
    'cable_triceps_pushdown': 'pushdown',
    'cable_face_pull': 'pull_apart',
    'cable_chest_fly': 'band_press',
    'cable_biceps_curl': 'curl_band',
    'cable_lateral_raise': 'raise',
    'cable_overhead_extension': 'pushdown',
    'cable_pull_through': 'hinge',
    'cable_straight_arm_pulldown': 'band_pulldown',
    'cable_crunch': 'crunch',
    'leg_press': 'leg_press',
    'leg_extension': 'leg_extension',
    'leg_curl': 'leg_curl',
    'machine_chest_press': 'band_press',
    'machine_shoulder_press': 'press',
    'machine_row': 'row_band',
    'machine_lat_pulldown': 'band_pulldown',
    'pec_deck': 'band_press',
    'machine_calf_raise': 'calf_raise',
    'smith_machine_squat': 'squat_weighted',
    'hack_squat': 'squat_weighted',
    'assisted_pull_up': 'pull_up',
    'machine_ab_crunch': 'crunch',
    'machine_back_extension': 'superman',
    'machine_glute_kickback': 'donkey_kick',
    'machine_triceps_dip': 'dip',
    'machine_biceps_curl': 'curl',
    'treadmill_run': 'jog',
    'treadmill_walk': 'walk',
    'treadmill_incline_walk': 'walk',
    'treadmill_intervals': 'jog',
    'treadmill_sprints': 'high_knees',
    'scapular_pull_up': 'dead_hang',
    'wide_grip_pull_up': 'pull_up',
    'negative_pull_up': 'pull_up',
    'band_squat': 'squat',
    'band_glute_bridge': 'glute_bridge',
    'band_lateral_walk': 'walk',
    'band_triceps_pushdown': 'pushdown',
    'band_face_pull': 'pull_apart',
    'band_good_morning': 'hinge',
    'band_deadlift': 'hinge',
    'band_hammer_curl': 'curl_band',
    'band_front_raise': 'raise',
    'band_overhead_extension': 'pushdown',
    'band_pull_through': 'hinge',
    'bench_hip_thrust': 'glute_bridge',
    'bench_elevated_dip': 'dip',
    'bench_box_squat': 'chair_squat',
    'pogo_jumps': 'jump_rope',
    'lateral_shuffle': 'shadow_box',
    'prone_t_raise': 'superman',
    'prone_w_raise': 'superman',
    'plank_up_down': 'plank',
    'wide_squat_pulse': 'squat_pulse',
    'knee_to_chest_crunch': 'reverse_crunch',
    'straight_leg_raise': 'leg_raise',
    'slow_wall_push_up': 'wall_push_up',
    'power_skips': 'high_knees',
    'kb_goblet_pulse': 'squat_pulse',
    'db_renegade_row': 'plank',
    'db_goblet_squat_pause': 'squat_weighted',
    'cable_woodchop_low_high': 'press',
    // Abs, waist and fat burn
    'butterfly_situp': 'situp',
    'crunch_reach_ceiling': 'crunch',
    'long_arm_crunch': 'crunch',
    'decline_situp': 'situp',
    'weighted_crunch': 'crunch',
    'pulse_crunch': 'crunch',
    'crossover_crunch': 'crunch',
    'frog_crunch': 'crunch',
    'v_up': 'v_up',
    'half_v_up': 'v_up',
    'ceiling_punch_crunch': 'crunch',
    'mcgill_curl_up': 'crunch',
    'cross_leg_crunch': 'crunch',
    'rocking_crunch': 'situp',
    'dumbbell_crunch_press': 'crunch',
    'lying_hip_raise': 'reverse_crunch',
    'lying_knee_tuck': 'reverse_crunch',
    'lying_leg_march': 'flutter_kick',
    'double_leg_stretch': 'hollow_hold',
    'bench_leg_raise': 'leg_raise',
    'hanging_knee_raise': 'hanging_knee_raise',
    'hanging_leg_raise': 'hanging_leg_raise',
    'toes_to_bar': 'hanging_leg_raise',
    'reverse_crunch_hold': 'reverse_crunch',
    'scissor_cross': 'flutter_kick',
    'lying_windshield_wiper': 'leg_raise',
    'jackknife_situp': 'v_up',
    'leg_drop': 'leg_raise',
    'bench_knee_tuck': 'reverse_crunch',
    'leg_circles': 'leg_raise',
    'frog_leg_raise': 'leg_raise',
    'reverse_crunch_twist': 'reverse_crunch',
    'seated_knee_tuck': 'boat_hold',
    'russian_twist': 'russian_twist',
    'weighted_russian_twist': 'russian_twist',
    'heel_taps': 'crunch',
    'side_crunch': 'crunch',
    'standing_oblique_crunch': 'standing_knee_crunch',
    'standing_knee_to_elbow': 'standing_knee_crunch',
    'side_plank_hip_dip': 'plank',
    'side_plank_reach_through': 'plank',
    'side_plank_knee': 'knee_plank',
    'oblique_v_up': 'v_up',
    'bicycle_crunch_slow': 'bicycle_crunch',
    'plank_oblique_twist': 'plank',
    'dumbbell_side_bend': 'reach',
    'kettlebell_windmill': 'reach',
    'kettlebell_suitcase_carry': 'walk_weighted',
    'dumbbell_suitcase_carry': 'walk_weighted',
    'band_pallof_press': 'band_press',
    'plank_arm_reach': 'shoulder_tap',
    'plank_leg_lift': 'plank',
    'plank_hip_dips': 'plank',
    'plank_toe_taps': 'plank',
    'plank_saw': 'plank',
    'spiderman_plank': 'mountain_climber',
    'dead_bug_with_band': 'dead_bug',
    'boat_hold': 'boat_hold',
    'dumbbell_dead_bug': 'dead_bug',
    'weighted_plank': 'plank',
    'sprawl': 'burpee',
    'burpee_with_push_up': 'burpee',
    'burpee_tuck_jump': 'burpee',
    'mountain_climber_fast': 'mountain_climber',
    'star_jumps': 'jumping_jack',
    'tabata_squat_jumps': 'jump_squat',
    'tabata_burpees': 'burpee',
    'tabata_mountain_climbers': 'mountain_climber',
    'tabata_high_knees': 'high_knees',
    'tabata_jacks': 'jumping_jack',
    'shadow_boxing_hiit': 'shadow_box',
    'squat_reach': 'squat',
    'invisible_jump_rope_fast': 'jump_rope',
    'skip_rope_alt_foot': 'jump_rope',
    'boxer_skip': 'jump_rope',
    'march_and_punch': 'march',
    'knee_drive_punch': 'high_knees',
    'stair_climbing': 'step_up',
    'brisk_walking_intervals': 'walk',
    'power_walk_arms': 'walk',
    'lunge_knee_drive': 'lunge',
    'reverse_lunge_twist': 'lunge',
    'squat_twist': 'squat',
    'sumo_squat_jump': 'jump_squat',
    'split_jack': 'jumping_jack',
    'high_plank_march': 'mountain_climber',
    'standing_bicycle_crunch': 'standing_knee_crunch',
    'standing_cross_crunch': 'standing_knee_crunch',
    'standing_side_bend': 'reach',
    'overhead_side_bend': 'reach',
    'bodyweight_woodchop': 'reach',
    'torso_twist': 'reach',
    'standing_knee_tuck': 'standing_knee_crunch',
    'march_with_twist': 'march',
    'cable_pallof_press': 'band_press',
    'cable_woodchop_high_low': 'press',
    'abs_cobra_stretch': 'cobra',
    'seated_side_stretch': 'reach',
    'abdominal_bracing': 'breath',
    'stomach_vacuum': 'breath',
  };

  static const Map<MovementPattern, String> _byPattern = {
    MovementPattern.horizontalPush: 'push_up',
    MovementPattern.verticalPush: 'press',
    MovementPattern.horizontalPull: 'row',
    MovementPattern.verticalPull: 'pull_up',
    MovementPattern.squat: 'squat',
    MovementPattern.lunge: 'lunge',
    MovementPattern.hinge: 'hinge',
    MovementPattern.core: 'crunch',
    MovementPattern.cardio: 'jumping_jack',
    MovementPattern.walk: 'walk',
    MovementPattern.mobilityUpper: 'reach',
    MovementPattern.mobilityLower: 'fold',
    MovementPattern.mobilitySpine: 'cat_cow',
    MovementPattern.breath: 'breath',
  };

  static PoseAnim forExercise(Exercise e) {
    final id = _byExercise[e.id] ?? _byPattern[e.pattern] ?? 'reach';
    return PoseLibrary.byId(id) ?? PoseLibrary.byId('reach')!;
  }
}

/// An animated stick-figure demonstration of an exercise, drawn with a
/// painter so it needs no image or video files.
class ExerciseFigure extends StatefulWidget {
  const ExerciseFigure({
    super.key,
    required this.exercise,
    this.size = 180,
    this.color = Hx.mana,
    this.playing = true,
    this.speed = 1.0,
    this.framed = true,
  });

  final Exercise exercise;
  final double size;
  final Color color;
  final bool playing;

  /// 1.0 is the normal tempo. Use less than 1 to slow a hold or a rest.
  final double speed;

  /// Draw the cut-corner window and floor grid around the figure.
  final bool framed;

  @override
  State<ExerciseFigure> createState() => _ExerciseFigureState();
}

class _ExerciseFigureState extends State<ExerciseFigure>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late PoseAnim _anim;

  @override
  void initState() {
    super.initState();
    _anim = ExerciseAnimations.forExercise(widget.exercise);
    _c = AnimationController(vsync: this, duration: _duration());
  }

  Duration _duration() =>
      Duration(milliseconds: (_anim.ms / widget.speed).round().clamp(300, 20000));

  @override
  void didUpdateWidget(ExerciseFigure old) {
    super.didUpdateWidget(old);
    if (old.exercise.id != widget.exercise.id) {
      _anim = ExerciseAnimations.forExercise(widget.exercise);
      _c.duration = _duration();
      _c.value = 0;
    } else if (old.speed != widget.speed) {
      _c.duration = _duration();
    }
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  void _sync() {
    final go = widget.playing && MotionScope.of(context);
    if (go && !_c.isAnimating) {
      _c.repeat();
    } else if (!go && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = '${widget.exercise.name} demonstration';
    return Semantics(
      label: label,
      image: true,
      child: ExcludeSemantics(
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => CustomPaint(
                painter: _FigurePainter(
                  anim: _anim,
                  t: _c.value,
                  color: widget.color,
                  framed: widget.framed,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FigurePainter extends CustomPainter {
  _FigurePainter({
    required this.anim,
    required this.t,
    required this.color,
    required this.framed,
  });

  final PoseAnim anim;
  final double t;
  final Color color;
  final bool framed;

  /// Joint positions for loop position [t] (0..1): eased blend between the
  /// two surrounding keyframes, wrapping back to the first.
  List<double> _pose() {
    final frames = anim.frames;
    if (frames.length == 1) return frames.first;
    // Two-frame loops go there and back; longer ones cycle.
    final n = frames.length == 2 ? 2 : frames.length;
    final pos = t * n;
    final i = pos.floor() % n;
    final f = pos - pos.floor();
    final a = frames[frames.length == 2 ? (i == 0 ? 0 : 1) : i];
    final b = frames[frames.length == 2 ? (i == 0 ? 1 : 0) : (i + 1) % frames.length];
    final k = Curves.easeInOut.transform(f);
    return [for (var j = 0; j < 22; j++) a[j] + (b[j] - a[j]) * k];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    Offset pt(List<double> p, int i) => Offset(p[i * 2] * s, p[i * 2 + 1] * s);

    if (framed) {
      final rect = Offset.zero & size;
      final frame = Path()
        ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(size.width * 0.14)));
      canvas.drawPath(frame, Paint()..color = Colors.white.withValues(alpha: 0.07));
      canvas.save();
      canvas.clipPath(frame);
      // Floor grid in perspective.
      final grid = Paint()
        ..color = color.withValues(alpha: 0.10)
        ..strokeWidth = 1;
      final floorY = 90 * s;
      for (var i = -6; i <= 14; i++) {
        canvas.drawLine(Offset(50 * s + i * 8 * s * 0.4, floorY),
            Offset(50 * s + i * 8 * s * 1.6, size.height), grid);
      }
      for (var k = 1; k <= 3; k++) {
        final y = floorY + k * k * 1.1 * s;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      }
      canvas.restore();
      canvas.drawPath(
        frame,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Hx.glassEdge,
      );
      if (rect.isEmpty) return;
    }

    // Floor line.
    canvas.drawLine(
      Offset(6 * s, 90 * s),
      Offset(94 * s, 90 * s),
      Paint()
        ..color = color.withValues(alpha: 0.5)
        ..strokeWidth = 1.5 * s * 0.5,
    );

    if (anim.breath) {
      _paintBreath(canvas, size);
      return;
    }

    // Scenery (bars, walls, benches).
    final prop = Paint()
      ..color = Hx.gold.withValues(alpha: 0.85)
      ..strokeWidth = 1.6 * s
      ..strokeCap = StrokeCap.round;
    for (final l in anim.lines) {
      canvas.drawLine(Offset(l[0] * s, l[1] * s), Offset(l[2] * s, l[3] * s), prop);
    }

    final p = _pose();
    // A wider, faint stroke under the limbs reads as a glow without the cost
    // of a blur filter on every frame.
    final glow = Paint()
      ..color = color.withValues(alpha: 0.18)
      ..strokeWidth = 6.4 * s
      ..strokeCap = StrokeCap.round;
    Paint line(double w, double alpha) => Paint()
      ..color = color.withValues(alpha: alpha)
      ..strokeWidth = w * s
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    void seg(int a, int b, Paint paint) =>
        canvas.drawLine(pt(p, a), pt(p, b), paint);

    // Far limbs first, dimmer, for depth.
    final far = line(2.6, 0.45);
    seg(1, 7, far); seg(7, 8, far); seg(2, 9, far); seg(9, 10, far);

    if (anim.band) {
      canvas.drawLine(
        pt(p, 4), pt(p, 8),
        Paint()
          ..color = Hx.vital
          ..strokeWidth = 1.4 * s
          ..strokeCap = StrokeCap.round,
      );
    }

    // Glow under the body, then crisp limbs.
    seg(2, 1, glow); seg(1, 3, glow); seg(3, 4, glow); seg(2, 5, glow); seg(5, 6, glow);
    final body = line(3.0, 1);
    final torso = line(4.0, 1);
    seg(2, 1, torso);
    seg(1, 3, body); seg(3, 4, body); seg(2, 5, body); seg(5, 6, body);

    // Head.
    final head = pt(p, 0);
    canvas.drawCircle(head, 4.6 * s, Paint()..color = Hx.abyss);
    canvas.drawCircle(head, 4.6 * s, line(2.0, 1));

    // Joints.
    final dot = Paint()..color = Hx.text;
    for (final i in [3, 5]) {
      canvas.drawCircle(pt(p, i), 1.3 * s, dot);
    }

    if (anim.weights) {
      final w = Paint()..color = Hx.gold;
      for (final i in [4, 8]) {
        final c = pt(p, i);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: 7 * s, height: 3.4 * s),
            Radius.circular(1.2 * s),
          ),
          w,
        );
      }
    }
  }

  void _paintBreath(Canvas canvas, Size size) {
    // In 4s, out 4s: a ring that swells and settles.
    final k = (math.sin(t * 2 * math.pi - math.pi / 2) + 1) / 2;
    final c = Offset(size.width / 2, size.height * 0.46);
    final r = size.width * (0.14 + 0.20 * k);
    for (var i = 3; i >= 1; i--) {
      canvas.drawCircle(
        c,
        r + i * size.width * 0.05 * (0.5 + k),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Hx.vital.withValues(alpha: 0.12 * (4 - i)),
      );
    }
    canvas.drawCircle(
      c, r,
      Paint()
        ..shader = RadialGradient(
          colors: [Hx.vital.withValues(alpha: 0.55), Hx.vital.withValues(alpha: 0.12)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final tp = TextPainter(
      text: TextSpan(
        text: k > 0.5 ? 'Breathe out' : 'Breathe in',
        style: const TextStyle(
          fontFamily: Hx.display,
          fontWeight: FontWeight.w600,
          fontSize: 15,
          color: Hx.textDim,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(c.dx - tp.width / 2, size.height * 0.80));
  }

  @override
  bool shouldRepaint(_FigurePainter old) =>
      old.t != t || old.anim != anim || old.color != color;
}
