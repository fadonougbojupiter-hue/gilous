import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/screens/home_screen.dart';
import 'src/state/app_state.dart';
import 'src/theme/gilous_theme.dart';

void main() {
  runApp(const ProviderScope(child: GilousApp()));
}

class GilousApp extends ConsumerWidget {
  const GilousApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp(
      title: 'A À Z GILOUS',
      debugShowCheckedModeBanner: false,
      theme: buildGilousTheme(highContrast: settings.highContrastTheme),
      home: const HomeScreen(),
    );
  }
}
