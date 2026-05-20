import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/quick_add/presentation/quick_add_sheets.dart';

class LifeHubShellScaffold extends StatelessWidget {
  const LifeHubShellScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final int currentIndex = navigationShell.currentIndex;
    final theme = Theme.of(context);

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                gradient: LinearGradient(
                  colors: <Color>[
                    theme.colorScheme.primary,
                    theme.colorScheme.secondary,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Icon(
                Icons.hub_rounded,
                color: theme.colorScheme.onPrimary,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (child, animation) =>
                  FadeTransition(opacity: animation, child: child),
              child: Text(
                _titleForIndex(currentIndex),
                key: ValueKey<int>(currentIndex),
              ),
            ),
          ],
        ),
      ),
      body: Stack(
        children: <Widget>[
          const _AppBackdrop(),
          SafeArea(top: false, child: navigationShell),
        ],
      ),
      floatingActionButton: currentIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () => _showQuickAdd(context),
              icon: const Icon(Icons.add),
              label: const Text('Quick Add'),
            )
          : null,
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: NavigationBar(
            height: 70,
            selectedIndex: currentIndex,
            onDestinationSelected: (index) {
              navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              );
            },
            destinations: const <NavigationDestination>[
              NavigationDestination(
                icon: Icon(Icons.today_outlined),
                selectedIcon: Icon(Icons.today),
                label: 'Today',
              ),
              NavigationDestination(
                icon: Icon(Icons.checklist_outlined),
                selectedIcon: Icon(Icons.checklist),
                label: 'Tasks',
              ),
              NavigationDestination(
                icon: Icon(Icons.local_fire_department_outlined),
                selectedIcon: Icon(Icons.local_fire_department),
                label: 'Habits',
              ),
              NavigationDestination(
                icon: Icon(Icons.account_balance_wallet_outlined),
                selectedIcon: Icon(Icons.account_balance_wallet),
                label: 'Spending',
              ),
              NavigationDestination(
                icon: Icon(Icons.notifications_outlined),
                selectedIcon: Icon(Icons.notifications),
                label: 'Reminders',
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _titleForIndex(int index) {
    const titles = <String>[
      'LifeHub',
      'Tasks',
      'Habits',
      'Spending',
      'Reminders',
    ];
    return titles[index];
  }

  void _showQuickAdd(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _quickAddTile(
                context: context,
                icon: Icons.check_circle_outline,
                title: 'Add Task',
                onTap: () => showAddTaskSheet(context),
              ),
              _quickAddTile(
                context: context,
                icon: Icons.local_fire_department_outlined,
                title: 'Add Habit',
                onTap: () => showAddHabitSheet(context),
              ),
              _quickAddTile(
                context: context,
                icon: Icons.currency_rupee,
                title: 'Add Expense',
                onTap: () => showAddExpenseSheet(context),
              ),
              _quickAddTile(
                context: context,
                icon: Icons.notifications_outlined,
                title: 'Add Reminder',
                onTap: () => showAddReminderSheet(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _quickAddTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: () {
        Navigator.of(context).pop();
        onTap();
      },
    );
  }
}

class _AppBackdrop extends StatelessWidget {
  const _AppBackdrop();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[
              colorScheme.primary.withValues(alpha: 0.10),
              colorScheme.surface,
              colorScheme.secondary.withValues(alpha: 0.10),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: <Widget>[
            Positioned(
              top: -90,
              left: -80,
              child: _GlowOrb(
                size: 240,
                color: colorScheme.primary.withValues(alpha: 0.16),
              ),
            ),
            Positioned(
              right: -70,
              top: 160,
              child: _GlowOrb(
                size: 210,
                color: colorScheme.secondary.withValues(alpha: 0.12),
              ),
            ),
            Positioned(
              bottom: -110,
              left: 30,
              child: _GlowOrb(
                size: 260,
                color: colorScheme.tertiary.withValues(alpha: 0.10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: <Color>[color, Colors.transparent],
          stops: const <double>[0.15, 1],
        ),
      ),
    );
  }
}
