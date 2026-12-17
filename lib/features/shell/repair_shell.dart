import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/layout.dart';
import '../../core/theme_controller.dart';
import '../auth/auth_controller.dart';
import '../dashboard/overview_screen.dart';
import '../flags/flags_screen.dart';
import '../money/money_screen.dart';
import '../repairs/repairs_screen.dart';
import 'more_screen.dart';
import 'profile_screen.dart';
import 'repair_navigation.dart';

/// The repair app shell: five separate tabs - Overview, Repairs, Money,
/// Flags and More - with a bottom bar on phones and a side rail on wide
/// screens. No inventory screens are mounted here.
class RepairShell extends ConsumerWidget {
  const RepairShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const _RepairShellBody();
  }
}

class _RepairShellBody extends ConsumerStatefulWidget {
  const _RepairShellBody();

  @override
  ConsumerState<_RepairShellBody> createState() => _RepairShellBodyState();
}

class _RepairShellBodyState extends ConsumerState<_RepairShellBody> {
  static const _titles = ['Overview', 'Repairs', 'Money', 'Flags', 'More'];

  static const _destinations = [
    (Icons.dashboard_outlined, Icons.dashboard, 'Overview'),
    (Icons.build_outlined, Icons.build, 'Repairs'),
    (Icons.payments_outlined, Icons.payments, 'Money'),
    (Icons.flag_outlined, Icons.flag, 'Flags'),
    (Icons.person_outline, Icons.person, 'More'),
  ];

  late final List<Widget> _pages = const [
    OverviewScreen(),
    RepairsScreen(),
    MoneyScreen(),
    FlagsScreen(),
    MoreScreen(),
  ];

  /// Pages build the first time their tab is opened and stay alive
  /// after that, so start-up does not pay for every tab at once.
  final Set<int> _visited = {0};

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(repairShellTabProvider);
    _visited.add(index);
    final desktop = isDesktopLayout(context);
    final body = IndexedStack(
      index: index,
      children: [
        for (var i = 0; i < _pages.length; i++)
          if (_visited.contains(i)) _pages[i] else const SizedBox.shrink(),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[index]),
        actions: const [_ProfileMenuButton()],
      ),
      body: desktop
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: (i) =>
                      ref.read(repairShellTabProvider.notifier).set(i),
                  labelType: NavigationRailLabelType.all,
                  minWidth: 150,
                  destinations: [
                    for (final (icon, activeIcon, label) in _destinations)
                      NavigationRailDestination(
                        icon: Icon(icon),
                        selectedIcon: Icon(activeIcon),
                        label: Text(label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1, thickness: 1),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: desktop
          ? null
          : NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) =>
                  ref.read(repairShellTabProvider.notifier).set(i),
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                for (final (icon, activeIcon, label) in _destinations)
                  NavigationDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(activeIcon),
                    label: label,
                  ),
              ],
            ),
    );
  }
}

class _ProfileMenuButton extends ConsumerWidget {
  const _ProfileMenuButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final themeMode = ref.watch(themeModeProvider);
    final name = profile.maybeWhen(
      data: (p) => (p?['display_name'] ?? p?['username'] ?? '') as String,
      orElse: () => '',
    );
    return PopupMenuButton<String>(
      onSelected: (value) {
        if (value == 'profile') {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
          );
        } else if (value == 'theme') {
          ref.read(themeModeProvider.notifier).toggle();
        } else if (value == 'logout') {
          ref.read(authControllerProvider).signOut();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: Text(
            name.isEmpty ? 'Team member' : name,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        const PopupMenuItem(value: 'profile', child: Text('My profile')),
        PopupMenuItem(
          value: 'theme',
          child: Row(
            children: [
              Icon(
                themeMode == ThemeMode.dark
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
                size: 20,
              ),
              const SizedBox(width: 10),
              Text(themeMode == ThemeMode.dark ? 'Light mode' : 'Dark mode'),
            ],
          ),
        ),
        const PopupMenuItem(value: 'logout', child: Text('Log out')),
      ],
      child: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primary,
          child: Text(
            name.isEmpty ? '?' : name.characters.first.toUpperCase(),
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ),
    );
  }
}
