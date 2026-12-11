import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import 'connect_screen.dart';
import 'create_event_screen.dart';
import 'create_post_screen.dart';
import 'events_screen.dart';
import 'explore_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int index = 0;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    Future.microtask(() async {
      await state.loadExplore();
      await state.loadEvents();
      await state.loadDiscover();
      await state.loadCommunities();
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = const [
      HomeScreen(),
      ExploreScreen(),
      EventsScreen(),
      ConnectScreen(),
      ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: index, children: screens),
      bottomNavigationBar: _BottomBar(
        index: index,
        onChanged: (value) => setState(() => index = value),
      ),
      floatingActionButton: _fab(context),
    );
  }

  Widget? _fab(BuildContext context) {
    if (index == 0) {
      return FloatingActionButton(
        heroTag: 'home-fab',
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatePostScreen())),
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 28),
      );
    }
    if (index == 2) {
      return FloatingActionButton(
        heroTag: 'events-fab',
        onPressed: () async {
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const CreateEventScreen()),
          );
          if (created == true && context.mounted) {
            await context.read<AppState>().loadEvents();
          }
        },
        shape: const CircleBorder(),
        child: const Icon(Icons.calendar_month_outlined, size: 24),
      );
    }
    return null;
  }
}

class _BottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;

  const _BottomBar({required this.index, required this.onChanged});

  static const items = [
    (icon: Icons.home_outlined, active: Icons.home_rounded, label: 'Home'),
    (icon: Icons.explore_outlined, active: Icons.explore_rounded, label: 'Explore'),
    (icon: Icons.local_activity_outlined, active: Icons.local_activity_rounded, label: 'Events'),
    (icon: Icons.people_outline, active: Icons.people_rounded, label: 'Connect'),
    (icon: Icons.person_outline, active: Icons.person_rounded, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: List.generate(items.length, (i) {
              final item = items[i];
              final active = i == index;
              return Expanded(
                child: InkWell(
                  onTap: () => onChanged(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        active ? item.active : item.icon,
                        size: 23,
                        color: active ? AppColors.primary : AppColors.textSecondary,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                          color: active ? AppColors.primary : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
