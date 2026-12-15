import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/screens/home_screen.dart';
import 'src/screens/new_password_screen.dart';
import 'src/services/auth_service.dart';
import 'src/state/app_state.dart';
import 'src/theme/gilous_theme.dart';
import 'src/widgets/gilous_design.dart';

final GlobalKey<NavigatorState> gilousNavigatorKey =
    GlobalKey<NavigatorState>();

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
  // Retour de lien de reinitialisation (Web) : ouvre l'ecran de nouveau
  // mot de passe une seule fois, via l'URI initiale ou l'evenement
  // passwordRecovery de Supabase.
  var recoveryPushed = false;
  void pushRecovery() {
    if (recoveryPushed) return;
    recoveryPushed = true;
    gilousNavigatorKey.currentState?.push(
      MaterialPageRoute<void>(builder: (_) => const SetNewPasswordScreen()),
    );
  }

  if (isPasswordRecoveryUri(Uri.base)) {
    WidgetsBinding.instance.addPostFrameCallback((_) => pushRecovery());
  }
  unawaited(
    container
        .read(authServiceProvider)
        .onAuthStateChange
        .listen((state) {
          if (state.event == AuthChangeEvent.passwordRecovery) {
            pushRecovery();
          }
        })
        .asFuture<void>()
        .catchError((_) {}),
  );
}

class GilousApp extends ConsumerWidget {
  const GilousApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final profile = ref.watch(profileProvider);
    return MaterialApp(
      navigatorKey: gilousNavigatorKey,
      title: 'A à Z Gilous',
      debugShowCheckedModeBanner: false,
      theme: buildGilousTheme(
        highContrast: settings.highContrastTheme,
        themeId: profile.themeId,
      ),
      // Fond royal commun (dégradé bleu nuit → violet, halos discrets)
      // derrière tous les écrans. Version simplifiée sans particules :
      // les écrans de jeu restent sobres ; l'accueil ajoute ses étoiles.
      builder: (context, child) => GilousBackground(
        themeId: profile.themeId,
        simplified: true,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const HomeScreen(),
    );
  }
}
