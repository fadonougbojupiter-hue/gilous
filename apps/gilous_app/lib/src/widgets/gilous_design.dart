import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/gilous_theme.dart';

/// Système de design « Fantasy Royal » : fond commun, boutons, panneaux,
/// barre XP, badges. Deux boutons de même action ont le même style partout.

/// Arrière-plan commun : dégradé bleu nuit → violet profond, étoiles
/// discrètes et halos dorés/violets. [simplified] = version sobre pour les
/// écrans de jeu et les téléphones modestes (aucune particule).
/// Respecte « animations réduites » (MediaQuery.disableAnimations).
class GilousBackground extends StatelessWidget {
  const GilousBackground({
    super.key,
    required this.child,
    this.simplified = false,
    this.themeId = 0,
  });

  final Widget child;
  final bool simplified;
  final int themeId;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final showStars = !simplified && !reduced;
    final palette = gilousThemePaletteFor(themeId);
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: palette.backgroundGradient),
          ),
        ),
        if (showStars)
          const Positioned.fill(
            child: CustomPaint(painter: _StarfieldPainter()),
          ),
        Positioned(
          top: -70,
          right: -50,
          child: _GlowCircle(
            color: palette.primary.withValues(alpha: simplified ? 0.07 : 0.16),
            size: 190,
          ),
        ),
        Positioned(
          bottom: -80,
          left: -60,
          child: _GlowCircle(
            color: palette.secondary.withValues(
              alpha: simplified ? 0.10 : 0.22,
            ),
            size: 220,
          ),
        ),
        child,
      ],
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
    for (var i = 0; i < 90; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final r = 0.6 + random.nextDouble() * 1.4;
      final gold = random.nextDouble() < 0.22;
      paint.color = (gold ? GilousColors.goldLight : Colors.white).withValues(
        alpha: 0.18 + random.nextDouble() * 0.5,
      );
      canvas.drawCircle(Offset(x, y), r, paint);
      if (gold && r > 1.5) {
        paint.strokeWidth = 1.0;
        canvas.drawLine(Offset(x - 4, y), Offset(x + 4, y), paint);
        canvas.drawLine(Offset(x, y - 4), Offset(x, y + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Panneau/carte royal : dégradé bleu royal, bordure dorée douce, ombre.
class GilousPanel extends StatelessWidget {
  const GilousPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.goldBorder = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool goldBorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
            Theme.of(context).colorScheme.secondary.withValues(alpha: 0.35),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: goldBorder
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.5)
              : Colors.white.withValues(alpha: 0.10),
          width: 1.2,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Bouton dégradé réutilisable (ex-PremiumButton de l'accueil, centralisé) :
/// bordure dorée, ombre, léger effet d'échelle au toucher.
class PremiumButton extends StatefulWidget {
  const PremiumButton({
    super.key,
    required this.icon,
    required this.label,
    required this.gradientColors,
    this.textColor = Colors.white,
    this.onPressed,
    this.height = 54,
    this.iconSize = 24,
    this.fontSize = 17,
    this.borderRadius = 24,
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
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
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
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.75),
          width: 1.4,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
          BoxShadow(
            color: Theme.of(context).colorScheme.primary
                .withValues(alpha: 0.20),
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
      onTapDown: enabled && !reduced ? (_) => _controller.forward() : null,
      onTapUp: enabled ? (_) => _controller.reverse() : null,
      onTapCancel: enabled ? () => _controller.reverse() : null,
      onTap: widget.onPressed,
      child: AnimatedBuilder(
        animation: _scale,
        builder: (context, child) =>
            Transform.scale(scale: reduced ? 1.0 : _scale.value, child: child),
        child: enabled ? content : Opacity(opacity: 0.55, child: content),
      ),
    );
  }
}

/// Bouton principal or (actions importantes : créer, valider, rejouer…).
class GilousPrimaryButton extends StatelessWidget {
  const GilousPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.height = 52,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    return PremiumButton(
      icon: icon ?? Icons.star_rounded,
      label: label,
      gradientColors: const <Color>[
        GilousColors.goldLight,
        GilousColors.gold,
        GilousColors.goldDeep,
      ],
      textColor: GilousColors.onGold,
      height: height,
      onPressed: onPressed,
    );
  }
}

/// Bouton secondaire violet (rejoindre, règles, retour…).
class GilousSecondaryButton extends StatelessWidget {
  const GilousSecondaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.height = 52,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    return PremiumButton(
      icon: icon ?? Icons.star_rounded,
      label: label,
      gradientColors: const <Color>[
        GilousColors.violetLight,
        GilousColors.violetDeep,
      ],
      height: height,
      onPressed: onPressed,
    );
  }
}

/// Barre XP élégante animée (dégradé or, fond discret).
class GilousXpBar extends StatelessWidget {
  const GilousXpBar({super.key, required this.progress, this.height = 10});

  final double progress;
  final double height;

  @override
  Widget build(BuildContext context) {
    final value = progress.clamp(0.0, 1.0);
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: Container(
        height: height,
        color: Colors.white.withValues(alpha: 0.12),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: value),
          duration: reduced ? Duration.zero : const Duration(milliseconds: 600),
          curve: Curves.easeOut,
          builder: (context, v, _) => FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: v,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    GilousColors.goldLight,
                    GilousColors.gold,
                    GilousColors.goldDeep,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Badge de rang (pastille colorée selon le rang).
class GilousRankBadge extends StatelessWidget {
  const GilousRankBadge({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}

/// Avatar circulaire bordé d'or avec halo discret.
class GilousAvatarCircle extends StatelessWidget {
  const GilousAvatarCircle({
    super.key,
    required this.avatar,
    this.size = 56,
    this.onTap,
  });

  final GilousAvatar avatar;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: avatar.color.withValues(alpha: 0.22),
        border: Border.all(color: GilousColors.gold, width: 2.2),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: GilousColors.gold.withValues(alpha: 0.35),
            blurRadius: 10,
          ),
        ],
      ),
      child: Icon(avatar.icon, size: size * 0.5, color: avatar.color),
    );
    if (onTap == null) return circle;
    return InkWell(
      borderRadius: BorderRadius.circular(size / 2),
      onTap: onTap,
      child: circle,
    );
  }
}

/// Indicateur de chargement royal (or sur fond nuit).
class GilousLoading extends StatelessWidget {
  const GilousLoading({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const CircularProgressIndicator(color: GilousColors.gold),
          if (message != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              message!,
              style: const TextStyle(color: GilousColors.lavender),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

/// Titre de section royal (icône or + texte blanc).
class GilousSectionTitle extends StatelessWidget {
  const GilousSectionTitle({
    super.key,
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, color: GilousColors.goldLight, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: GilousColors.goldLight),
          ),
        ),
      ],
    );
  }
}

/// Dialogue royal standard : même apparence partout (fond bleu royal,
/// bordure dorée via le thème, boutons or/violet).
Future<bool?> showGilousConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirmer',
  String cancelLabel = 'Annuler',
  IconData icon = Icons.help_outline_rounded,
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(icon, color: GilousColors.goldLight),
      title: Text(title),
      content: Text(message),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(cancelLabel),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
}
