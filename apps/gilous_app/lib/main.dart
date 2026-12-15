import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/screens/home_screen.dart';
import 'src/services/auth_service.dart';
import 'src/state/app_state.dart';
import 'src/theme/gilous_theme.dart';
import 'src/widgets/gilous_design.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Supabase est optionnel : sans --dart-define (ou en cas d'echec
  // d'initialisation), l'app demarre normalement en mode invite.
  await AuthService.init();
  final container = ProviderContainer();
  runApp(
    UncontrolledProviderScope(container: container, child: const GilousApp()),
  );
  // Synchro au demarrage (reouverture de l'app) : pousse les evenements
  // en attente si une session est active, sinon ne fait rien.
  unawaited(container.read(syncServiceProvider).syncNow());
  // Statistiques admin : enregistre l'installation (invites inclus) et
  // met a jour last_active_at si une session est active. Sans effet hors ligne.
  unawaited(
    container.read(accountServiceProvider).registerCurrentInstallation(),
  );
  unawaited(container.read(accountServiceProvider).touchLastActive());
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
