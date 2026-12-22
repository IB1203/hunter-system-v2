import 'models.dart';

/// A Gate: a ready-made home workout the player can enter after finishing
/// the daily quest. Targets are sized to the player by the quest generator,
/// and any exercise the player cannot do (equipment, flagged body area) is
/// swapped for the closest alternative.
class Program {
  const Program({
    required this.id,
    required this.name,
    required this.tagline,
    required this.focus,
    required this.exerciseIds,
    this.minLevel = 1,
    this.sets = 2,
    this.needs = const {},
    this.icon = 0,
  });

  final String id;
  final String name;
  final String tagline;
  final QuestFocus focus;

  /// Exercises in order. The first is the warm-up.
  final List<String> exerciseIds;
  final int minLevel;
  final int sets;

  /// Equipment the whole gate assumes.
  final Set<Equipment> needs;

  /// Index into the icon list used by the gates screen.
  final int icon;
}

class Programs {
  const Programs._();

  static const List<Program> all = [
    Program(
      id: 'desk_break',
      name: 'Desk Break',
      tagline: 'Five quiet minutes to undo a day of sitting.',
      focus: QuestFocus.mobility,
      sets: 1,
      icon: 0,
      exerciseIds: ['neck_rolls', 'arm_circles', 'triceps_stretch', 'calf_raise', 'hip_flexor_stretch'],
    ),
    Program(
      id: 'morning_flow',
      name: 'Dawn Flow',
      tagline: 'Wake the spine and hips before the day starts.',
      focus: QuestFocus.mobility,
      sets: 1,
      icon: 1,
      exerciseIds: ['cat_cow', 'worlds_greatest', 'thoracic_rotation', 'cobra', 'childs_pose'],
    ),
    Program(
      id: 'living_room_hiit',
      name: 'Living Room Raid',
      tagline: 'No equipment, no excuses. Heart-rate up.',
      focus: QuestFocus.cardio,
      minLevel: 3,
      icon: 2,
      exerciseIds: ['march_in_place', 'jumping_jack', 'bodyweight_squat', 'mountain_climber', 'butt_kicks', 'burpee'],
    ),
    Program(
      id: 'core_crucible',
      name: 'Core Crucible',
      tagline: 'A short, honest test of your middle.',
      focus: QuestFocus.fullBody,
      minLevel: 2,
      icon: 3,
      exerciseIds: ['march_in_place', 'plank', 'bicycle_crunch', 'dead_bug', 'flutter_kick', 'reverse_crunch'],
    ),
    Program(
      id: 'leg_gate',
      name: 'Iron Legs Gate',
      tagline: 'Squats, lunges and bridges for strong legs.',
      focus: QuestFocus.lower,
      minLevel: 2,
      sets: 3,
      icon: 4,
      exerciseIds: ['march_in_place', 'bodyweight_squat', 'forward_lunge', 'glute_bridge', 'calf_raise', 'wall_sit'],
    ),
    Program(
      id: 'push_gate',
      name: 'Pressing Gate',
      tagline: 'Chest, shoulders and triceps at home.',
      focus: QuestFocus.upper,
      minLevel: 4,
      icon: 5,
      exerciseIds: ['arm_circles', 'push_up', 'pike_push_up', 'tricep_dip', 'plank_shoulder_tap', 'chest_opener'],
    ),
    Program(
      id: 'dumbbell_gate',
      name: 'Iron Dumbbell Gate',
      tagline: 'Full-body work with a pair of dumbbells.',
      focus: QuestFocus.fullBody,
      minLevel: 5,
      needs: {Equipment.dumbbells},
      icon: 6,
      exerciseIds: ['march_in_place', 'db_thruster', 'db_bent_over_row', 'db_lunge', 'db_curl', 'db_lateral_raise'],
    ),
    Program(
      id: 'no_gear_full_body',
      name: 'Bodyweight Total',
      tagline: 'Legs, push, core and glutes. Nothing but the floor.',
      focus: QuestFocus.fullBody,
      minLevel: 2,
      icon: 5,
      exerciseIds: ['march_in_place', 'sumo_squat', 'close_grip_push_up', 'forward_lunge', 'glute_bridge_hold', 'forearm_plank'],
    ),
    Program(
      id: 'floor_core',
      name: 'Floor Core',
      tagline: 'Ten minutes on the floor, no equipment.',
      focus: QuestFocus.fullBody,
      minLevel: 2,
      icon: 3,
      exerciseIds: ['crunch_hold', 'toe_touch_crunch', 'scissor_kick', 'leg_lowering', 'bird_dog_hold', 'superman_hold'],
    ),
    Program(
      id: 'cardio_blast',
      name: 'Cardio Blast',
      tagline: 'Jacks, fast feet and thrusts. Heart-rate up, space needed: one square metre.',
      focus: QuestFocus.cardio,
      minLevel: 4,
      icon: 2,
      exerciseIds: ['march_in_place', 'seal_jacks', 'fast_feet', 'squat_thrust', 'cross_body_climber', 'sprint_in_place'],
    ),
    Program(
      id: 'glute_burn',
      name: 'Glute Burn',
      tagline: 'Bridges, kicks and hinges for the back of your legs.',
      focus: QuestFocus.lower,
      minLevel: 2,
      icon: 4,
      exerciseIds: ['march_in_place', 'bridge_march', 'donkey_kick', 'single_leg_rdl', 'hip_hinge_drill', 'glute_bridge_hold'],
    ),
    Program(
      id: 'full_stretch',
      name: 'Full-body Stretch',
      tagline: 'Head to heels, ten calm minutes.',
      focus: QuestFocus.mobility,
      sets: 1,
      icon: 1,
      exerciseIds: ['overhead_reach', 'neck_side_stretch', 'thread_the_needle', 'low_lunge_stretch', 'standing_forward_fold', 'sphinx_pose', 'slow_breathing_478'],
    ),
    Program(
      id: 'gentle_start',
      name: 'Gentle Start',
      tagline: 'Low impact and easy on the joints. A great first gate.',
      focus: QuestFocus.fullBody,
      sets: 2,
      icon: 5,
      exerciseIds: ['march_in_place', 'sit_to_stand', 'wall_push_up', 'glute_bridge_hold', 'bird_dog_hold', 'half_jack', 'belly_breathing'],
    ),
    Program(
      id: 'boxer_cardio',
      name: 'Shadow Boxer',
      tagline: 'Punch combos and footwork. No equipment, plenty of sweat.',
      focus: QuestFocus.cardio,
      minLevel: 3,
      icon: 2,
      exerciseIds: ['march_in_place', 'jab_cross', 'boxer_shuffle', 'uppercut_combo', 'standing_knee_strike', 'step_touch'],
    ),
    Program(
      id: 'mobility_flow_2',
      name: 'Hips & Shoulders',
      tagline: 'Open tight hips and shoulders with a gentle flow.',
      focus: QuestFocus.mobility,
      sets: 1,
      icon: 1,
      exerciseIds: ['shoulder_rolls', 'doorway_chest_stretch', 'walking_knee_hug', 'lunge_with_reach', 'hamstring_scoop', 'belly_breathing'],
    ),
    Program(
      id: 'slow_strong',
      name: 'Slow & Strong',
      tagline: 'Tempo reps and pauses that build control. No equipment.',
      focus: QuestFocus.fullBody,
      minLevel: 3,
      icon: 5,
      exerciseIds: ['march_in_place', 'tempo_squat', 'pause_push_up', 'slow_dead_bug', 'glute_bridge_pulse', 'leg_raise_hold'],
    ),
    Program(
      id: 'walk_it_out',
      name: 'Walk It Out',
      tagline: 'Gentle movement for rest days or when you are low on energy.',
      focus: QuestFocus.recovery,
      sets: 1,
      icon: 4,
      exerciseIds: ['brisk_walk', 'shoulder_rolls', 'chin_tucks', 'cooldown_walk', 'belly_breathing'],
    ),
    Program(
      id: 'barbell_strength',
      name: 'Barbell Strength',
      tagline: 'Squat, hinge, press and row with a bar.',
      focus: QuestFocus.fullBody,
      minLevel: 5,
      sets: 3,
      needs: {Equipment.barbell},
      icon: 6,
      exerciseIds: ['march_in_place', 'barbell_back_squat', 'barbell_romanian_deadlift', 'barbell_overhead_press', 'barbell_bent_over_row', 'barbell_curl'],
    ),
    Program(
      id: 'kettlebell_burn',
      name: 'Kettlebell Burn',
      tagline: 'Swings, squats and presses with one bell.',
      focus: QuestFocus.fullBody,
      minLevel: 3,
      needs: {Equipment.kettlebell},
      icon: 6,
      exerciseIds: ['march_in_place', 'kb_swing', 'kb_goblet_squat', 'kb_row', 'kb_clean_press', 'kb_farmer_walk'],
    ),
    Program(
      id: 'machine_circuit',
      name: 'Machine Circuit',
      tagline: 'A guided full-body circuit on the gym machines.',
      focus: QuestFocus.fullBody,
      minLevel: 2,
      needs: {Equipment.machines},
      icon: 5,
      exerciseIds: ['march_in_place', 'leg_press', 'machine_chest_press', 'machine_row', 'machine_shoulder_press', 'leg_curl', 'machine_calf_raise'],
    ),
    Program(
      id: 'cable_sculpt',
      name: 'Cable Sculpt',
      tagline: 'Smooth, controlled work on the cable station.',
      focus: QuestFocus.upper,
      minLevel: 3,
      needs: {Equipment.cables},
      icon: 5,
      exerciseIds: ['arm_circles', 'cable_row', 'cable_chest_fly', 'cable_triceps_pushdown', 'cable_face_pull', 'cable_biceps_curl', 'cable_lateral_raise'],
    ),
    Program(
      id: 'treadmill_session',
      name: 'Treadmill Session',
      tagline: 'Warm up, intervals, then a calm cool-down.',
      focus: QuestFocus.cardio,
      minLevel: 2,
      sets: 1,
      needs: {Equipment.treadmill},
      icon: 4,
      exerciseIds: ['treadmill_walk', 'treadmill_intervals', 'treadmill_incline_walk', 'cooldown_walk'],
    ),
    Program(
      id: 'six_pack_starter',
      name: 'Six-Pack Starter',
      tagline: 'Gentle, back-friendly abs work for beginners.',
      focus: QuestFocus.fullBody,
      sets: 2,
      icon: 3,
      exerciseIds: ['march_in_place', 'crunch_reach_ceiling', 'lying_knee_tuck', 'mcgill_curl_up', 'forearm_plank', 'dead_bug'],
    ),
    Program(
      id: 'abs_shred',
      name: 'Abs Shred',
      tagline: 'Upper, lower and side abs in one tough round.',
      focus: QuestFocus.fullBody,
      minLevel: 3,
      icon: 3,
      exerciseIds: ['march_in_place', 'v_up', 'bicycle_crunch_slow', 'lying_hip_raise', 'russian_twist', 'plank_hip_dips'],
    ),
    Program(
      id: 'lower_abs_focus',
      name: 'Lower Abs Focus',
      tagline: 'Leg raises and tucks for the lower belly.',
      focus: QuestFocus.fullBody,
      minLevel: 2,
      icon: 3,
      exerciseIds: ['march_in_place', 'lying_knee_tuck', 'reverse_crunch', 'leg_drop', 'flutter_kick', 'scissor_cross'],
    ),
    Program(
      id: 'obliques_waist',
      name: 'Obliques and Waist',
      tagline: 'Side crunches, twists and side planks for a stronger waist.',
      focus: QuestFocus.fullBody,
      minLevel: 2,
      icon: 3,
      exerciseIds: ['march_in_place', 'side_crunch', 'standing_oblique_crunch', 'russian_twist', 'side_plank_hip_dip', 'heel_taps'],
    ),
    Program(
      id: 'standing_abs',
      name: 'Standing Abs',
      tagline: 'No floor needed. Quiet and low impact.',
      focus: QuestFocus.fullBody,
      sets: 2,
      icon: 3,
      exerciseIds: ['march_with_twist', 'standing_knee_to_elbow', 'standing_bicycle_crunch', 'standing_side_bend', 'bodyweight_woodchop', 'standing_knee_tuck'],
    ),
    Program(
      id: 'fat_burn_hiit',
      name: 'Fat-Burn HIIT',
      tagline: 'Short hard intervals that burn calories. No equipment.',
      focus: QuestFocus.cardio,
      minLevel: 3,
      icon: 2,
      exerciseIds: ['march_in_place', 'tabata_jacks', 'tabata_mountain_climbers', 'tabata_high_knees', 'sprawl', 'shadow_boxing_hiit'],
    ),
    Program(
      id: 'low_impact_fat_burn',
      name: 'Low-Impact Fat Burn',
      tagline: 'Gentle on your joints, still gets your heart rate up.',
      focus: QuestFocus.cardio,
      icon: 2,
      exerciseIds: ['march_in_place', 'march_and_punch', 'half_jack', 'squat_reach', 'standing_bicycle_crunch', 'brisk_walking_intervals'],
    ),
    Program(
      id: 'night_wind_down',
      name: 'Night Wind-down',
      tagline: 'Stretch, breathe, sleep better.',
      focus: QuestFocus.recovery,
      sets: 1,
      icon: 7,
      exerciseIds: ['neck_rolls', 'quad_stretch', 'seated_forward_fold', 'childs_pose', 'belly_breathing'],
    ),
  ];

  static Program? byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }
}
