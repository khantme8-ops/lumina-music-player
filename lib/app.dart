import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'screens/home_screen.dart';
import 'services/library_service.dart';
import 'services/player_service.dart';
import 'theme/glass_theme.dart';

class LuminaApp extends StatelessWidget {
  const LuminaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: <SingleChildWidget>[
        ChangeNotifierProvider<LibraryService>(create: (_) => LibraryService()),
        ChangeNotifierProvider<PlayerService>(create: (_) => PlayerService()),
      ],
      child: MaterialApp(
        title: 'Lumina',
        debugShowCheckedModeBanner: false,
        theme: GlassTheme.themeData(),
        home: const HomeScreen(),
      ),
    );
  }
}
