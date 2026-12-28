import 'package:flutter/material.dart';

import 'activity_screen.dart';
import 'ai_health_screen.dart';
import 'dashboard_screen.dart';
import 'device_screen.dart';
import 'nearby_screen.dart';
import 'profile_screen.dart';
import 'vitals_screen.dart';

class _Dest {
  final String title;
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const _Dest(
      this.title,
      this.label,
      this.icon,
      this.selectedIcon,
      );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;

  static const dests = [
    _Dest(
      'Dashboard',
      'Home',
      Icons.home_outlined,
      Icons.home_rounded,
    ),
    _Dest(
      'Vitals',
      'Vitals',
      Icons.monitor_heart_outlined,
      Icons.monitor_heart_rounded,
    ),
    _Dest(
      'Activity',
      'Activity',
      Icons.directions_run_outlined,
      Icons.directions_run_rounded,
    ),
    _Dest(
      'AI Health',
      'AI Health',
      Icons.auto_awesome_outlined,
      Icons.auto_awesome_rounded,
    ),
    _Dest(
      'Nearby',
      'Nearby',
      Icons.location_on_outlined,
      Icons.location_on_rounded,
    ),
    _Dest(
      'Device',
      'Device',
      Icons.watch_outlined,
      Icons.watch_rounded,
    ),
    _Dest(
      'Profile',
      'Profile',
      Icons.person_outline_rounded,
      Icons.person_rounded,
    ),
  ];

  static const barIndices = [0, 1, 2, 3, 4];
  final Map<int, Widget> _pages = {};

  @override
  void initState() {
    super.initState();
    _pages[0] = _createPage(0);
  }

  Widget _createPage(int i) {
    switch (i) {
      case 0:
        return DashboardScreen(onNavigate: go);

      case 1:
        return const VitalsScreen();

      case 2:
        return const ActivityScreen();

      case 3:
        return const AiHealthScreen();

      case 4:
        return const NearbyScreen();

      case 5:
        return const DeviceScreen();

      case 6:
        return const ProfileScreen();

      default:
        return const SizedBox.shrink();
    }
  }

  void go(int i) {
    if (i < 0 || i >= dests.length || i == index) {
      return;
    }

    setState(() {
      _pages.putIfAbsent(i, () => _createPage(i));
      index = i;
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 700;

    return PopScope(
      canPop: index == 0,

      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && index != 0) {
          go(0);
        }
      },

      child: Scaffold(
        appBar: _buildAppBar(context),

        drawer: isWide ? null : _buildDrawer(context),

        body: SafeArea(
          child: Row(
            children: [
              if (isWide) ...[
                _buildNavigationRail(context),

                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                ),
              ],

              Expanded(
                child: IndexedStack(
                  index: index,
                  children: List.generate(
                    dests.length,
                        (i) => TickerMode(
                      enabled: i == index,
                      child: _pages[i] ??
                          const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        bottomNavigationBar: isWide
            ? null
            : _buildBottomNavigation(context),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
      BuildContext context,
      ) {
    final colors = Theme.of(context).colorScheme;

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 8,

      title: Text(
        index == 0 ? 'HealthSync AI' : dests[index].title,
        style: const TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
      ),

      actions: [
        IconButton(
          tooltip: 'Connected device',
          onPressed: () => go(5),
          icon: Icon(
            Icons.bluetooth_rounded,
            color: index == 5
                ? colors.primary
                : colors.onSurfaceVariant,
          ),
        ),

        const SizedBox(width: 4),

        IconButton(
          tooltip: 'Profile and settings',
          onPressed: () => go(6),

          icon: CircleAvatar(
            radius: 18,
            backgroundColor: colors.primaryContainer,
            child: Icon(
              Icons.person_rounded,
              size: 22,
              color: colors.onPrimaryContainer,
            ),
          ),
        ),

        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildDrawer(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return NavigationDrawer(
      selectedIndex: index,

      onDestinationSelected: (i) {
        Navigator.of(context).pop();
        go(i);
      },

      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            20, 24, 20, 24,
          ),

          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.primary,
                  Color.lerp(
                    colors.primary,
                    colors.surface,
                    0.15,
                  )!,
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: colors.primary.withValues(alpha: 0.18),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: colors.onPrimary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: colors.onPrimary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Icon(
                    Icons.monitor_heart_rounded,
                    size: 36,
                    color: colors.onPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HealthSync AI',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.7,
                          color: colors.onPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Your smart health companion',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                          color: colors.onPrimary.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const Divider(indent: 20, endIndent: 20),

        _sectionTitle(context, 'HEALTH & WELLNESS'),

        for (int i = 0; i < 5; i++)
          NavigationDrawerDestination(
            icon: Icon(dests[i].icon),
            selectedIcon: Icon(dests[i].selectedIcon),
            label: Text(dests[i].title),
          ),

        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Divider(indent: 20, endIndent: 20),
        ),

        _sectionTitle(context, 'PREFERENCES'),

        for (int i = 5; i < dests.length; i++)
          NavigationDrawerDestination(
            icon: Icon(dests[i].icon),
            selectedIcon: Icon(dests[i].selectedIcon),
            label: Text(dests[i].title),
          ),

        const SizedBox(height: 24),
      ],
    );
  }

  Widget _sectionTitle(
      BuildContext context,
      String title,
      ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        28, 16, 16, 8,
      ),

      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: Theme.of(context)
              .colorScheme
              .onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildBottomNavigation(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Container(
        height: 76,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: 0.5),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: isDark ? 0.20 : 0.08,
              ),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: colors.surface,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              for (final i in barIndices)
                Expanded(
                  child: _buildNavItem(
                    context,
                    i,
                    index == i,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
      BuildContext context,
      int i,
      bool selected,
      ) {
    final colors = Theme.of(context).colorScheme;
    final dest = dests[i];

    final foreground = selected
        ? colors.primary
        : colors.onSurfaceVariant;

    return Semantics(
      selected: selected,
      button: true,
      label: dest.title,
      child: Tooltip(
        message: dest.title,
        child: InkWell(
          onTap: () => go(i),
          borderRadius: BorderRadius.circular(16),
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          overlayColor: const WidgetStatePropertyAll(
            Colors.transparent,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                width: selected ? 56 : 44,
                height: 32,
                decoration: BoxDecoration(
                  color: selected
                      ? colors.primaryContainer
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  selected
                      ? dest.selectedIcon
                      : dest.icon,
                  size: 24,
                  color: selected
                      ? colors.onPrimaryContainer
                      : foreground,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                dest.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationRail(
      BuildContext context,
      ) {
    final colors = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final extended = width >= 1100;

    return NavigationRail(
      selectedIndex: index,
      onDestinationSelected: go,

      extended: extended,
      useIndicator: true,
      indicatorColor: colors.primaryContainer,

      labelType: extended
          ? NavigationRailLabelType.none
          : NavigationRailLabelType.all,

      minWidth: 85,
      minExtendedWidth: 220,
      scrollable: true,

      destinations: [
        for (final dest in dests)
          NavigationRailDestination(
            icon: Icon(dest.icon),
            selectedIcon: Icon(dest.selectedIcon),
            label: Text(dest.title),
          ),
      ],
    );
  }
}