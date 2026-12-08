import 'package:flutter/material.dart';

class GilousColors {
  static const Color indigoDeep = Color(0xFF14183D);
  static const Color indigoSurface = Color(0xFF1E2456);
  static const Color indigoCard = Color(0xFF272E6B);
  static const Color creamTile = Color(0xFFFFF6DF);
  static const Color creamBorder = Color(0xFFE4D2A7);
  static const Color lemonAccent = Color(0xFFF7E03C);
  static const Color penaltyRed = Color(0xFFFF4D5A);
  static const Color successGreen = Color(0xFF38D399);
  static const Color textLight = Color(0xFFF6F7FB);
  static const Color textMuted = Color(0xFFB3B9DC);
}

class GilousAvatar {
  const GilousAvatar(this.id, this.label, this.icon, this.color);

  final int id;
  final String label;
  final IconData icon;
  final Color color;
}

/// 12 avatars locaux (Section 3.1 & 5).
const List<GilousAvatar> gilousAvatars = <GilousAvatar>[
  GilousAvatar(0, 'Bot', Icons.extension_rounded, GilousColors.lemonAccent),
  GilousAvatar(1, 'Étoile', Icons.star_rounded, Color(0xFFF7E03C)),
  GilousAvatar(2, 'Éclair', Icons.bolt_rounded, Color(0xFFFF9F43)),
  GilousAvatar(3, 'Plume', Icons.edit_rounded, Color(0xFF54A0FF)),
  GilousAvatar(4, 'Couronne', Icons.workspace_premium_rounded, Color(0xFFFFD32A)),
  GilousAvatar(5, 'Fusée', Icons.rocket_launch_rounded, Color(0xFFFF6B6B)),
  GilousAvatar(6, 'Hiboux', Icons.visibility_rounded, Color(0xFF5F27CD)),
  GilousAvatar(7, 'Boussole', Icons.explore_rounded, Color(0xFF1DD1A1)),
  GilousAvatar(8, 'Note', Icons.music_note_rounded, Color(0xFFFF9FF3)),
  GilousAvatar(9, 'Flamme', Icons.local_fire_department_rounded, Color(0xFFEE5253)),
  GilousAvatar(10, 'Feuille', Icons.eco_rounded, Color(0xFF10AC84)),
  GilousAvatar(11, 'Diamant', Icons.diamond_rounded, Color(0xFF48DBFB)),
  GilousAvatar(12, 'Trophée', Icons.emoji_events_rounded, Color(0xFFFECA57)),
];

GilousAvatar avatarById(int id) => gilousAvatars.firstWhere(
      (a) => a.id == id,
      orElse: () => gilousAvatars.first,
    );

ThemeData buildGilousTheme({bool highContrast = false}) {
  final bg = highContrast ? const Color(0xFF0B0E26) : GilousColors.indigoDeep;
  final surface =
      highContrast ? const Color(0xFF161C47) : GilousColors.indigoSurface;

  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: bg,
    colorScheme: ColorScheme.dark(
      primary: GilousColors.lemonAccent,
      onPrimary: GilousColors.indigoDeep,
      secondary: GilousColors.creamTile,
      onSecondary: GilousColors.indigoDeep,
      surface: surface,
      onSurface: GilousColors.textLight,
      error: GilousColors.penaltyRed,
      onError: Colors.white,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: 'Nunito',
      bodyColor: GilousColors.textLight,
      displayColor: GilousColors.textLight,
    ).copyWith(
      headlineLarge: const TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w700,
        color: GilousColors.textLight,
      ),
      headlineMedium: const TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w700,
        color: GilousColors.textLight,
      ),
      titleLarge: const TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w600,
        color: GilousColors.textLight,
      ),
      titleMedium: const TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w600,
        color: GilousColors.textLight,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: GilousColors.textLight,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: GilousColors.textLight,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: GilousColors.lemonAccent,
        foregroundColor: GilousColors.indigoDeep,
        textStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    cardTheme: CardThemeData(
      color: GilousColors.indigoCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
      ),
    ),
  );
}
