import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/library_service.dart';
import '../theme/glass_theme.dart';
import '../widgets/aurora_background.dart';
import '../widgets/glass_surface.dart';
import '../widgets/mini_player.dart';
import 'albums_screen.dart';
import 'library_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  static const List<Widget> _pages = <Widget>[
    LibraryScreen(),
    AlbumsScreen(),
    SearchScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final LibraryService lib = context.read<LibraryService>();
      if (lib.status == LibraryStatus.idle) lib.scan();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuroraBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: Stack(
          children: <Widget>[
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: GlassTheme.normal,
                switchInCurve: GlassTheme.easeOut,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (Widget child, Animation<double> a) {
                  return FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.02),
                        end: Offset.zero,
                      ).animate(a),
                      child: child,
                    ),
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey<int>(_index),
                  child: _pages[_index],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const MiniPlayer(),
                  _GlassTabBar(
                    index: _index,
                    onChanged: (int i) => setState(() => _index = i),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassTabBar extends StatelessWidget {
  const _GlassTabBar({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const List<_TabSpec> _tabs = <_TabSpec>[
    _TabSpec(Icons.library_music_rounded, 'Songs'),
    _TabSpec(Icons.album_rounded, 'Albums'),
    _TabSpec(Icons.search_rounded, 'Search'),
    _TabSpec(Icons.tune_rounded, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, 10 + bottomInset * 0.35),
      child: GlassSurface(
        radius: GlassTheme.radiusLg,
        blur: GlassTheme.blurHeavy,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Row(
          children: List<Widget>.generate(_tabs.length, (int i) {
            final bool active = i == index;
            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: GlassTheme.normal,
                  curve: GlassTheme.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(GlassTheme.radiusMd),
                    gradient: active
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: <Color>[
                              GlassTheme.accent.withValues(alpha: 0.30),
                              GlassTheme.accentAlt.withValues(alpha: 0.16),
                            ],
                          )
                        : null,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      AnimatedScale(
                        scale: active ? 1.0 : 0.92,
                        duration: GlassTheme.normal,
                        curve: GlassTheme.easeOut,
                        child: Icon(
                          _tabs[i].icon,
                          size: 21,
                          color: active
                              ? GlassTheme.textPrimary
                              : GlassTheme.textTertiary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      AnimatedDefaultTextStyle(
                        duration: GlassTheme.normal,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                          letterSpacing: 0.2,
                          color: active
                              ? GlassTheme.textPrimary
                              : GlassTheme.textTertiary,
                        ),
                        child: Text(_tabs[i].label),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _TabSpec {
  const _TabSpec(this.icon, this.label);
  final IconData icon;
  final String label;
}
