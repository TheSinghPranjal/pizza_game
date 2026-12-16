import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'core/audio/audio_service.dart';
import 'features/ingredients/data/asset_catalog_repository.dart';
import 'features/restaurant/data/save_game_manager.dart';
import 'features/update/data/update_source.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const ['Mali font'], await rootBundle.loadString('assets/fonts/Mali-OFL.txt'));
    yield LicenseEntryWithLineBreaks(const ['Chewy font'], await rootBundle.loadString('assets/fonts/Chewy-LICENSE.txt'));
  });
  final (catalog, store) = await (const AssetCatalogRepository().load(), _openStore()).wait;
  runApp(
    ProviderScope(
      overrides: [
        catalogProvider.overrideWithValue(catalog),
        saveProvider.overrideWithValue(SaveGameManager(store)),
        audioProvider.overrideWithValue(DeviceAudio()),
        if (updateConfigUrl.isNotEmpty) updateSourceProvider.overrideWithValue(const WebUpdateSource(updateConfigUrl)),
      ],
      child: const PizzaShopApp(),
    ),
  );
}

/// Falls back to memory if the device refuses storage, so the game still opens.
Future<KeyValueStore> _openStore() async {
  try {
    if (!kIsWeb) Hive.init((await getApplicationSupportDirectory()).path);
    return HiveStore(await Hive.openBox<String>('pizza_shop'));
  } catch (e) {
    debugPrint('Saving is unavailable: $e');
    return MemoryStore();
  }
}
