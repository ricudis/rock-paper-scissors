import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_rps/rps/profiles.dart';
import 'package:flutter_rps/rps/settings.dart';

void main() {
  test('RpsSettings save/load roundtrip', () async {
    SharedPreferences.setMockInitialValues({});

    await RpsSettings.saveSetup(
      gender: OpponentGender.male,
      mode: RpsMode.firstTo5,
      archetype: OpponentArchetype.copycat,
      opponentName: 'Alex',
    );

    final loaded = await RpsSettings.loadSetup();
    expect(loaded, isNotNull);
    expect(loaded!.gender, OpponentGender.male);
    expect(loaded.mode, RpsMode.firstTo5);
    expect(loaded.archetype, OpponentArchetype.copycat);
    expect(loaded.opponentName, 'Alex');
  });

  test('RpsSettingsV2 save/load roundtrip', () async {
    SharedPreferences.setMockInitialValues({});

    await RpsSettingsV2.save(
      selectionType: SetupSelectionType.saved,
      savedName: 'Alex',
      newNameHint: '',
      gender: OpponentGender.female,
      mode: RpsMode.endless,
    );

    final loaded = await RpsSettingsV2.load();
    expect(loaded, isNotNull);
    expect(loaded!.selectionType, SetupSelectionType.saved);
    expect(loaded.savedName, 'Alex');
    expect(loaded.gender, OpponentGender.female);
    expect(loaded.mode, RpsMode.endless);
  });
}

