import 'models.dart';

/// Home-friendly exercises added to the library. Written for this app.
/// Same rules as the main catalog: difficulty and "stresses" are training
/// filters, not medical clearance.
const _knee = Limitation.knee;
const _shoulder = Limitation.shoulder;
const _back = Limitation.lowerBack;
const _wrist = Limitation.wrist;
const _ankle = Limitation.ankle;

const _str = ExerciseCategory.strength;
const _core = ExerciseCategory.core;
const _cardio = ExerciseCategory.cardio;
const _mob = ExerciseCategory.mobility;

const List<Exercise> homeExercises = [
  // ---- Legs -----------------------------------------------------------
  Exercise(
    id: 'sumo_squat', name: 'Sumo squat', category: _str,
    pattern: MovementPattern.squat, muscles: 'Glutes, inner thighs, quads',
    stresses: {_knee},
    steps: [
      'Stand with your feet wider than your shoulders, toes turned out.',
      'Sit your hips down between your feet.',
      'Press through your heels to stand and squeeze your glutes.',
    ],
    cue: 'Knees track over your toes, not caving inward.',
  ),
  Exercise(
    id: 'squat_pulse', name: 'Squat pulse', category: _str, difficulty: 2,
    pattern: MovementPattern.squat, muscles: 'Quads, glutes',
    stresses: {_knee},
    steps: [
      'Lower into the bottom half of a squat and stay there.',
      'Rise a few inches, then sink back down.',
      'Keep pulsing without standing all the way up.',
    ],
    cue: 'Your thighs stay working the whole time. Do not rest at the top.',
  ),
  Exercise(
    id: 'forward_lunge', name: 'Forward lunge', category: _str, perSide: true,
    pattern: MovementPattern.lunge, muscles: 'Quads, glutes',
    stresses: {_knee},
    steps: [
      'Stand tall with your hands on your hips.',
      'Step forward and lower until both knees bend to about 90 degrees.',
      'Push off your front foot to return, then switch legs.',
    ],
    cue: 'Take a big enough step that your front shin stays upright.',
  ),
  Exercise(
    id: 'walking_lunge', name: 'Walking lunge', category: _str, difficulty: 2,
    pattern: MovementPattern.lunge, muscles: 'Quads, glutes, hamstrings',
    stresses: {_knee, _ankle},
    steps: [
      'Step forward into a lunge and lower your back knee.',
      'Drive through the front foot and bring your back foot forward.',
      'Step straight into the next lunge on the other leg.',
    ],
    cue: 'Reps count both legs. Stay tall through your chest.',
  ),
  Exercise(
    id: 'jump_lunge', name: 'Jump lunge', category: _str, difficulty: 3,
    impact: Impact.high, pattern: MovementPattern.lunge,
    muscles: 'Quads, glutes, calves', stresses: {_knee, _ankle, _back},
    steps: [
      'Start in a lunge with your front knee over your ankle.',
      'Jump straight up and switch legs in the air.',
      'Land softly in a lunge on the other side.',
    ],
    cue: 'Land quietly. If it gets sloppy, swap for a walking lunge.',
  ),
  Exercise(
    id: 'db_lunge', name: 'Dumbbell lunge', category: _str, difficulty: 2,
    perSide: true, pattern: MovementPattern.lunge,
    muscles: 'Quads, glutes, grip', equipment: {Equipment.dumbbells},
    stresses: {_knee},
    steps: [
      'Hold a dumbbell in each hand at your sides.',
      'Step back and lower your rear knee toward the floor.',
      'Drive through the front foot to stand, then switch legs.',
    ],
    cue: 'Keep the weights still and your torso upright.',
  ),
  Exercise(
    id: 'single_leg_rdl', name: 'Single-leg Romanian deadlift', category: _str,
    difficulty: 2, perSide: true, pattern: MovementPattern.hinge,
    muscles: 'Hamstrings, glutes, balance', stresses: {_back, _ankle},
    steps: [
      'Stand on one leg with a slight bend in the knee.',
      'Hinge forward while your free leg reaches straight back.',
      'Squeeze your glute to stand back up.',
    ],
    cue: 'Hips stay square to the floor. Touch a wall for balance if needed.',
  ),
  Exercise(
    id: 'donkey_kick', name: 'Donkey kick', category: _str, perSide: true,
    pattern: MovementPattern.hinge, muscles: 'Glutes, hamstrings',
    stresses: {_wrist, _knee},
    steps: [
      'Start on hands and knees, back flat.',
      'Lift one knee and press the sole of your foot toward the ceiling.',
      'Lower with control and repeat before switching sides.',
    ],
    cue: 'Move from the hip. Your lower back should not arch.',
  ),
  Exercise(
    id: 'calf_raise', name: 'Calf raise', category: _str,
    pattern: MovementPattern.squat, muscles: 'Calves, ankles',
    stresses: {_ankle},
    steps: [
      'Stand tall with your feet hip-width apart. Touch a wall if you like.',
      'Rise onto the balls of your feet as high as you can.',
      'Lower slowly until your heels touch down.',
    ],
    cue: 'Pause for a beat at the top. The slow lowering is the work.',
  ),
  Exercise(
    id: 'db_thruster', name: 'Dumbbell thruster', category: _str, difficulty: 2,
    pattern: MovementPattern.squat, muscles: 'Legs, shoulders, core',
    equipment: {Equipment.dumbbells}, stresses: {_knee, _shoulder},
    steps: [
      'Hold dumbbells at your shoulders and squat down.',
      'Stand up with speed and press the weights overhead.',
      'Lower them back to your shoulders as you squat again.',
    ],
    cue: 'Let your legs do the pushing so your arms finish the job.',
  ),

  // ---- Upper body -----------------------------------------------------
  Exercise(
    id: 'tricep_dip', name: 'Chair dip', category: _str, difficulty: 2,
    pattern: MovementPattern.horizontalPush, muscles: 'Triceps, chest, shoulders',
    equipment: {Equipment.bench}, stresses: {_wrist, _shoulder},
    steps: [
      'Sit on the edge of a sturdy chair and put your hands beside your hips.',
      'Slide your hips off the seat with your legs out in front.',
      'Bend your elbows straight back, then press up.',
    ],
    cue: 'Keep your hips close to the chair and your shoulders down.',
  ),
  Exercise(
    id: 'db_curl', name: 'Dumbbell curl', category: _str,
    pattern: MovementPattern.horizontalPull, muscles: 'Biceps, forearms',
    equipment: {Equipment.dumbbells},
    steps: [
      'Stand with a dumbbell in each hand, palms forward.',
      'Curl the weights toward your shoulders, elbows tucked in.',
      'Lower slowly until your arms are straight.',
    ],
    cue: 'Do not swing. If your body rocks, use a lighter weight.',
  ),
  Exercise(
    id: 'band_curl', name: 'Band curl', category: _str,
    pattern: MovementPattern.horizontalPull, muscles: 'Biceps, forearms',
    equipment: {Equipment.bands},
    steps: [
      'Stand on the middle of a band and hold the ends, palms forward.',
      'Curl your hands toward your shoulders.',
      'Lower slowly against the band.',
    ],
    cue: 'Keep your elbows pinned to your sides.',
  ),
  Exercise(
    id: 'db_lateral_raise', name: 'Dumbbell lateral raise', category: _str,
    pattern: MovementPattern.verticalPush, muscles: 'Side shoulders',
    equipment: {Equipment.dumbbells}, stresses: {_shoulder},
    steps: [
      'Stand with light dumbbells at your sides.',
      'Raise your arms out and up to shoulder height.',
      'Lower slowly. Do not shrug.',
    ],
    cue: 'Lead with your elbows and keep the weights light.',
  ),
  Exercise(
    id: 'db_front_raise', name: 'Dumbbell front raise', category: _str,
    pattern: MovementPattern.verticalPush, muscles: 'Front shoulders',
    equipment: {Equipment.dumbbells}, stresses: {_shoulder},
    steps: [
      'Hold dumbbells in front of your thighs.',
      'Raise both arms straight ahead to shoulder height.',
      'Lower with control.',
    ],
    cue: 'Brace your core so your back does not lean.',
  ),

  // ---- Core -----------------------------------------------------------
  Exercise(
    id: 'plank_shoulder_tap', name: 'Plank shoulder tap', category: _core,
    tracking: Tracking.seconds, difficulty: 2,
    pattern: MovementPattern.core, muscles: 'Core, shoulders',
    stresses: {_wrist, _shoulder},
    steps: [
      'Start in a high plank with your feet a little wider than usual.',
      'Lift one hand and tap the opposite shoulder.',
      'Return it and tap with the other hand.',
    ],
    cue: 'Your hips should barely move. Wide feet make this easier.',
  ),
  Exercise(
    id: 'inchworm', name: 'Inchworm', category: _core, difficulty: 2,
    pattern: MovementPattern.core, muscles: 'Core, shoulders, hamstrings',
    stresses: {_wrist, _back},
    steps: [
      'Stand tall, then fold forward and place your hands on the floor.',
      'Walk your hands out until you are in a plank.',
      'Walk your feet toward your hands and stand up.',
    ],
    cue: 'Bend your knees as much as you need. Move slowly.',
  ),
  Exercise(
    id: 'flutter_kick', name: 'Flutter kick', category: _core,
    tracking: Tracking.seconds, pattern: MovementPattern.core,
    muscles: 'Lower abdominals, hip flexors', stresses: {_back},
    steps: [
      'Lie on your back with your hands under your hips.',
      'Lift both legs a few inches off the floor.',
      'Kick them up and down in small, quick alternating beats.',
    ],
    cue: 'Press your lower back into the floor. Raise your feet higher to ease it.',
  ),
  Exercise(
    id: 'reverse_crunch', name: 'Reverse crunch', category: _core,
    pattern: MovementPattern.core, muscles: 'Lower abdominals',
    steps: [
      'Lie on your back with your knees bent over your hips.',
      'Curl your hips off the floor, bringing your knees toward your chest.',
      'Lower slowly without swinging.',
    ],
    cue: 'Roll up with your abs. Do not throw your legs.',
  ),
  Exercise(
    id: 'situp', name: 'Sit-up', category: _core, difficulty: 2,
    pattern: MovementPattern.core, muscles: 'Abdominals, hip flexors',
    stresses: {_back},
    steps: [
      'Lie on your back with your knees bent and feet flat.',
      'Cross your arms over your chest and curl all the way up.',
      'Lower back down one vertebra at a time.',
    ],
    cue: 'Exhale as you rise. Anchor your feet under a sofa if they lift.',
  ),

  // ---- Cardio ---------------------------------------------------------
  Exercise(
    id: 'jump_rope_air', name: 'Jump rope (no rope)', category: _cardio,
    tracking: Tracking.seconds, difficulty: 2, impact: Impact.medium,
    stresses: {_ankle, _knee},
    pattern: MovementPattern.cardio, muscles: 'Heart, calves, shoulders',
    steps: [
      'Hold imaginary rope handles at your hips.',
      'Hop on the balls of your feet while turning your wrists.',
      'Keep the hops small and bouncy.',
    ],
    cue: 'Barely leave the floor. The rhythm matters more than height.',
  ),
  Exercise(
    id: 'butt_kicks', name: 'Butt kicks', category: _cardio,
    tracking: Tracking.seconds, difficulty: 2, impact: Impact.medium,
    stresses: {_knee, _ankle},
    pattern: MovementPattern.cardio, muscles: 'Heart, hamstrings',
    steps: [
      'Jog on the spot.',
      'Flick each heel up toward your glutes.',
      'Swing your arms in rhythm.',
    ],
    cue: 'Keep your knees pointing down and your chest tall.',
  ),
  Exercise(
    id: 'tuck_jump', name: 'Tuck jump', category: _cardio,
    tracking: Tracking.seconds, difficulty: 3, impact: Impact.high,
    stresses: {_knee, _ankle, _back},
    pattern: MovementPattern.cardio, muscles: 'Heart, quads, core',
    steps: [
      'Stand with your feet hip-width apart.',
      'Jump up and pull your knees toward your chest.',
      'Land softly and reset before the next jump.',
    ],
    cue: 'Stop the set the moment landings get heavy.',
  ),

  // ---- Mobility -------------------------------------------------------
  Exercise(
    id: 'neck_rolls', name: 'Neck rolls', category: _mob,
    tracking: Tracking.seconds, pattern: MovementPattern.mobilityUpper,
    muscles: 'Neck, upper traps',
    steps: [
      'Sit or stand tall and let your shoulders drop.',
      'Slowly tilt your ear toward one shoulder.',
      'Roll your chin down to your chest and up to the other side.',
    ],
    cue: 'Go half-circles, never forcing the back of the neck.',
  ),
  Exercise(
    id: 'triceps_stretch', name: 'Triceps stretch', category: _mob,
    tracking: Tracking.seconds, perSide: true,
    pattern: MovementPattern.mobilityUpper, muscles: 'Triceps, shoulders',
    stresses: {_shoulder},
    steps: [
      'Raise one arm and bend the elbow so your hand drops behind your head.',
      'Use your other hand to press gently on the elbow.',
      'Hold, then switch sides.',
    ],
    cue: 'Keep your ribs down and breathe slowly.',
  ),
  Exercise(
    id: 'quad_stretch', name: 'Standing quad stretch', category: _mob,
    tracking: Tracking.seconds, perSide: true,
    pattern: MovementPattern.mobilityLower, muscles: 'Quads, hip flexors',
    stresses: {_knee},
    steps: [
      'Stand tall, holding a wall for balance.',
      'Bend one knee and hold your foot behind you.',
      'Keep your knees together and hold.',
    ],
    cue: 'Tuck your tailbone so your lower back stays long.',
  ),
  Exercise(
    id: 'seated_forward_fold', name: 'Seated forward fold', category: _mob,
    tracking: Tracking.seconds, pattern: MovementPattern.mobilityLower,
    muscles: 'Hamstrings, lower back', stresses: {_back},
    steps: [
      'Sit with both legs straight in front of you.',
      'Hinge forward from your hips with a long spine.',
      'Rest your hands wherever they land and breathe.',
    ],
    cue: 'Bend your knees if your back rounds. Fold from the hips.',
  ),
  Exercise(
    id: 'deep_squat_hold', name: 'Deep squat hold', category: _mob,
    tracking: Tracking.seconds, difficulty: 2,
    pattern: MovementPattern.mobilityLower, muscles: 'Hips, ankles, lower back',
    stresses: {_knee, _ankle},
    steps: [
      'Stand with your feet wider than your shoulders.',
      'Sink into the deepest squat you can control.',
      'Press your palms together and your elbows against your knees.',
    ],
    cue: 'Hold a doorframe if you need support. Heels stay down.',
  ),
  Exercise(
    id: 'belly_breathing', name: 'Belly breathing', category: _mob,
    tracking: Tracking.seconds, pattern: MovementPattern.breath,
    muscles: 'Diaphragm, nervous system',
    steps: [
      'Lie down or sit and rest a hand on your stomach.',
      'Breathe in through your nose so your hand rises.',
      'Breathe out slowly through your mouth.',
    ],
    cue: 'Make each out-breath longer than the in-breath.',
  ),
  // ---- More no-equipment training --------------------------------------
  Exercise(
    id: 'close_grip_push_up', name: 'Close-grip push-up', category: _str, difficulty: 2,
    pattern: MovementPattern.horizontalPush, muscles: 'Triceps, chest',
    stresses: {_wrist, _shoulder},
    steps: [
      'Start in a high plank with your hands just inside shoulder width.',
      'Lower your chest while your elbows brush past your ribs.',
      'Press back up without letting your hips sag.',
    ],
    cue: 'Drop to your knees if your form slips. Elbows stay close.',
  ),
  Exercise(
    id: 'wide_push_up', name: 'Wide push-up', category: _str, difficulty: 2,
    pattern: MovementPattern.horizontalPush, muscles: 'Chest, front shoulders',
    stresses: {_wrist, _shoulder},
    steps: [
      'Start in a plank with your hands wider than your shoulders.',
      'Lower your chest between your hands.',
      'Press up and lock out your arms.',
    ],
    cue: 'Keep your body one straight line from head to heels.',
  ),
  Exercise(
    id: 'slow_push_up', name: 'Tempo push-up', category: _str, difficulty: 3,
    pattern: MovementPattern.horizontalPush, muscles: 'Chest, triceps, core',
    stresses: {_wrist, _shoulder},
    steps: [
      'Start in a high plank.',
      'Lower for a slow count of four.',
      'Pause for one beat, then press up at normal speed.',
    ],
    cue: 'The slow lowering is the whole point. Fewer reps are fine.',
  ),
  Exercise(
    id: 'squat_pause', name: 'Pause squat', category: _str, difficulty: 2,
    pattern: MovementPattern.squat, muscles: 'Quads, glutes',
    stresses: {_knee},
    steps: [
      'Squat down until your thighs are about parallel to the floor.',
      'Hold the bottom for two full seconds.',
      'Stand up with force.',
    ],
    cue: 'Stay tight in the pause. Do not relax into the bottom.',
  ),
  Exercise(
    id: 'split_squat_pulse', name: 'Split squat pulse', category: _str, difficulty: 2,
    perSide: true, pattern: MovementPattern.lunge, muscles: 'Quads, glutes',
    stresses: {_knee},
    steps: [
      'Take a long stance with one foot well in front.',
      'Lower until your back knee nearly touches the floor.',
      'Pulse up and down a few inches without standing.',
    ],
    cue: 'Keep your weight over the front heel and your chest tall.',
  ),
  Exercise(
    id: 'single_leg_calf_raise', name: 'Single-leg calf raise', category: _str, difficulty: 2,
    perSide: true, pattern: MovementPattern.squat, muscles: 'Calves, ankles',
    stresses: {_ankle},
    steps: [
      'Stand on one foot and rest a fingertip on a wall.',
      'Rise as high as you can onto your toes.',
      'Lower slowly until your heel is just above the floor.',
    ],
    cue: 'Pause at the top. Do not bounce.',
  ),
  Exercise(
    id: 'glute_bridge_hold', name: 'Glute bridge hold', category: _str,
    tracking: Tracking.seconds, pattern: MovementPattern.hinge,
    muscles: 'Glutes, hamstrings',
    steps: [
      'Lie on your back with knees bent and feet flat.',
      'Lift your hips until your body makes a straight line from knees to shoulders.',
      'Hold and squeeze your glutes.',
    ],
    cue: 'Push through your heels. Ribs down, no arching.',
  ),
  Exercise(
    id: 'bridge_march', name: 'Bridge march', category: _str, difficulty: 2,
    pattern: MovementPattern.hinge, muscles: 'Glutes, core',
    steps: [
      'Lift into a glute bridge and hold your hips high.',
      'Lift one foot off the floor, then set it down.',
      'Alternate feet without letting your hips drop.',
    ],
    cue: 'Keep your hips level. Reps count each lifted foot.',
  ),
  Exercise(
    id: 'hip_hinge_drill', name: 'Hip hinge drill', category: _str,
    pattern: MovementPattern.hinge, muscles: 'Hamstrings, glutes',
    stresses: {_back},
    steps: [
      'Stand tall with your hands on your hips.',
      'Push your hips straight back, keeping a flat back.',
      'Stand up by driving your hips forward.',
    ],
    cue: 'Your knees barely bend. It is a fold at the hips.',
  ),
  Exercise(
    id: 'superman_hold', name: 'Superman hold', category: _str,
    tracking: Tracking.seconds, pattern: MovementPattern.hinge,
    muscles: 'Lower back, glutes, upper back', stresses: {_back},
    steps: [
      'Lie face down with your arms stretched overhead.',
      'Lift your arms, chest and legs a few inches off the floor.',
      'Hold, breathing steadily.',
    ],
    cue: 'Look at the floor. Lift only as high as feels comfortable.',
  ),
  Exercise(
    id: 'swimmer', name: 'Swimmer', category: _str, tracking: Tracking.seconds,
    pattern: MovementPattern.hinge, muscles: 'Back, glutes, shoulders',
    stresses: {_back},
    steps: [
      'Lie face down with your arms and legs lifted slightly.',
      'Flutter opposite arm and leg up and down in small beats.',
      'Keep your neck long.',
    ],
    cue: 'Small, quick movements. Your belly stays heavy.',
  ),

  // ---- Core ---------------------------------------------------------
  Exercise(
    id: 'forearm_plank', name: 'Forearm plank', category: _core,
    tracking: Tracking.seconds, pattern: MovementPattern.core,
    muscles: 'Core, shoulders', stresses: {_shoulder},
    steps: [
      'Place your forearms on the floor with elbows under your shoulders.',
      'Step your feet back and lift your hips into a straight line.',
      'Hold, squeezing your glutes and abs.',
    ],
    cue: 'Push the floor away. Do not let your hips sag or pike.',
  ),
  Exercise(
    id: 'scissor_kick', name: 'Scissor kick', category: _core,
    tracking: Tracking.seconds, pattern: MovementPattern.core,
    muscles: 'Lower abdominals', stresses: {_back},
    steps: [
      'Lie on your back with your hands under your hips.',
      'Raise both legs and lower them to a few inches off the floor.',
      'Cross them over each other in slow scissor motions.',
    ],
    cue: 'Keep your lower back pressed down. Lift your legs higher to make it easier.',
  ),
  Exercise(
    id: 'toe_touch_crunch', name: 'Toe-touch crunch', category: _core,
    pattern: MovementPattern.core, muscles: 'Upper abdominals',
    steps: [
      'Lie on your back with your legs straight up.',
      'Reach your hands toward your toes, lifting your shoulder blades.',
      'Lower with control.',
    ],
    cue: 'Lift with your abs, not by pulling on your neck.',
  ),
  Exercise(
    id: 'crunch_hold', name: 'Crunch hold', category: _core,
    tracking: Tracking.seconds, pattern: MovementPattern.core,
    muscles: 'Abdominals',
    steps: [
      'Lie on your back with knees bent.',
      'Curl your shoulders off the floor and stay there.',
      'Breathe steadily while you hold.',
    ],
    cue: 'Chin tucked slightly. Do not hold your breath.',
  ),
  Exercise(
    id: 'leg_lowering', name: 'Slow leg lowering', category: _core, difficulty: 2,
    pattern: MovementPattern.core, muscles: 'Lower abdominals, hip flexors',
    stresses: {_back},
    steps: [
      'Lie on your back with both legs straight up.',
      'Lower them slowly toward the floor, stopping before your back arches.',
      'Raise them back up.',
    ],
    cue: 'If your back lifts off the floor, stop lower down. Bend your knees to ease it.',
  ),
  Exercise(
    id: 'hollow_rock', name: 'Hollow rock', category: _core, difficulty: 3,
    tracking: Tracking.seconds, pattern: MovementPattern.core,
    muscles: 'Whole core', stresses: {_back},
    steps: [
      'Lie on your back and lift your arms, shoulders and legs into a shallow curve.',
      'Rock gently forward and back like a rocking chair.',
      'Keep the curve the whole time.',
    ],
    cue: 'If your lower back lifts, return to the hollow hold.',
  ),
  Exercise(
    id: 'cross_body_climber', name: 'Cross-body mountain climber', category: _core,
    tracking: Tracking.seconds, difficulty: 2, pattern: MovementPattern.core,
    muscles: 'Core, obliques, shoulders', stresses: {_wrist, _shoulder},
    steps: [
      'Start in a high plank.',
      'Drive one knee toward the opposite elbow.',
      'Switch sides at a steady pace.',
    ],
    cue: 'Keep your hips low and your shoulders over your hands.',
  ),
  Exercise(
    id: 'bird_dog_hold', name: 'Bird dog hold', category: _core,
    tracking: Tracking.seconds, pattern: MovementPattern.core,
    muscles: 'Core, glutes, back', stresses: {_wrist, _knee},
    steps: [
      'Start on hands and knees.',
      'Reach one arm forward and the opposite leg back.',
      'Hold, then switch sides each set.',
    ],
    cue: 'Do not let your hips twist. Imagine a glass of water on your back.',
  ),

  // ---- Cardio -------------------------------------------------------
  Exercise(
    id: 'seal_jacks', name: 'Seal jacks', category: _cardio,
    tracking: Tracking.seconds, impact: Impact.medium, pattern: MovementPattern.cardio,
    muscles: 'Heart, shoulders, legs', stresses: {_knee, _ankle},
    steps: [
      'Stand with your arms straight out in front.',
      'Jump your feet apart while swinging your arms wide.',
      'Jump back together and clap in front.',
    ],
    cue: 'Soft knees and quiet landings. Swap for step jacks to go low-impact.',
  ),
  Exercise(
    id: 'fast_feet', name: 'Fast feet', category: _cardio,
    tracking: Tracking.seconds, impact: Impact.medium, pattern: MovementPattern.cardio,
    muscles: 'Heart, calves', stresses: {_ankle},
    steps: [
      'Stand with a slight bend in your knees and weight on the balls of your feet.',
      'Run on the spot with very quick, tiny steps.',
      'Pump your arms.',
    ],
    cue: 'Stay light. Speed matters more than height.',
  ),
  Exercise(
    id: 'sprint_in_place', name: 'Sprint in place', category: _cardio,
    tracking: Tracking.seconds, difficulty: 3, impact: Impact.high,
    pattern: MovementPattern.cardio, muscles: 'Heart, legs',
    stresses: {_knee, _ankle, _back},
    steps: [
      'Stand tall and start running on the spot.',
      'Drive your knees up high and pump your arms hard.',
      'Go as fast as you can with good form.',
    ],
    cue: 'Short and fierce. Walk it out when you are done.',
  ),
  Exercise(
    id: 'squat_thrust', name: 'Squat thrust', category: _cardio,
    tracking: Tracking.seconds, difficulty: 3, impact: Impact.medium,
    pattern: MovementPattern.cardio, muscles: 'Heart, legs, chest, core',
    stresses: {_wrist, _knee, _back},
    steps: [
      'Squat and put your hands on the floor.',
      'Step or kick your feet back into a plank.',
      'Return your feet to your hands and stand up. No jump.',
    ],
    cue: 'Keep a steady rhythm. Slow it down if form fades.',
  ),

  // ---- Mobility -----------------------------------------------------
  Exercise(
    id: 'overhead_reach', name: 'Overhead reach', category: _mob,
    tracking: Tracking.seconds, pattern: MovementPattern.mobilityUpper,
    muscles: 'Shoulders, sides, spine',
    steps: [
      'Stand tall and interlace your fingers.',
      'Reach your arms overhead and grow tall.',
      'Breathe slowly as you hold.',
    ],
    cue: 'Ribs down. Reach up, not back.',
  ),
  Exercise(
    id: 'standing_forward_fold', name: 'Standing forward fold', category: _mob,
    tracking: Tracking.seconds, pattern: MovementPattern.mobilityLower,
    muscles: 'Hamstrings, lower back', stresses: {_back},
    steps: [
      'Stand with your feet hip-width apart.',
      'Hinge forward and let your head and arms hang.',
      'Bend your knees as much as you need.',
    ],
    cue: 'Let gravity do the work. Roll up slowly when finished.',
  ),
  Exercise(
    id: 'low_lunge_stretch', name: 'Low lunge stretch', category: _mob,
    tracking: Tracking.seconds, perSide: true, pattern: MovementPattern.mobilityLower,
    muscles: 'Hip flexors, quads', stresses: {_knee},
    steps: [
      'Step one foot forward into a lunge and lower your back knee.',
      'Tuck your tailbone and shift your hips gently forward.',
      'Hold and breathe, then switch sides.',
    ],
    cue: 'Rest your back knee on a folded towel if it feels sharp.',
  ),
  Exercise(
    id: 'thread_the_needle', name: 'Thread the needle', category: _mob,
    tracking: Tracking.seconds, perSide: true, pattern: MovementPattern.mobilitySpine,
    muscles: 'Upper back, shoulders', stresses: {_wrist, _knee},
    steps: [
      'Start on hands and knees.',
      'Slide one arm under your body, palm up, lowering your shoulder to the floor.',
      'Hold, then switch sides.',
    ],
    cue: 'Breathe into your upper back and keep your hips over your knees.',
  ),
  Exercise(
    id: 'sphinx_pose', name: 'Sphinx pose', category: _mob,
    tracking: Tracking.seconds, pattern: MovementPattern.mobilitySpine,
    muscles: 'Lower back, abdominals',
    steps: [
      'Lie face down with your forearms on the floor, elbows under shoulders.',
      'Lift your chest gently and look forward.',
      'Hold and breathe.',
    ],
    cue: 'Keep your glutes relaxed and your neck long.',
  ),
  Exercise(
    id: 'neck_side_stretch', name: 'Neck side stretch', category: _mob,
    tracking: Tracking.seconds, perSide: true, pattern: MovementPattern.mobilityUpper,
    muscles: 'Neck, upper traps',
    steps: [
      'Sit or stand tall with your shoulders relaxed.',
      'Tilt one ear toward the same shoulder.',
      'Hold gently, then switch sides.',
    ],
    cue: 'No pulling. The stretch should feel mild.',
  ),
  Exercise(
    id: 'ankle_rocks', name: 'Ankle rocks', category: _mob,
    tracking: Tracking.seconds, perSide: true, pattern: MovementPattern.mobilityLower,
    muscles: 'Ankles, calves',
    steps: [
      'Stand facing a wall in a split stance with the front toes a hand from the wall.',
      'Bend your front knee toward the wall, keeping your heel down.',
      'Rock gently in and out.',
    ],
    cue: 'Heel stays flat. Small, smooth movements.',
  ),
  Exercise(
    id: 'slow_breathing_478', name: '4-7-8 breathing', category: _mob,
    tracking: Tracking.seconds, pattern: MovementPattern.breath,
    muscles: 'Diaphragm, nervous system',
    steps: [
      'Sit comfortably and breathe in through your nose for four counts.',
      'Hold for seven counts.',
      'Breathe out slowly through your mouth for eight counts.',
    ],
    cue: 'Shorten the counts if you feel light-headed.',
  ),
  // ---- Third batch: beginner, boxing, flow ------------------------------
  Exercise(
    id: 'sit_to_stand', name: 'Sit-to-stand', category: _str,
    pattern: MovementPattern.squat, muscles: 'Quads, glutes',
    stresses: {_knee},
    steps: [
      'Sit near the front of a sturdy chair with your feet flat.',
      'Lean slightly forward and stand up without using your hands.',
      'Sit back down slowly and lightly.',
    ],
    cue: 'A gentle first step toward squats. Keep your knees in line with your toes.',
  ),
  Exercise(
    id: 'single_leg_bridge_hold', name: 'Single-leg bridge hold', category: _str,
    tracking: Tracking.seconds, difficulty: 2, perSide: true,
    pattern: MovementPattern.hinge, muscles: 'Glutes, hamstrings, core',
    steps: [
      'Lie on your back with knees bent and lift your hips into a bridge.',
      'Straighten one leg so it is in line with your thigh.',
      'Hold, keeping your hips level, then switch sides.',
    ],
    cue: 'If your hips tip, lower the lifted leg a little.',
  ),
  Exercise(
    id: 'plank_walkout', name: 'Plank walkout', category: _core, difficulty: 2,
    pattern: MovementPattern.core, muscles: 'Core, shoulders, hamstrings',
    stresses: {_wrist, _back},
    steps: [
      'Stand tall, fold forward and place your hands on the floor.',
      'Walk your hands out to a high plank and pause.',
      'Walk your hands back to your feet and stand.',
    ],
    cue: 'Bend your knees freely. Move slowly and squeeze your abs in the plank.',
  ),
  Exercise(
    id: 'plank_knee_drive', name: 'Plank knee drive', category: _core,
    tracking: Tracking.seconds, difficulty: 2, pattern: MovementPattern.core,
    muscles: 'Core, hip flexors', stresses: {_wrist, _shoulder},
    steps: [
      'Start in a high plank.',
      'Draw one knee toward your chest, then return it.',
      'Alternate legs at a steady pace.',
    ],
    cue: 'Hips stay level. Slow it down to make it harder.',
  ),
  Exercise(
    id: 'reverse_snow_angel', name: 'Reverse snow angel', category: _str,
    tracking: Tracking.seconds, pattern: MovementPattern.hinge,
    muscles: 'Upper back, shoulders, glutes', stresses: {_back, _shoulder},
    steps: [
      'Lie face down with your arms by your sides, palms down.',
      'Lift your chest slightly and sweep your arms out and overhead.',
      'Sweep them back to your sides and repeat.',
    ],
    cue: 'Keep your neck long and move slowly through the whole arc.',
  ),
  Exercise(
    id: 'half_jack', name: 'Half jack', category: _cardio,
    tracking: Tracking.seconds, pattern: MovementPattern.cardio,
    muscles: 'Heart, shoulders, legs',
    steps: [
      'Stand tall with your feet together.',
      'Step one foot out while raising your arms halfway.',
      'Step back and repeat on the other side. No jumping.',
    ],
    cue: 'A low-impact jumping jack. Keep a steady, comfortable rhythm.',
  ),
  Exercise(
    id: 'high_plank_hold', name: 'High plank hold', category: _core,
    tracking: Tracking.seconds, pattern: MovementPattern.core,
    muscles: 'Core, shoulders, chest', stresses: {_wrist, _shoulder},
    steps: [
      'Place your hands under your shoulders and step your feet back.',
      'Make a straight line from head to heels.',
      'Hold, pressing the floor away.',
    ],
    cue: 'Drop to your knees if your hips sag. A shorter perfect hold beats a long sloppy one.',
  ),
  Exercise(
    id: 'lunge_hold', name: 'Lunge hold', category: _str,
    tracking: Tracking.seconds, perSide: true, pattern: MovementPattern.lunge,
    muscles: 'Quads, glutes', stresses: {_knee},
    steps: [
      'Step into a lunge and lower until both knees are bent about 90 degrees.',
      'Hold still with your chest tall.',
      'Step back and switch legs on the next set.',
    ],
    cue: 'Keep weight over the front heel. Hold a wall for balance if needed.',
  ),

  // ---- Boxing cardio ----------------------------------------------------
  Exercise(
    id: 'jab_cross', name: 'Jab and cross', category: _cardio,
    tracking: Tracking.seconds, pattern: MovementPattern.cardio,
    muscles: 'Heart, shoulders, core',
    steps: [
      'Stand in a staggered stance with your fists up by your chin.',
      'Punch straight ahead with your front hand, then your back hand.',
      'Rotate your hips with each punch and return your guard.',
    ],
    cue: 'Do not lock your elbows. Snap out, snap back.',
  ),
  Exercise(
    id: 'uppercut_combo', name: 'Uppercut combo', category: _cardio,
    tracking: Tracking.seconds, difficulty: 2, pattern: MovementPattern.cardio,
    muscles: 'Heart, core, legs',
    steps: [
      'Take a staggered stance with a slight bend in your knees.',
      'Drive an uppercut upward with one hand, then the other.',
      'Sink slightly into your legs as you punch.',
    ],
    cue: 'The power comes from your legs and hips, not your arm.',
  ),
  Exercise(
    id: 'boxer_shuffle', name: 'Boxer shuffle', category: _cardio,
    tracking: Tracking.seconds, impact: Impact.medium, difficulty: 2,
    stresses: {_ankle}, pattern: MovementPattern.cardio,
    muscles: 'Heart, calves, shoulders',
    steps: [
      'Stand on the balls of your feet with your fists up.',
      'Bounce lightly, shifting your weight from foot to foot.',
      'Throw a few punches without stopping the bounce.',
    ],
    cue: 'Stay light and relaxed. Your heels barely touch the floor.',
  ),
  Exercise(
    id: 'standing_knee_strike', name: 'Standing knee strike', category: _cardio,
    tracking: Tracking.seconds, difficulty: 2, impact: Impact.medium,
    stresses: {_knee, _ankle}, pattern: MovementPattern.cardio,
    muscles: 'Heart, core, hip flexors',
    steps: [
      'Stand tall with your hands up as if gripping an opponent.',
      'Pull your hands down as you drive one knee up hard.',
      'Alternate knees.',
    ],
    cue: 'Stay tall and balanced. Slow it down if you wobble.',
  ),
  Exercise(
    id: 'step_touch', name: 'Step touch', category: _cardio,
    tracking: Tracking.seconds, pattern: MovementPattern.cardio,
    muscles: 'Heart, legs',
    steps: [
      'Step one foot out to the side.',
      'Bring the other foot to meet it and tap.',
      'Step back the other way, swinging your arms.',
    ],
    cue: 'Easy on the joints. Add bigger arm swings to raise your heart rate.',
  ),

  // ---- Mobility flow ----------------------------------------------------
  Exercise(
    id: 'hamstring_scoop', name: 'Hamstring scoop', category: _mob,
    tracking: Tracking.seconds, pattern: MovementPattern.mobilityLower,
    muscles: 'Hamstrings, calves', stresses: {_back},
    steps: [
      'Stand tall and step one foot forward, toes lifted.',
      'Hinge forward with a flat back and sweep your hands toward your toes.',
      'Rise and alternate legs.',
    ],
    cue: 'Soft front knee. Fold from the hips, not the back.',
  ),
  Exercise(
    id: 'doorway_chest_stretch', name: 'Doorway chest stretch', category: _mob,
    tracking: Tracking.seconds, pattern: MovementPattern.mobilityUpper,
    muscles: 'Chest, front shoulders', stresses: {_shoulder},
    steps: [
      'Stand in a doorway with your forearms on the frame, elbows at shoulder height.',
      'Step one foot through until you feel a stretch across your chest.',
      'Hold and breathe.',
    ],
    cue: 'Stop short of pinching in your shoulders.',
  ),
  Exercise(
    id: 'shoulder_rolls', name: 'Shoulder rolls', category: _mob,
    tracking: Tracking.seconds, pattern: MovementPattern.mobilityUpper,
    muscles: 'Shoulders, upper traps',
    steps: [
      'Stand tall with your arms relaxed.',
      'Lift your shoulders up, roll them back and down.',
      'After half the time, reverse the direction.',
    ],
    cue: 'Big, slow circles. Let your neck stay loose.',
  ),
  Exercise(
    id: 'lunge_with_reach', name: 'Lunge with overhead reach', category: _mob,
    tracking: Tracking.seconds, perSide: true,
    pattern: MovementPattern.mobilityLower, muscles: 'Hip flexors, sides, spine',
    stresses: {_knee},
    steps: [
      'Step into a lunge.',
      'Reach the arm on the same side as your back leg overhead.',
      'Lean gently away from it and breathe, then switch.',
    ],
    cue: 'Tuck your tailbone to feel it in the front of your hip.',
  ),
  Exercise(
    id: 'walking_knee_hug', name: 'Walking knee hug', category: _mob,
    tracking: Tracking.seconds, pattern: MovementPattern.mobilityLower,
    muscles: 'Glutes, hips', stresses: {_knee},
    steps: [
      'Stand tall and step forward.',
      'Pull your back knee up and hug it to your chest.',
      'Step down and alternate.',
    ],
    cue: 'Stand tall on the supporting leg. Move slowly.',
  ),
  // ---- Fourth batch: tempo, variations, walking --------------------------
  Exercise(
    id: 'slow_step_down', name: 'Slow step-down', category: _str, difficulty: 2,
    perSide: true, pattern: MovementPattern.lunge, muscles: 'Quads, glutes',
    stresses: {_knee},
    steps: [
      'Stand on the bottom stair or a low sturdy step on one foot.',
      'Slowly lower the other heel to the floor for a count of three.',
      'Tap lightly, then rise back up.',
    ],
    cue: 'Keep your knee over your toes. Hold the rail for balance.',
  ),
  Exercise(
    id: 'tempo_squat', name: 'Tempo squat', category: _str, difficulty: 2,
    pattern: MovementPattern.squat, muscles: 'Quads, glutes',
    stresses: {_knee},
    steps: [
      'Stand with your feet shoulder-width apart.',
      'Lower for a slow count of three.',
      'Stand up at normal speed.',
    ],
    cue: 'Control the way down. Fewer slow reps beat many fast ones.',
  ),
  Exercise(
    id: 'narrow_squat', name: 'Narrow squat', category: _str,
    pattern: MovementPattern.squat, muscles: 'Quads, glutes',
    stresses: {_knee},
    steps: [
      'Stand with your feet close together.',
      'Sit your hips back and down as far as is comfortable.',
      'Press through your whole foot to stand.',
    ],
    cue: 'Keep your heels down and your chest up.',
  ),
  Exercise(
    id: 'single_leg_sit_to_stand', name: 'Single-leg sit-to-stand', category: _str,
    difficulty: 3, perSide: true, pattern: MovementPattern.squat,
    muscles: 'Quads, glutes, balance', stresses: {_knee},
    steps: [
      'Sit on a sturdy chair with one foot lifted slightly off the floor.',
      'Lean forward and stand using only the foot on the floor.',
      'Sit back down slowly.',
    ],
    cue: 'Use a higher seat or sit-to-stand first if this is too hard.',
  ),
  Exercise(
    id: 'glute_bridge_pulse', name: 'Glute bridge pulse', category: _str,
    pattern: MovementPattern.hinge, muscles: 'Glutes, hamstrings',
    steps: [
      'Lift into a glute bridge and stay at the top.',
      'Lower your hips a few inches, then drive them back up.',
      'Keep pulsing without resting on the floor.',
    ],
    cue: 'Squeeze your glutes at every top.',
  ),
  Exercise(
    id: 'pause_push_up', name: 'Pause push-up', category: _str, difficulty: 3,
    pattern: MovementPattern.horizontalPush, muscles: 'Chest, triceps, core',
    stresses: {_wrist, _shoulder},
    steps: [
      'Start in a high plank.',
      'Lower until your chest is just above the floor and hold for two seconds.',
      'Press up powerfully.',
    ],
    cue: 'Stay tight in the pause. Use your knees if you need to.',
  ),
  Exercise(
    id: 'staggered_push_up', name: 'Staggered push-up', category: _str, difficulty: 2,
    pattern: MovementPattern.horizontalPush, muscles: 'Chest, shoulders, core',
    stresses: {_wrist, _shoulder},
    steps: [
      'Start in a plank with one hand a few inches ahead of the other.',
      'Lower your chest, then press back up.',
      'Switch which hand is forward each set.',
    ],
    cue: 'Keep your hips square and your body in one line.',
  ),
  Exercise(
    id: 'incline_close_push_up', name: 'Incline close-grip push-up', category: _str,
    pattern: MovementPattern.horizontalPush, muscles: 'Triceps, chest',
    stresses: {_wrist},
    steps: [
      'Place your hands close together on a counter, table or sturdy sofa.',
      'Walk your feet back until your body is straight.',
      'Lower your chest to your hands, then press up.',
    ],
    cue: 'The higher the surface, the easier it is. Lower it as you get stronger.',
  ),
  Exercise(
    id: 'knee_close_push_up', name: 'Close-grip knee push-up', category: _str,
    pattern: MovementPattern.horizontalPush, muscles: 'Triceps, chest',
    stresses: {_wrist},
    steps: [
      'Kneel and place your hands close together under your chest.',
      'Keep a straight line from your knees to your head.',
      'Lower your chest, then press up.',
    ],
    cue: 'Keep your elbows tucked close to your ribs.',
  ),
  Exercise(
    id: 'slow_dead_bug', name: 'Slow dead bug', category: _core,
    pattern: MovementPattern.core, muscles: 'Deep abdominals',
    steps: [
      'Lie on your back with arms up and knees bent over your hips.',
      'Slowly lower the opposite arm and leg toward the floor.',
      'Return, then switch sides. Count three seconds each way.',
    ],
    cue: 'Your lower back stays pressed into the floor the whole time.',
  ),
  Exercise(
    id: 'leg_raise_hold', name: 'Leg raise hold', category: _core, difficulty: 2,
    tracking: Tracking.seconds, pattern: MovementPattern.core,
    muscles: 'Lower abdominals, hip flexors', stresses: {_back},
    steps: [
      'Lie on your back with your hands under your hips.',
      'Lift both legs until they point at the ceiling, then lower halfway.',
      'Hold there without letting your back arch.',
    ],
    cue: 'Bend your knees slightly or raise your feet higher to make it easier.',
  ),
  Exercise(
    id: 'bird_dog_crunch', name: 'Bird dog crunch', category: _core, difficulty: 2,
    pattern: MovementPattern.core, muscles: 'Core, glutes, shoulders',
    stresses: {_wrist, _knee},
    steps: [
      'Start on hands and knees, then extend one arm and the opposite leg.',
      'Draw that elbow and knee together under your body.',
      'Extend again and repeat, switching sides each set.',
    ],
    cue: 'Round your back slightly as they meet. Move slowly.',
  ),
  Exercise(
    id: 'slow_climbers', name: 'Slow mountain climbers', category: _core,
    tracking: Tracking.seconds, pattern: MovementPattern.core,
    muscles: 'Core, shoulders, hip flexors', stresses: {_wrist, _shoulder},
    steps: [
      'Start in a high plank.',
      'Bring one knee toward your chest, pause, then return.',
      'Alternate legs at a calm pace.',
    ],
    cue: 'Pausing at the top builds control and keeps impact low.',
  ),
  Exercise(
    id: 'speed_jacks', name: 'Speed jacks', category: _cardio, difficulty: 2,
    tracking: Tracking.seconds, impact: Impact.medium, stresses: {_knee, _ankle},
    pattern: MovementPattern.cardio, muscles: 'Heart, shoulders, legs',
    steps: [
      'Start with your feet together and arms by your sides.',
      'Perform quick jumping jacks at a fast, rhythmic pace.',
      'Stay light on the balls of your feet.',
    ],
    cue: 'Swap for half jacks or step jacks if landings feel heavy.',
  ),
  Exercise(
    id: 'boxing_rounds', name: 'Shadow boxing rounds', category: _cardio, difficulty: 2,
    tracking: Tracking.seconds, pattern: MovementPattern.cardio,
    muscles: 'Heart, shoulders, core',
    steps: [
      'Stand light on your feet with your fists up.',
      'Throw jabs, crosses and hooks in changing combinations.',
      'Keep moving your feet and stay relaxed.',
    ],
    cue: 'Breathe out with each punch. Keep your guard up.',
  ),
  Exercise(
    id: 'chin_tucks', name: 'Chin tucks', category: _mob,
    tracking: Tracking.seconds, pattern: MovementPattern.mobilityUpper,
    muscles: 'Deep neck muscles',
    steps: [
      'Sit or stand tall and look straight ahead.',
      'Glide your chin straight back, as if making a double chin.',
      'Hold for a moment, then release.',
    ],
    cue: 'A small, gentle movement. Keep your eyes level.',
  ),
  Exercise(
    id: 'brisk_walk', name: 'Brisk walk', category: _cardio,
    tracking: Tracking.seconds, pattern: MovementPattern.walk,
    muscles: 'Heart, legs',
    steps: [
      'Walk at a pace that raises your breathing but still lets you talk.',
      'Swing your arms and keep your shoulders relaxed.',
      'Walk around the room, hallway or outside.',
    ],
    cue: 'You should be able to talk in short sentences.',
  ),
  Exercise(
    id: 'cooldown_walk', name: 'Cool-down walk', category: _mob,
    tracking: Tracking.seconds, pattern: MovementPattern.walk,
    muscles: 'Heart, legs',
    steps: [
      'Walk slowly and breathe through your nose.',
      'Let your arms swing loosely.',
      'Gradually slow your pace until your breathing is calm.',
    ],
    cue: 'This lets your heart rate settle after hard work.',
  ),
];
