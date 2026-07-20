import 'package:hive/hive.dart';

/// Snapshot of a user's cognitive profile at a point in time.
class ProfileSnapshot extends HiveObject {
  final DateTime date;
  final int attention;
  final int memory;
  final int reaction;
  final int inhibition;
  final int focus;
  final int concentration;

  ProfileSnapshot({
    required this.date,
    required this.attention,
    required this.memory,
    required this.reaction,
    required this.inhibition,
    required this.focus,
    this.concentration = 0,
  });

  double get overall =>
      (attention + memory + reaction + inhibition + focus + concentration) /
      6.0;
}

class ProfileSnapshotAdapter extends TypeAdapter<ProfileSnapshot> {
  @override
  final int typeId = 204;

  @override
  ProfileSnapshot read(BinaryReader reader) {
    final map = reader.readMap().cast<int, dynamic>();
    return ProfileSnapshot(
      date: DateTime.fromMillisecondsSinceEpoch(map[0] as int),
      attention: map[1] as int,
      memory: map[2] as int,
      reaction: map[3] as int,
      inhibition: map[4] as int,
      focus: map[5] as int,
      concentration: map[6] as int? ?? 0,
    );
  }

  @override
  void write(BinaryWriter writer, ProfileSnapshot obj) {
    writer.writeMap({
      0: obj.date.millisecondsSinceEpoch,
      1: obj.attention,
      2: obj.memory,
      3: obj.reaction,
      4: obj.inhibition,
      5: obj.focus,
      6: obj.concentration,
    });
  }
}

/// Current cognitive profile with history.
class CognitiveProfile extends HiveObject {
  int attention;
  int memory;
  int reaction;
  int inhibition;
  int focus;
  int concentration;
  DateTime lastUpdated;

  /// Weekly snapshots for trend chart (keeps max 12 weeks)
  List<ProfileSnapshot> weeklyHistory;

  /// Number of `_doRecompute` passes that have updated this profile.
  /// Used by the smoother to pick a fast-rise (0.3/0.7) blend during
  /// the first few sessions, then settle into a steady 0.5/0.5 blend.
  int readings;

  CognitiveProfile({
    this.attention = 0,
    this.memory = 0,
    this.reaction = 0,
    this.inhibition = 0,
    this.focus = 0,
    this.concentration = 0,
    this.readings = 0,
  }) : lastUpdated = DateTime.now(),
       weeklyHistory = [];

  double get overall =>
      (attention + memory + reaction + inhibition + focus + concentration) /
      6.0;

  /// Key of the highest-scoring dimension; "" when nothing is scored.
  /// Used to render the primary dimension card on the profile screen
  /// for free users and to label achievement milestones.
  String get primaryDimension {
    final map = <String, int>{
      'attention': attention,
      'memory': memory,
      'reaction': reaction,
      'inhibition': inhibition,
      'focus': focus,
      'concentration': concentration,
    };
    final entries = map.entries.where((e) => e.value > 0).toList();
    if (entries.isEmpty) return '';
    entries.sort((a, b) => b.value.compareTo(a.value));
    return entries.first.key;
  }
}

class CognitiveProfileAdapter extends TypeAdapter<CognitiveProfile> {
  @override
  final int typeId = 205;

  @override
  CognitiveProfile read(BinaryReader reader) {
    final map = reader.readMap().cast<int, dynamic>();
    final prof = CognitiveProfile();
    prof.attention = map[1] as int? ?? 0;
    prof.memory = map[2] as int? ?? 0;
    prof.reaction = map[3] as int? ?? 0;
    prof.inhibition = map[4] as int? ?? 0;
    prof.focus = map[5] as int? ?? 0;
    prof.concentration = map[9] as int? ?? 0;
    prof.lastUpdated = map[6] != null
        ? DateTime.fromMillisecondsSinceEpoch(map[6] as int)
        : DateTime.now();
    prof.weeklyHistory = (map[7] as List?)?.cast<ProfileSnapshot>() ?? [];
    prof.readings = map[8] as int? ?? 0;
    return prof;
  }

  @override
  void write(BinaryWriter writer, CognitiveProfile obj) {
    writer.writeMap({
      1: obj.attention,
      2: obj.memory,
      3: obj.reaction,
      4: obj.inhibition,
      5: obj.focus,
      6: obj.lastUpdated.millisecondsSinceEpoch,
      7: obj.weeklyHistory,
      8: obj.readings,
      9: obj.concentration,
    });
  }
}

/// Mapping: which game modes contribute to which dimensions.
class DimensionWeights {
  /// Each entry: list of (gameMode, weight)
  static const attentionWeights = <String, double>{
    'quickTap': 0.4,
    'visualSearch': 0.3,
    'focusTrack': 0.3,
  };

  static const memoryWeights = <String, double>{'dualNBack': 1.0};

  static const reactionWeights = <String, double>{
    'quickTap': 0.5,
    'colorClash': 0.5,
  };

  static const inhibitionWeights = <String, double>{'colorClash': 1.0};

  static const focusWeights = <String, double>{
    'focusTrack': 0.6,
    'visualSearch': 0.4,
  };

  /// Get the dimension key for a mode's primary contribution.
  static String primaryDimensionFor(String modeKey) {
    const map = <String, String>{
      'quickTap': 'attention',
      'colorClash': 'inhibition',
      'dualNBack': 'memory',
      'visualSearch': 'focus',
      'focusTrack': 'focus',
      'schulteGrid': 'concentration',
    };
    return map[modeKey] ?? 'attention';
  }
}
