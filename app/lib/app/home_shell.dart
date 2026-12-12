import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/finds/finds_screen.dart';
import '../features/home/home_screen.dart';
import '../features/map/map_screen.dart';
import '../shared/widgets/shroom_tab_bar.dart';

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(tabIndexProvider);
    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(tabIndexProvider.notifier).select(0);
      },
      child: IndexedStack(
        index: index,
        children: const [HomeScreen(), FindsScreen(), MapScreen()],
      ),
    );
  }
}
