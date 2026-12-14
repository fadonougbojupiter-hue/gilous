import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_progress/gilous_progress.dart' as progress;

import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/responsive_scaffold.dart';
import 'arena_screen.dart';
import 'collection_screen.dart';
import 'game_flow_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import 'rules_screen.dart';
import 'settings_screen.dart';
import 'setup_match_screen.dart';

// Palette premium : bleu nuit cosmique, or et violet (palais magique).
const Color _goldLight = Color(0xFFFFE27A);
const Color _gold = Color(0xFFF5B301);
const Color _goldDeep = Color(0xFFB97A00);
const Color _violetLight = Color(0xFF7C4DFF);
const Color _violetDeep = Color(0xFF4A148C);
const Color _nightTop = Color(0xFF0B1026);
const Color _nightMid = Color(0xFF1B1050);
const Color _nightBottom = Color(0xFF2A1470);

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final dictAsync = ref.watch(dictionaryProvider);
    final savedMatch = ref.watch(savedActiveMatchProvider);

    return Scaffold(
      backgroundColor: _nightTop,
      body: Stack(
        children: <Widget>[
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[_nightTop, _nightMid, _nightBottom],
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: CustomPaint(painter: _StarfieldPainter()),
          ),
          Positioned(
            top: -70,
            right: -50,
            child: _GlowCircle(color: _gold.withValues(alpha: 0.16), size: 190),
          ),
          Positioned(
            bottom: -80,
            left: -60,
            child: _GlowCircle(
              color: _violetLight.withValues(alpha: 0.22),
              size: 220,
            ),
          ),
          ResponsiveBody(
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
                        height: 62,
                        fontSize: 21,
                        iconSize: 30,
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
                        gradientColors: const <Color>[
                          _violetLight,
                          _violetDeep,
                        ],
                        height: 56,
                        fontSize: 19,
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
                        height: 56,
                        fontSize: 19,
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
                          width: 250,
                          child: PremiumButton(
                            key: const Key('btn_rules'),
                            icon: Icons.menu_book_rounded,
                            label: 'Règles du jeu',
                            gradientColors: const <Color>[
                              _violetLight,
                              _violetDeep,
                            ],
                            height: 50,
                            fontSize: 16,
                            onPressed: () =>
                                _push(context, const RulesScreen()),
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
        ],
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
      height: 52,
      fontSize: 16,
      iconSize: 22,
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

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            const Color(0xFF24307E).withValues(alpha: 0.92),
            const Color(0xFF1B1050).withValues(alpha: 0.92),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _gold.withValues(alpha: 0.55), width: 1.2),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              InkWell(
                borderRadius: BorderRadius.circular(30),
                onTap: () => _pushProfile(context),
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: avatar.color.withValues(alpha: 0.22),
                    border: Border.all(color: _gold, width: 2.2),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: _gold.withValues(alpha: 0.35),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Icon(avatar.icon, size: 28, color: avatar.color),
                ),
              ),
              const SizedBox(width: 12),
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
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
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
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _rankColor(profile.rank)
                                .withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _rankColor(profile.rank)
                                  .withValues(alpha: 0.6),
                            ),
                          ),
                          child: Text(
                            profile.rank.label,
                            style: TextStyle(
                              color: _rankColor(profile.rank),
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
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
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              ElevatedButton.icon(
                key: const Key('btn_profile'),
                onPressed: () => _pushProfile(context),
                icon: const Icon(Icons.person_outline_rounded, size: 16),
                label: const Text('Profil'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _gold,
                  foregroundColor: const Color(0xFF2A1A00),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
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
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'XP : $xpCurrent / $xpForNextLevel',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'PR : ${profile.pr}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 10,
              color: Colors.white.withValues(alpha: 0.12),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: xpProgress,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: <Color>[_goldLight, _gold, _goldDeep],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _pushProfile(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen()));
  }

  Color _rankColor(progress.PlayerRank rank) {
    switch (rank) {
      case progress.PlayerRank.bronze:
        return const Color(0xFFCD7F32);
      case progress.PlayerRank.silver:
        return const Color(0xFFC0C0C0);
      case progress.PlayerRank.gold:
        return const Color(0xFFFFD700);
      case progress.PlayerRank.platinum:
        return const Color(0xFFE5E4E2);
      case progress.PlayerRank.diamond:
        return const Color(0xFFB9F2FF);
      case progress.PlayerRank.legend:
        return const Color(0xFFF7E03C);
    }
  }
}

/// Bouton premium reutilisable : degrade, bordure doree, ombre et leger
/// effet d'echelle au toucher.
class PremiumButton extends StatefulWidget {
  const PremiumButton({
    super.key,
    required this.icon,
    required this.label,
    required this.gradientColors,
    this.textColor = Colors.white,
    this.onPressed,
    this.height = 58,
    this.iconSize = 26,
    this.fontSize = 18,
    this.borderRadius = 28,
  });

  final IconData icon;
  final String label;
  final List<Color> gradientColors;
  final Color textColor;
  final VoidCallback? onPressed;
  final double height;
  final double iconSize;
  final double fontSize;
  final double borderRadius;

  @override
  State<PremiumButton> createState() => _PremiumButtonState();
}

class _PremiumButtonState extends State<PremiumButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 110),
    reverseDuration: const Duration(milliseconds: 170),
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 1.0,
    end: 0.96,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final content = Container(
      height: widget.height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: widget.gradientColors,
        ),
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(
          color: _goldLight.withValues(alpha: 0.75),
          width: 1.4,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
          BoxShadow(
            color: _gold.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(widget.icon, color: widget.textColor, size: widget.iconSize),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              widget.label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: widget.textColor,
                fontSize: widget.fontSize,
                fontWeight: FontWeight.w700,
                fontFamily: 'Poppins',
              ),
            ),
          ),
        ],
      ),
    );

    return GestureDetector(
      onTapDown: enabled ? (_) => _controller.forward() : null,
      onTapUp: enabled ? (_) => _controller.reverse() : null,
      onTapCancel: enabled ? () => _controller.reverse() : null,
      onTap: widget.onPressed,
      child: AnimatedBuilder(
        animation: _scale,
        builder: (context, child) =>
            Transform.scale(scale: _scale.value, child: child),
        child: enabled ? content : Opacity(opacity: 0.55, child: content),
      ),
    );
  }
}

