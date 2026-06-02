import 'package:shared_preferences/shared_preferences.dart';

import 'profiles.dart';

enum SetupSelectionType { saved, newOpponent, anonymous }

class RpsSettings {
  static const _genderKey = 'wtc:rps:settings:gender:v1';
  static const _modeKey = 'wtc:rps:settings:mode:v1';
  static const _archetypeKey = 'wtc:rps:settings:archetype:v1';
  static const _nameKey = 'wtc:rps:settings:opponentName:v1';

  static Future<void> saveSetup({
    required OpponentGender gender,
    required RpsMode mode,
    required OpponentArchetype archetype,
    required String opponentName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_genderKey, gender.name);
    await prefs.setString(_modeKey, mode.name);
    await prefs.setString(_archetypeKey, archetype.name);
    await prefs.setString(_nameKey, opponentName);
  }

  static Future<({OpponentGender gender, RpsMode mode, OpponentArchetype archetype, String opponentName})?>
      loadSetup() async {
    final prefs = await SharedPreferences.getInstance();
    final gRaw = prefs.getString(_genderKey);
    final mRaw = prefs.getString(_modeKey);
    final aRaw = prefs.getString(_archetypeKey);
    final name = prefs.getString(_nameKey) ?? '';

    if (gRaw == null || mRaw == null || aRaw == null) return null;

    final gender = OpponentGender.values.where((e) => e.name == gRaw).cast<OpponentGender?>().firstWhere(
          (e) => e != null,
          orElse: () => null,
        );
    final mode = RpsMode.values.where((e) => e.name == mRaw).cast<RpsMode?>().firstWhere(
          (e) => e != null,
          orElse: () => null,
        );
    final archetype = OpponentArchetype.values.where((e) => e.name == aRaw).cast<OpponentArchetype?>().firstWhere(
          (e) => e != null,
          orElse: () => null,
        );

    if (gender == null || mode == null || archetype == null) return null;
    return (gender: gender, mode: mode, archetype: archetype, opponentName: name);
  }
}

class RpsSettingsV2Snapshot {
  final SetupSelectionType selectionType;
  final String? savedName;
  final String newNameHint;
  final OpponentGender gender;
  final RpsMode mode;

  const RpsSettingsV2Snapshot({
    required this.selectionType,
    required this.savedName,
    required this.newNameHint,
    required this.gender,
    required this.mode,
  });
}

class RpsSettingsV2 {
  static const _selectionTypeKey = 'wtc:rps:settings:selectionType:v2';
  static const _savedNameKey = 'wtc:rps:settings:savedName:v2';
  static const _newNameHintKey = 'wtc:rps:settings:newNameHint:v2';
  static const _genderKey = 'wtc:rps:settings:gender:v2';
  static const _modeKey = 'wtc:rps:settings:mode:v2';

  static Future<void> save({
    required SetupSelectionType selectionType,
    required String? savedName,
    required String newNameHint,
    required OpponentGender gender,
    required RpsMode mode,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_selectionTypeKey, selectionType.name);
    if (savedName != null && savedName.trim().isNotEmpty) {
      await prefs.setString(_savedNameKey, savedName.trim());
    } else {
      await prefs.remove(_savedNameKey);
    }
    await prefs.setString(_newNameHintKey, newNameHint);
    await prefs.setString(_genderKey, gender.name);
    await prefs.setString(_modeKey, mode.name);
  }

  static Future<RpsSettingsV2Snapshot?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final typeRaw = prefs.getString(_selectionTypeKey);
    final genderRaw = prefs.getString(_genderKey);
    final modeRaw = prefs.getString(_modeKey);
    if (typeRaw == null || genderRaw == null || modeRaw == null) return _migrateFromV1();

    final type = SetupSelectionType.values.where((e) => e.name == typeRaw).cast<SetupSelectionType?>().firstWhere(
          (e) => e != null,
          orElse: () => null,
        );
    final gender = OpponentGender.values.where((e) => e.name == genderRaw).cast<OpponentGender?>().firstWhere(
          (e) => e != null,
          orElse: () => null,
        );
    final mode = RpsMode.values.where((e) => e.name == modeRaw).cast<RpsMode?>().firstWhere(
          (e) => e != null,
          orElse: () => null,
        );
    if (type == null || gender == null || mode == null) return _migrateFromV1();

    return RpsSettingsV2Snapshot(
      selectionType: type,
      savedName: prefs.getString(_savedNameKey),
      newNameHint: prefs.getString(_newNameHintKey) ?? '',
      gender: gender,
      mode: mode,
    );
  }

  static Future<RpsSettingsV2Snapshot?> _migrateFromV1() async {
    final old = await RpsSettings.loadSetup();
    if (old == null) return null;

    // v1 stored archetype; v2 does not. Treat non-empty name as "newOpponent" hint.
    final sel = old.opponentName.trim().isNotEmpty ? SetupSelectionType.newOpponent : SetupSelectionType.anonymous;
    final snapshot = RpsSettingsV2Snapshot(
      selectionType: sel,
      savedName: null,
      newNameHint: old.opponentName,
      gender: old.gender,
      mode: old.mode,
    );

    // Persist to v2 keys for future loads.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_selectionTypeKey, snapshot.selectionType.name);
    await prefs.setString(_newNameHintKey, snapshot.newNameHint);
    await prefs.setString(_genderKey, snapshot.gender.name);
    await prefs.setString(_modeKey, snapshot.mode.name);
    return snapshot;
  }
}

