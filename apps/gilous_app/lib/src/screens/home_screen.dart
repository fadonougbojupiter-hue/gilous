import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_progress/gilous_progress.dart' as progress;

import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/gilous_design.dart';
import '../widgets/responsive_scaffold.dart';
import 'arena_screen.dart';
import 'collection_screen.dart';
import 'game_flow_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import 'rules_screen.dart';
import 'settings_screen.dart';
import 'setup_match_screen.dart';

// Palette officielle centralisée (gilous_theme.dart) : alias locaux courts.
const Color _goldLight = GilousColors.goldLight;
const Color _gold = GilousColors.gold;
const Color _goldDeep = GilousColors.goldDeep;
const Color _violetLight = GilousColors.violetLight;
const Color _violetDeep = GilousColors.violetDeep;

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final dictAsync = ref.watch(dictionaryProvider);
    final savedMatch = ref.watch(savedActiveMatchProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GilousBackground(
        child: ResponsiveBody(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _ProgressionHeader(profile: profile),
                    const SizedBox(height: 8),
                    const _PremiumLogo(),
                    const SizedBox(height: 10),
                    const _InfoPill(),
                    const SizedBox(height: 14),
                    if (savedMatch != null && dictAsync.hasValue) ...<Widget>[
                      PremiumButton(
                        key: const Key('btn_resume_match'),
                        icon: Icons.restore_rounded,
                        label: 'Reprendre la partie sauvegardée',
                        gradientColors: const <Color>[
                          _violetLight,
                          _violetDeep,
                        ],
                        height: 50,
                        fontSize: 15,
                        onPressed: () {
                          ref
                              .read(localMatchProvider.notifier)
                              .resumeSavedMatch(
                                dict: dictAsync.requireValue,
                                saved: savedMatch,
                              );
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const GameFlowScreen(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                    PremiumButton(
                      key: const Key('btn_create_match'),
                      icon: Icons.play_arrow_rounded,
                      label: 'Créer une partie',
                      gradientColors: const <Color>[
                        _goldLight,
                        _gold,
                        _goldDeep,
                      ],
                      textColor: const Color(0xFF2A1A00),
                      height: 56,
                      fontSize: 20,
                      iconSize: 28,
                      onPressed: dictAsync.hasValue
                          ? () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const SetupMatchScreen(
                                  initialJoinTab: false,
                                ),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 8),
                    PremiumButton(
                      key: const Key('btn_join_match'),
                      icon: Icons.group_add_rounded,
                      label: 'Rejoindre',
                      gradientColors: const <Color>[_violetLight, _violetDeep],
                      height: 52,
                      fontSize: 18,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              const SetupMatchScreen(initialJoinTab: true),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    PremiumButton(
                      key: const Key('btn_vs_bot'),
                      icon: Icons.smart_toy,
                      label: 'Contre le bot',
                      gradientColors: const <Color>[
                        Color(0xFFFFD54F),
                        Color(0xFFFB8C00),
                      ],
                      textColor: const Color(0xFF2A1A00),
                      height: 52,
                      fontSize: 18,
                      onPressed: dictAsync.hasValue
                          ? () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    const SetupMatchScreen(vsBot: true),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _gridButton(
                            key: const Key('btn_history'),
                            icon: Icons.history_rounded,
                            label: 'Historique',
                            onPressed: () =>
                                _push(context, const HistoryScreen()),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _gridButton(
                            key: const Key('btn_settings'),
                            icon: Icons.settings_rounded,
                            label: 'Paramètres',
                            onPressed: () =>
                                _push(context, const SettingsScreen()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _gridButton(
                            key: const Key('btn_collection'),
                            icon: Icons.emoji_events_rounded,
                            label: 'Collection',
                            onPressed: () =>
                                _push(context, const CollectionScreen()),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _gridButton(
                            key: const Key('btn_arena'),
                            icon: Icons.sports_esports_rounded,
                            label: 'Arène',
                            onPressed: () =>
                                _push(context, const ArenaScreen()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: SizedBox(
                        width: 240,
                        child: PremiumButton(
                          key: const Key('btn_rules'),
                          icon: Icons.menu_book_rounded,
                          label: 'Règles du jeu',
                          gradientColors: const <Color>[
                            _violetLight,
                            _violetDeep,
                          ],
                          height: 46,
                          fontSize: 15,
                          onPressed: () => _push(context, const RulesScreen()),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Padding(
                      padding: EdgeInsets.only(right: 4),
                      child: Text(
                        'Joue · Réfléchis · Gagne',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: _goldLight,
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _gridButton({
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return PremiumButton(
      key: key,
      icon: icon,
      label: label,
      gradientColors: const <Color>[Color(0xFF2A1A6E), Color(0xFF1B1050)],
      height: 48,
      fontSize: 15,
      iconSize: 21,
      borderRadius: 16,
      onPressed: onPressed,
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }
}

class _ProgressionHeader extends StatelessWidget {
  const _ProgressionHeader({required this.profile});

  final PlayerProfile profile;

  @override
  Widget build(BuildContext context) {
    final xpForNextLevel = progress.XpFormula.xpForNextLevel(profile.level);
    final xpCurrent =
        profile.xp - progress.LevelManager.xpAtLevel(profile.level);
    final xpProgress = xpForNextLevel > 0
        ? (xpCurrent / xpForNextLevel).clamp(0.0, 1.0)
        : 0.0;
    final avatar = avatarById(profile.avatarId);

    return GilousPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              GilousAvatarCircle(
                avatar: avatar,
                size: 40,
                onTap: () => _pushProfile(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    GestureDetector(
                      onTap: () => _pushProfile(context),
                      child: Text(
                        profile.pseudo,
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          'Niv. ${profile.level}',
                          style: const TextStyle(
                            color: _goldLight,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        GilousRankBadge(
                          label: profile.rank.label,
                          color: gilousRankColor(profile.rank),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('btn_settings_gear'),
                icon: const Icon(Icons.settings_rounded, color: _goldLight),
                tooltip: 'Paramètres',
                style: IconButton.styleFrom(
                  minimumSize: const Size(36, 36),
                  padding: EdgeInsets.zero,
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                key: const Key('btn_profile'),
                onPressed: () => _pushProfile(context),
                icon: const Icon(Icons.person_outline_rounded, size: 14),
                label: const Text('Profil'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  minimumSize: const Size(0, 36),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'XP : $xpCurrent / $xpForNextLevel',
                style: const TextStyle(
                  color: GilousColors.lavender,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'PR : ${profile.pr}',
                style: const TextStyle(
                  color: GilousColors.lavender,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          GilousXpBar(progress: xpProgress),
        ],
      ),
    );
  }

  void _pushProfile(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen()));
  }
}

class _FloatingLetterTile extends StatefulWidget {
  const _FloatingLetterTile({
    required this.letter,
    required this.rotation,
    this.size = 44,
    this.phase = 0,
  });

  final String letter;
  final double rotation;
  final double size;
  final int phase;

  @override
  State<_FloatingLetterTile> createState() => _FloatingLetterTileState();
}

class _FloatingLetterTileState extends State<_FloatingLetterTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 3200 + widget.phase * 450),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward(); // derive lente unique, pas de repetition infinie
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final tile = Transform.rotate(
      angle: widget.rotation,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: GilousColors.creamTile,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: GilousColors.creamBorder, width: 1.6),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 7,
              offset: const Offset(2, 4),
            ),
            BoxShadow(
              color: GilousColors.gold.withValues(alpha: 0.18),
              blurRadius: 10,
            ),
          ],
        ),
        child: Center(
          child: Text(
            widget.letter,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w700,
              fontSize: widget.size * 0.48,
              color: GilousColors.indigoDeep,
            ),
          ),
        ),
      ),
    );
    if (reduced) return tile;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final dy = -3.0 + 6.0 * _controller.value;
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: tile,
    );
  }
}

class _PremiumLogo extends StatelessWidget {
  const _PremiumLogo();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final small = w < 360;
        final s = small ? 0.82 : 1.0;
        double sz(double v) => v * s;
        return SizedBox(
          height: small ? 190 : 206,
          child: Stack(
            children: <Widget>[
              // Halo doré/violet derrière le logo central.
              Center(
                child: Container(
                  width: small ? 210 : 250,
                  height: small ? 130 : 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: <Color>[
                        GilousColors.gold.withValues(alpha: 0.20),
                        GilousColors.violetLight.withValues(alpha: 0.10),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              // Lettres flottantes : réparties autour du logo, jamais sur
              // le texte central (M déplacée en bas à gauche du livre).
              Positioned(
                left: w * 0.02,
                top: 36,
                child: _FloatingLetterTile(
                  letter: 'G',
                  rotation: -0.18,
                  size: sz(44),
                  phase: 0,
                ),
              ),
              Positioned(
                left: w * 0.20,
                top: 2,
                child: _FloatingLetterTile(
                  letter: 'A',
                  rotation: 0.12,
                  size: sz(38),
                  phase: 1,
                ),
              ),
              Positioned(
                right: w * 0.03,
                top: 20,
                child: _FloatingLetterTile(
                  letter: 'Z',
                  rotation: 0.20,
                  size: sz(42),
                  phase: 2,
                ),
              ),
              Positioned(
                left: w * 0.04,
                bottom: 16,
                child: _FloatingLetterTile(
                  letter: 'Q',
                  rotation: 0.15,
                  size: sz(36),
                  phase: 3,
                ),
              ),
              Positioned(
                left: w * 0.27,
                bottom: 2,
                child: _FloatingLetterTile(
                  letter: 'M',
                  rotation: -0.10,
                  size: sz(40),
                  phase: 4,
                ),
              ),
              Positioned(
                right: w * 0.06,
                bottom: 30,
                child: _FloatingLetterTile(
                  letter: 'B',
                  rotation: -0.15,
                  size: sz(38),
                  phase: 5,
                ),
              ),
              Positioned.fill(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Text('👑', style: TextStyle(fontSize: 30)),
                    const SizedBox(height: 2),
                    _goldText('A à Z', small ? 30 : 34),
                    _goldText('Gilous', small ? 40 : 46),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: GilousColors.gold.withValues(alpha: 0.18),
                        border: Border.all(
                          color: GilousColors.goldLight.withValues(alpha: 0.7),
                        ),
                      ),
                      child: const Icon(
                        Icons.auto_stories_rounded,
                        color: _goldLight,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _goldText(String text, double size) {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[_goldLight, _gold, _goldDeep],
      ).createShader(bounds),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w800,
          fontSize: size,
          color: Colors.white,
          shadows: const <Shadow>[
            Shadow(color: _violetDeep, blurRadius: 0, offset: Offset(2, 2)),
            Shadow(color: _violetDeep, blurRadius: 0, offset: Offset(-2, -1)),
            Shadow(color: Colors.black45, blurRadius: 10, offset: Offset(3, 5)),
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF141B4D).withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: _gold.withValues(alpha: 0.7), width: 1.2),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.star_rounded, color: _goldLight, size: 16),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                '9 lettres · 3 minutes · 2 joueurs',
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(width: 8),
            Icon(Icons.star_rounded, color: _goldLight, size: 16),
          ],
        ),
      ),
    );
  }
}
