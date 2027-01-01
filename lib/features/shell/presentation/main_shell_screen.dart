import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/providers.dart';
import '../../../services/session_tracker_service.dart';
import '../providers/shell_tabs_provider.dart';
import '../../../shared/widgets/app_backdrop.dart';
import '../../../shared/widgets/editorial.dart';

class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _NavItem {
  const _NavItem(this.icon, this.activeIcon, this.label, this.route);
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String route;
}

class _MainShellScreenState extends ConsumerState<MainShellScreen>
    with WidgetsBindingObserver {
  late int _index;
  SessionTrackerService? _sessionTracker;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    WidgetsBinding.instance.addObserver(this);
    final SessionTrackerService tracker = ref.read(sessionTrackerServiceProvider);
    tracker.startSession();
    _sessionTracker = tracker;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sessionTracker?.flushSession();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _sessionTracker?.startSession();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _sessionTracker?.flushSession();
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = ref.watch(shellTabsProvider);
    final AppStrings s = ref.watch(appStringsProvider);
    final bool reduceMotion = MediaQuery.of(context).disableAnimations;
    final List<_NavItem> localizedItems = <_NavItem>[
      _NavItem(Icons.home_outlined, Icons.home, s.tabHome, '/tab/home'),
      _NavItem(Icons.library_music_outlined, Icons.library_music, s.tabSongs, '/tab/songs'),
      _NavItem(Icons.menu_book_outlined, Icons.menu_book, s.tabBible, '/tab/bible'),
      _NavItem(Icons.insights_outlined, Icons.insights, s.tabJourney, '/tab/journey'),
    ];

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: AnimatedSwitcher(
          duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
          child: Align(
            key: ValueKey<String>('${s.lang.name}-$_index'),
            alignment: Alignment.centerLeft,
            child: Text(
              _index == 0 ? s.appTitle : localizedItems[_index].label,
              style: Theme.of(context).appBarTheme.titleTextStyle?.copyWith(
                    fontStyle: s.isHi ? FontStyle.normal : FontStyle.italic,
                  ),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => ref.read(appLanguageControllerProvider.notifier).toggle(),
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 36),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            child: Text(
              s.switchBadge,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          IconButton(
            tooltip: s.searchTooltip,
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            tooltip: s.settingsTooltip,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: AppBackdrop(
        child: AnimatedSwitcher(
          duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (Widget child, Animation<double> anim) {
            if (reduceMotion) return child;
            final Animation<Offset> slide = Tween<Offset>(
              begin: const Offset(0, 0.015),
              end: Offset.zero,
            ).animate(anim);
            return FadeTransition(
              opacity: anim,
              child: SlideTransition(position: slide, child: child),
            );
          },
          child: KeyedSubtree(
            key: ValueKey<int>(_index),
            child: tabs[_index],
          ),
        ),
      ),
      bottomNavigationBar: _ClayNavBar(
        items: localizedItems,
        index: _index,
        onSelect: (int idx) {
          if (idx == _index) return;
          setState(() => _index = idx);
          context.go(localizedItems[idx].route);
        },
      ),
    );
  }
}

/// Floating rounded pill nav — mirrors the dashboard-web prototype's
/// `.sv-nav` bar, with the Songs tab rendered as an emphasized circular hub.
class _ClayNavBar extends StatelessWidget {
  const _ClayNavBar({
    required this.items,
    required this.index,
    required this.onSelect,
  });

  final List<_NavItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  static const Color _primary = Color(0xFF93452B);
  static const Color _cream = Color(0xFFFDF7F2);

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool highContrast = MediaQuery.of(context).highContrast;
    final bool reduceMotion = MediaQuery.of(context).disableAnimations;
    final Color inactive = isDark ? const Color(0xFFD8C6BA) : const Color(0xFF6B534B);
    final Color active = isDark ? const Color(0xFFE39E84) : _primary;

    // Liquid Glass discipline: blur only on the floating functional nav bar.
    // Falls back to an opaque surface when High Contrast is enabled.
    final Color glassFill = highContrast
        ? (isDark ? const Color(0xFF231814) : _cream)
        : (isDark ? const Color(0xFF231814).withValues(alpha: 0.74) : _cream.withValues(alpha: 0.76));
    final Color glassBorder = highContrast
        ? active.withValues(alpha: 0.45)
        : (isDark ? Colors.white.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.65));

    Widget bar = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: glassFill,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: glassBorder, width: 1),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: isDark ? Colors.black.withValues(alpha: 0.36) : _primary.withValues(alpha: 0.14),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: List<Widget>.generate(items.length, (int i) {
          final bool selected = i == index;
          final bool emphasized = items[i].route == '/tab/songs';

          if (emphasized) {
            return Expanded(
              child: Semantics(
                button: true,
                selected: selected,
                label: items[i].label,
                child: InkWell(
                  onTap: () => onSelect(i),
                  borderRadius: BorderRadius.circular(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: AnimatedContainer(
                      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      decoration: BoxDecoration(
                        color: selected
                            ? active.withValues(alpha: isDark ? 0.18 : 0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected ? _primary : _primary.withValues(alpha: isDark ? 0.24 : 0.14),
                            ),
                            child: Icon(
                              selected ? items[i].activeIcon : items[i].icon,
                              color: selected ? Colors.white : active,
                              size: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: EyebrowLabel(
                              items[i].label,
                              fontSize: 11,
                              color: selected ? active : inactive,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          return Expanded(
            child: Semantics(
              button: true,
              selected: selected,
              label: items[i].label,
              child: InkWell(
                onTap: () => onSelect(i),
                borderRadius: BorderRadius.circular(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: AnimatedContainer(
                    duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected ? active.withValues(alpha: isDark ? 0.18 : 0.12) : Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        SizedBox(
                          height: 28,
                          child: Center(
                            child: Icon(
                              selected ? items[i].activeIcon : items[i].icon,
                              size: 21,
                              color: selected ? active : inactive,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: EyebrowLabel(
                            items[i].label,
                            fontSize: 11,
                            color: selected ? active : inactive,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );

    if (!highContrast) {
      bar = ClipRRect(
        borderRadius: BorderRadius.circular(100),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: bar,
        ),
      );
    }

    final Color surfaceBg = Theme.of(context).colorScheme.surface;

    return SafeArea(
      top: false,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              surfaceBg.withValues(alpha: 0.0),
              surfaceBg.withValues(alpha: 0.65),
              surfaceBg.withValues(alpha: 0.90),
            ],
            stops: const <double>[0.0, 0.55, 1.0],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          child: bar,
        ),
      ),
    );
  }
}
