import 'package:flutter/material.dart';

import '../theme/gilous_theme.dart';

/// Tuile de lettre creme avec valeur en petit et animation de retournement (Section 5).
class LetterTile extends StatelessWidget {
  const LetterTile({
    super.key,
    required this.letter,
    this.valueLabel = '1',
    this.size = 48,
    this.used = false,
    this.highlight = false,
    this.onTap,
  });

  final String? letter;
  final String valueLabel;
  final double size;
  final bool used;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasLetter = letter != null && letter!.isNotEmpty;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      transitionBuilder: (child, anim) => ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
        child: child,
      ),
      child: InkWell(
        key: ValueKey<String>(hasLetter ? '$letter-$used' : 'empty'),
        onTap: hasLetter && !used ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: used ? 0.32 : 1.0,
          child: Container(
            width: size,
            height: size * 1.12,
            decoration: BoxDecoration(
              color: hasLetter
                  ? (highlight
                        ? GilousColors.goldLight
                        : GilousColors.creamTile)
                  : GilousColors.indigoSurface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: hasLetter
                    ? GilousColors.creamBorder
                    : Colors.white.withValues(alpha: 0.16),
                width: 1.6,
              ),
              boxShadow: hasLetter && !used
                  ? <BoxShadow>[
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.28),
                        offset: const Offset(0, 3),
                        blurRadius: 4,
                      ),
                    ]
                  : null,
            ),
            child: hasLetter
                ? Stack(
                    children: <Widget>[
                      Center(
                        child: Text(
                          letter!,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w700,
                            fontSize: size * 0.5,
                            color: GilousColors.indigoDeep,
                            height: 1.0,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 4,
                        bottom: 3,
                        child: Text(
                          valueLabel,
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w800,
                            fontSize: size * 0.2,
                            color: GilousColors.indigoDeep.withValues(
                              alpha: 0.65,
                            ),
                            height: 1.0,
                          ),
                        ),
                      ),
                    ],
                  )
                : Center(
                    child: Text(
                      '·',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.25),
                        fontSize: size * 0.45,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
