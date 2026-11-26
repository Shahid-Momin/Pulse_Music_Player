import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'providers/discover_provider.dart';
import 'providers/music_provider.dart';
import 'providers/search_provider.dart';
import 'screens/app_shell.dart';
import 'services/audio_service.dart';
import 'services/itunes_service.dart';
import 'services/storage_service.dart';
import 'screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: PulseColors.bg,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  final prefs = await SharedPreferences.getInstance();
  final storage = StorageService(prefs);
  final itunes = ITunesService();

  final engine = JustAudioEngine();
  await engine.init();

  final music = MusicProvider(engine: engine, storage: storage);
  await music.init();

  final search = SearchProvider(searcher: itunes, storage: storage);
  final discover = DiscoverProvider(itunes)..load();

  runApp(PulseApp(music: music, search: search, discover: discover));
}

class PulseApp extends StatelessWidget {
  const PulseApp({
    super.key,
    required this.music,
    required this.search,
    required this.discover,
  });

  final MusicProvider music;
  final SearchProvider search;
  final DiscoverProvider discover;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<MusicProvider>.value(value: music),
        ChangeNotifierProvider<SearchProvider>.value(value: search),
        ChangeNotifierProvider<DiscoverProvider>.value(value: discover),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: const PulseSplashScreen(),
      ),
    );
  }
}
