import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/responsive_scaffold.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ResponsiveBody(
        child: ListView(
          children: <Widget>[
            Card(
              child: Column(
                children: <Widget>[
                  SwitchListTile(
                    title: const Text('Sons'),
                    subtitle: const Text('Effets courts (tuiles, validation, pénalité)'),
                    value: settings.soundsEnabled,
                    onChanged: notifier.toggleSounds,
                  ),
                  if (settings.soundsEnabled)
                    ListTile(
                      title: const Text('Volume des sons'),
                      subtitle: Slider(
                        value: settings.soundVolume,
                        onChanged: notifier.setSoundVolume,
                      ),
                    ),
                  SwitchListTile(
                    title: const Text('Musique'),
                    subtitle: const Text('Fond musical du chrono de recherche (3 min)'),
                    value: settings.musicEnabled,
                    onChanged: notifier.toggleMusic,
                  ),
                  if (settings.musicEnabled)
                    ListTile(
                      title: const Text('Volume de la musique'),
                      subtitle: Slider(
                        value: settings.musicVolume,
                        onChanged: notifier.setMusicVolume,
                      ),
                    ),
                  SwitchListTile(
                    title: const Text('Vibrations'),
                    subtitle: const Text('Retour haptique sur actions et alertes'),
                    value: settings.vibrationsEnabled,
                    onChanged: notifier.toggleVibrations,
                  ),
                  SwitchListTile(
                    title: const Text('Thème contraste renforcé'),
                    subtitle: const Text('Fond indigo plus sombre'),
                    value: settings.highContrastTheme,
                    onChanged: notifier.toggleHighContrast,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'À propos et licences',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'A à Z Gilous — version 2.0.\n'
                      'Dictionnaire français dérivé du Wiktionnaire (export wiktextract), '
                      'publié sous licence Creative Commons Attribution – Partage dans les Mêmes Conditions (CC BY-SA).',
                      style: TextStyle(
                        color: GilousColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => showLicensePage(
                        context: context,
                        applicationName: 'A à Z Gilous',
                      ),
                      child: const Text('Voir les licences logicielles'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
