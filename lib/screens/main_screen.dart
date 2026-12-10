import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'home_tab.dart';
import 'territory_list_screen.dart';
import 'card_tab.dart';
import 'reports_tab.dart';
import 'settings_tab.dart';
import '../config/app_localizations.dart';
import '../design/glass.dart';
import '../design/tokens.dart';

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  int _currentIndex = 0;

  static const List<Widget> _screens = [
    HomeTab(),
    TerritoryListScreen(),
    CardTab(),
    ReportsTab(),
    SettingsTab(),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    // As abas usam fundo transparente para mostrar o fundo ambiente.
    final tabTheme = theme.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      appBarTheme:
          theme.appBarTheme.copyWith(backgroundColor: Colors.transparent),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: theme.appBarTheme.systemOverlayStyle ?? SystemUiOverlayStyle.dark,
      child: AmbientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: true,
          body: Theme(
            data: tabTheme,
            child: AnimatedSwitcher(
              duration: Motion.medium,
              switchInCurve: Motion.spring,
              switchOutCurve: Curves.easeOut,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: ScaleTransition(
                  scale: Tween(begin: 0.985, end: 1.0).animate(anim),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey(_currentIndex),
                child: _screens[_currentIndex],
              ),
            ),
          ),
          bottomNavigationBar: GlassTabBar(
            currentIndex: _currentIndex,
            onChanged: (i) => setState(() => _currentIndex = i),
            items: [
              GlassTabItem(
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
                label: l10n.home,
              ),
              GlassTabItem(
                icon: Icons.map_outlined,
                selectedIcon: Icons.map_rounded,
                label: l10n.territories,
              ),
              GlassTabItem(
                icon: Icons.style_outlined,
                selectedIcon: Icons.style_rounded,
                label: l10n.card,
              ),
              GlassTabItem(
                icon: Icons.insights_outlined,
                selectedIcon: Icons.insights_rounded,
                label: l10n.reports,
              ),
              GlassTabItem(
                icon: Icons.settings_outlined,
                selectedIcon: Icons.settings_rounded,
                label: l10n.settings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
