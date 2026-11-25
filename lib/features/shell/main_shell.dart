import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/demo/demo_session.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/auth_repository.dart';
import '../../shared/widgets/user_avatar.dart';

class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final demo = ref.watch(demoSessionProvider);
    final avatarUrl = profile?.avatarUrl ?? demo.profile.avatarUrl;
    final index = navigationShell.currentIndex;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.96),
          border: const Border(
            top: BorderSide(color: AppColors.border, width: 0.5),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 56,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavIcon(
                  selected: index == 0,
                  selectedIcon: Icons.home,
                  icon: Icons.home_outlined,
                  onTap: () => _onTap(0),
                ),
                _NavIcon(
                  selected: index == 1,
                  selectedIcon: Icons.search,
                  icon: Icons.search,
                  onTap: () => _onTap(1),
                ),
                _NavIcon(
                  selected: index == 2,
                  selectedIcon: Icons.add_box,
                  icon: Icons.add_box_outlined,
                  onTap: () => _onTap(2),
                ),
                _NavIcon(
                  selected: index == 3,
                  selectedIcon: Icons.video_collection,
                  icon: Icons.video_collection_outlined,
                  onTap: () => _onTap(3),
                ),
                GestureDetector(
                  onTap: () => _onTap(4),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: index == 4 ? AppColors.dark : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: UserAvatar(url: avatarUrl, size: 26),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon({
    required this.selected,
    required this.icon,
    required this.selectedIcon,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final IconData selectedIcon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      icon: Icon(
        selected ? selectedIcon : icon,
        size: 28,
        color: AppColors.dark,
      ),
    );
  }
}