class _FloatingLetterTile extends StatelessWidget {
  const _FloatingLetterTile({
    required this.letter,
    required this.rotation,
    this.size = 46,
  });

  final String letter;
  final double rotation;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotation,
      child: Container(
        width: size,
        height: size,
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
          ],
        ),
        child: Center(
          child: Text(
            letter,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w700,
              fontSize: 22,
              color: GilousColors.indigoDeep,
            ),
          ),
        ),
      ),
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
        final tile = w < 360 ? 38.0 : 46.0;
        return SizedBox(
          height: 186,
          child: Stack(
            children: <Widget>[
              Positioned(
                left: w * 0.04,
                top: 34,
                child: _FloatingLetterTile(
                  letter: 'G',
                  rotation: -0.18,
                  size: tile,
                ),
              ),
              Positioned(
                left: w * 0.36,
                top: 0,
                child: _FloatingLetterTile(
                  letter: 'A',
                  rotation: 0.12,
                  size: tile,
                ),
              ),
              Positioned(
                right: w * 0.05,
                top: 18,
                child: _FloatingLetterTile(
                  letter: 'Z',
                  rotation: 0.2,
                  size: tile,
                ),
              ),
              Positioned(
                left: w * 0.08,
                bottom: 26,
                child: _FloatingLetterTile(
                  letter: 'Q',
                  rotation: 0.15,
                  size: tile,
                ),
              ),
              Positioned(
                left: w * 0.46,
                bottom: 0,
                child: _FloatingLetterTile(
                  letter: 'M',
                  rotation: -0.1,
                  size: tile,
                ),
              ),
              Positioned(
                right: w * 0.08,
                bottom: 34,
                child: _FloatingLetterTile(
                  letter: 'B',
                  rotation: -0.15,
                  size: tile,
                ),
              ),
              Positioned.fill(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Text('👑', style: TextStyle(fontSize: 24)),
                    _goldText('A à Z', 34),
                    _goldText('Gilous', 44),
                    const SizedBox(height: 2),
                    const Icon(
                      Icons.auto_stories_rounded,
                      color: _goldLight,
                      size: 24,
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

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: <Color>[color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

class _StarfieldPainter extends CustomPainter {
  const _StarfieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(42);
    final paint = Paint();
    for (var i = 0; i < 110; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final r = 0.6 + random.nextDouble() * 1.5;
      final gold = random.nextDouble() < 0.22;
      paint.color = (gold ? _goldLight : Colors.white).withValues(
        alpha: 0.25 + random.nextDouble() * 0.6,
      );
      canvas.drawCircle(Offset(x, y), r, paint);
      if (gold && r > 1.6) {
        paint.strokeWidth = 1.1;
        canvas.drawLine(Offset(x - 4, y), Offset(x + 4, y), paint);
        canvas.drawLine(Offset(x, y - 4), Offset(x, y + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
