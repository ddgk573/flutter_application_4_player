import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_application_4_player/core/app_state.dart';
import 'package:flutter_application_4_player/core/constants/themes.dart';
import 'package:flutter_application_4_player/features/player/audio_handler.dart';
import 'package:flutter_application_4_player/screens/settings_screen.dart';
import 'package:flutter_application_4_player/screens/player_screen.dart';
import 'package:flutter_application_4_player/screens/play_list_screen.dart';
import 'package:flutter_application_4_player/widgets/mini_player.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadSwipeSettings();
  await initAudioService();
  runApp(const MyApp());
  if (Platform.isAndroid) unawaited(Permission.notification.request());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, currentMode, _) {
        return MaterialApp(
          scaffoldMessengerKey: scaffoldMessengerKey,
          title: 'Музыкальный плеер',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: currentMode,
          home: const MyHomePage(),
        );
      },
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final List<Widget> _screen = const [
    PlayListScreen(),
    PlayerScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: currentTab,
      builder: (context, index, _) {
        return Scaffold(
          body: Column(
            children: [
              Expanded(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: (MediaQuery.sizeOf(context).height * 0.03).clamp(
                        16.0,
                        60.0,
                      ),
                    ),
                    child: _screen[index],
                  ),
                ),
              ),
              if (index != kPlayerTab) const MiniPlayer(),
            ],
          ),
          bottomNavigationBar: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: index,
            backgroundColor: Theme.of(context).colorScheme.inversePrimary,
            onTap: (i) => currentTab.value = i,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.library_music),
                label: 'Плейлисты',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.play_circle_fill),
                label: 'Плеер',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.settings),
                label: 'Настройки',
              ),
            ],
          ),
        );
      },
    );
  }
}
