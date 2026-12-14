import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/screens/home_screen.dart';
import 'src/state/app_state.dart';
import 'src/theme/gilous_theme.dart';
import 'src/widgets/gilous_design.dart';

void main() {
  runApp(const ProviderScope(child: GilousApp()));
}

class GilousApp extends ConsumerWidget {
  const GilousApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp(
      title: 'A à Z Gilous',
      debugShowCheckedModeBanner: false,
      theme: buildGilousTheme(highContrast: settings.highContrastTheme),
      // Fond royal commun (dégradé bleu nuit → violet, halos discrets)
      // derrière tous les écrans. Version simplifiée sans particules :
      // les écrans de jeu restent sobres ; l'accueil ajoute ses étoiles.
      builder: (context, child) => GilousBackground(
        simplified: true,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const HomeScreen(),
    );
  }
}
