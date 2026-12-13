import 'package:flutter/material.dart';
import 'package:gilous_engine/gilous_engine.dart';

import '../theme/gilous_theme.dart';
import '../widgets/responsive_scaffold.dart';

/// Écran présentant le règlement officiel de A À Z GILOUS (Section 2 & A1-A11).
class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const rules = RulesConfig.provisional();

    return Scaffold(
      appBar: AppBar(title: const Text('Règles du jeu')),
      body: ResponsiveBody(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _RulesHeaderCard(rules: rules),
              const SizedBox(height: 12),
              _RuleSectionCard(
                icon: Icons.abc_rounded,
                title: '1. Constitution des ${rules.lettersPerRound} lettres',
                accentColor: GilousColors.lemonAccent,
                bullets: <String>[
                  'À tour de rôle, l\'annonceur demande « Consonne » ou « Voyelle », puis son adversaire choisit une lettre de cette catégorie.',
                  'Les rôles alternent à chaque lettre, et le premier annonceur alterne à chaque manche.',
                  'Voyelles autorisées : A, E, I, O, U, Y. Les 20 autres lettres (A–Z) sont des consonnes. Les lettres peuvent se répéter.',
                  'Chronomètre : ${rules.letterPickDuration.inSeconds} s maximum par étape. Si le délai expire, une lettre de la catégorie annoncée est tirée au hasard, avec une pénalité de ${rules.timeoutPenalty} point pour le choisisseur.',
                  'Mauvaise catégorie : lettre refusée, pénalité de ${rules.wrongCategoryPenalty} points, le choisisseur rechoisit dans le temps restant.',
                ],
              ),
              const SizedBox(height: 12),
              _RuleSectionCard(
                icon: Icons.timer_rounded,
                title: '2. Recherche du mot (${rules.searchDuration.inMinutes} minutes)',
                accentColor: GilousColors.successGreen,
                bullets: <String>[
                  'Les ${rules.lettersPerRound} lettres sont affichées en grand pendant 5 secondes avant le lancement du chrono de ${rules.searchDuration.inMinutes} minutes.',
                  'Les deux joueurs cherchent simultanément un mot français à partir des ${rules.lettersPerRound} lettres communes.',
                  'Chaque tuile ne peut être utilisée qu\'une seule fois par mot. Glissez-déposez librement les tuiles ou touchez-les pour composer votre mot.',
                  'Aucune longueur minimale : les mots français du dictionnaire (pluriels, conjugaisons, accents) sont acceptés ; noms propres, prénoms, tirets et apostrophes sont exclus.',
                  'La validation est unique et définitive. Le mot adverse reste masqué jusqu\'à la fin de la manche.',
                ],
              ),
              const SizedBox(height: 12),
              _RuleSectionCard(
                icon: Icons.emoji_events_rounded,
                title: '3. Calcul des points & fin de manche',
                accentColor: GilousColors.lemonAccent,
                bullets: <String>[
                  '${rules.pointsPerLetter} point par lettre utilisée pour tout mot valide (de 1 à 8 lettres).',
                  'Mot de ${rules.lettersPerRound} lettres : ${rules.nineLetterWordPoints} points (score doublé, aucun autre bonus).',
                  'Aucun mot soumis ou mot invalide : 0 point.',
                  'Les pénalités (mauvaise catégorie : ${rules.wrongCategoryPenalty} pt, délai dépassé : ${rules.timeoutPenalty} pt) restent déduites du score de la manche.',
                  'En fin de manche, les 5 meilleurs mots possibles sont affichés avec leurs points.',
                ],
              ),
              const SizedBox(height: 12),
              _RuleSectionCard(
                icon: Icons.flash_on_rounded,
                title: '4. Égalité, départage & déconnexion',
                accentColor: GilousColors.penaltyRed,
                bullets: <String>[
                  'Matchs proposés en ${rules.allowedRoundCounts.join(', ')} manches ; le vainqueur est celui ayant le plus haut score cumulé.',
                  'En cas d\'égalité finale : ${rules.tiebreakMaxTrials} épreuves sur des mots de ${rules.lettersPerRound} lettres mélangés. Épreuves 1 et 2 (${rules.tiebreakTrialDuration.inMinutes} min) : retrouvez le mot exact pour gagner immédiatement ; en cas d\'échec, la solution est dévoilée et l\'épreuve suivante commence.',
                  'Épreuve 3 (${rules.tiebreakFinalTrialDuration.inSeconds} s) : le mot valide le plus long gagne à la fin du chrono, et la solution de ${rules.lettersPerRound} lettres est aussi dévoilée. Tentatives illimitées (une par seconde maximum), sans pénalité.',
                  'Jeu en réseau : au-delà de ${rules.reconnectGracePeriod.inSeconds} s hors ligne, la manche en cours est perdue ; après ${rules.maxMissedRoundsForForfeit} manches manquées, le match est perdu.',
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _RulesHeaderCard extends StatelessWidget {
  const _RulesHeaderCard({required this.rules});

  final RulesConfig rules;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: GilousColors.creamTile,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: GilousColors.creamBorder, width: 1.5),
              ),
              child: const Text(
                'A–Z',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: GilousColors.indigoDeep,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'A à Z Gilous — Règlement officiel',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: GilousColors.lemonAccent,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${rules.lettersPerRound} lettres · ${rules.searchDuration.inMinutes} min par manche · 2 joueurs',
                    style: const TextStyle(
                      color: GilousColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RuleSectionCard extends StatelessWidget {
  const _RuleSectionCard({
    required this.icon,
    required this.title,
    required this.accentColor,
    required this.bullets,
  });

  final IconData icon;
  final String title;
  final Color accentColor;
  final List<String> bullets;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, color: accentColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: accentColor,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < bullets.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 6, right: 8),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      bullets[i],
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: GilousColors.textLight,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
