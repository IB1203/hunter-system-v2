/// Small data classes for lift logging, body measurements and saved routines.
/// Kept free of other imports so models.dart can use them.

/// One logged set of a weighted exercise. Weight is always stored in kg.
class LiftEntry {
  const LiftEntry({required this.date, required this.kg, required this.reps});

  final String date;
  final double kg;
  final int reps;

  /// Estimated one-rep max (Epley formula), a fair way to compare sets.
  double get e1rm => reps <= 1 ? kg : kg * (1 + reps.clamp(1, 20) / 30);

  Map<String, dynamic> toJson() => {'date': date, 'kg': kg, 'reps': reps};

  factory LiftEntry.fromJson(Map<String, dynamic> j) => LiftEntry(
        date: j['date'] as String,
        kg: (j['kg'] as num).toDouble(),
        reps: j['reps'] as int,
      );
}

/// A body measurement for one day.
class Measurement {
  const Measurement({required this.date, this.weightKg, this.waistCm});

  final String date;
  final double? weightKg;
  final double? waistCm;

  Map<String, dynamic> toJson() => {'date': date, 'weightKg': weightKg, 'waistCm': waistCm};

  factory Measurement.fromJson(Map<String, dynamic> j) => Measurement(
        date: j['date'] as String,
        weightKg: (j['weightKg'] as num?)?.toDouble(),
        waistCm: (j['waistCm'] as num?)?.toDouble(),
      );
}

class RoutineItem {
  RoutineItem({required this.exerciseId, this.sets = 3, this.target = 10});

  String exerciseId;
  int sets;

  /// Reps, or seconds for timed exercises.
  int target;

  Map<String, dynamic> toJson() => {'exerciseId': exerciseId, 'sets': sets, 'target': target};

  factory RoutineItem.fromJson(Map<String, dynamic> j) => RoutineItem(
        exerciseId: j['exerciseId'] as String,
        sets: j['sets'] as int? ?? 3,
        target: j['target'] as int? ?? 10,
      );
}

/// A workout the player built themselves.
class Routine {
  Routine({required this.id, required this.name, List<RoutineItem>? items})
      : items = items ?? [];

  final String id;
  String name;
  List<RoutineItem> items;

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'items': items.map((i) => i.toJson()).toList()};

  factory Routine.fromJson(Map<String, dynamic> j) => Routine(
        id: j['id'] as String,
        name: j['name'] as String? ?? 'My routine',
        items: [
          for (final i in (j['items'] as List? ?? const []))
            RoutineItem.fromJson(Map<String, dynamic>.from(i as Map)),
        ],
      );
}
