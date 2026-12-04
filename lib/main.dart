import 'package:flutter/material.dart';

import 'characters/character_art.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'services/notification_service.dart';
import 'services/storage.dart';
import 'theme/hanok_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await Storage.open();
  await CharacterArt.load();
  await NotificationService.instance.init();
  runApp(UnseApp(storage: storage));
}

class UnseApp extends StatelessWidget {
  final Storage storage;
  const UnseApp({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'K-pop idol 운세',
      debugShowCheckedModeBanner: false,
      theme: buildHanokTheme(),
      home: storage.profile == null
          ? ProfileScreen(storage: storage, isFirstRun: true)
          : HomeScreen(storage: storage),
    );
  }
}
