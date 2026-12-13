import 'package:flutter/material.dart';

import '../theme/gilous_theme.dart';

/// Compte a rebours qui change de couleur sous 10 s (Section 5).
class CountdownBadge extends StatelessWidget {
  const CountdownBadge({
    super.key,
    required this.remaining,
    this.label,
  });

  final Duration remaining;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final secs = remaining.inSeconds.clamp(0, 3600);
    final isUrgent = secs < 10;
    final mins = secs ~/ 60;
    final remSecs = secs % 60;
    final text = mins > 0
        ? '$mins:${remSecs.toString().padLeft(2, '0')}'
        : '${secs}s';

    final color = isUrgent ? GilousColors.penaltyRed : GilousColors.lemonAccent;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.timer_rounded, size: 18, color: color),
          const SizedBox(width: 6),
          if (label != null) ...<Widget>[
            Text(
              '$label ',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: color,
                fontSize: 13,
              ),
            ),
          ],
          SizedBox(
            width: 56,
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
