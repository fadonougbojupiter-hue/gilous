import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Palette officielle « Fantasy Royal — Palais des Lettres » (référence : accueil).
/// Anciens noms conservés comme alias pour ne casser aucun écran existant.
class GilousColors {
  // Bleu nuit profond : arrière-plan principal.
  static const Color nightTop = Color(0xFF0B1026);
  static const Color nightMid = Color(0xFF1B1050);
  static const Color nightBottom = Color(0xFF2A1470);
  static const Color indigoDeep = Color(0xFF14183D);
  // Bleu royal : panneaux, cartes, surfaces.
  static const Color royalBlue = Color(0xFF24307E);
  static const Color indigoSurface = Color(0xFF1E2456);
  static const Color indigoCard = Color(0xFF272E6B);
  static const Color royalCard = Color(0xFF2A1A6E);
  // Violet profond / lumineux.
  static const Color violetDeep = Color(0xFF4A148C);
  static const Color violetLight = Color(0xFF7C4DFF);
  static const Color violetSoft = Color(0xFF9D7BFF);
  // Or / jaune doré : boutons importants, récompenses.
  static const Color goldLight = Color(0xFFFFE27A);
  static const Color gold = Color(0xFFF5B301);
  static const Color goldDeep = Color(0xFFB97A00);
  static const Color lemonAccent = Color(0xFFF7E03C);
  // Tuiles crème (lettres de jeu).
  static const Color creamTile = Color(0xFFFFF6DF);
  static const Color creamBorder = Color(0xFFE4D2A7);
  // États.
  static const Color penaltyRed = Color(0xFFFF4D5A);
  static const Color successGreen = Color(0xFF38D399);
  // Textes.
  static const Color textLight = Color(0xFFF6F7FB);
  static const Color textMuted = Color(0xFFB3B9DC);
  static const Color lavender = Color(0xFFC9C4F2);
  static const Color onGold = Color(0xFF2A1A00);

  static const LinearGradient nightGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[nightTop, nightMid, nightBottom],
  );
  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[goldLight, gold, goldDeep],
  );
  static const LinearGradient violetGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[violetLight, violetDeep],
  );
  static const LinearGradient royalGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[royalBlue, nightMid],
  );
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
  GilousAvatar(0, 'Bot', Icons.smart_toy, GilousColors.lemonAccent),
  GilousAvatar(1, 'Étoile', Icons.star_rounded, Color(0xFFF7E03C)),
  GilousAvatar(2, 'Éclair', Icons.bolt_rounded, Color(0xFFFF9F43)),
  GilousAvatar(3, 'Plume', Icons.edit_rounded, Color(0xFF54A0FF)),
  GilousAvatar(
    4,
    'Couronne',
    Icons.workspace_premium_rounded,
    Color(0xFFFFD32A),
  ),
  GilousAvatar(5, 'Fusée', Icons.rocket_launch_rounded, Color(0xFFFF6B6B)),
  GilousAvatar(6, 'Hiboux', Icons.visibility_rounded, Color(0xFF5F27CD)),
  GilousAvatar(7, 'Boussole', Icons.explore_rounded, Color(0xFF1DD1A1)),
  GilousAvatar(8, 'Note', Icons.music_note_rounded, Color(0xFFFF9FF3)),
  GilousAvatar(
    9,
    'Flamme',
    Icons.local_fire_department_rounded,
    Color(0xFFEE5253),
  ),
  GilousAvatar(10, 'Feuille', Icons.eco_rounded, Color(0xFF10AC84)),
  GilousAvatar(11, 'Diamant', Icons.diamond_rounded, Color(0xFF48DBFB)),
  GilousAvatar(12, 'Trophée', Icons.emoji_events_rounded, Color(0xFFFECA57)),
];

GilousAvatar avatarById(int id) => gilousAvatars.firstWhere(
  (a) => a.id == id,
  orElse: () => gilousAvatars.first,
);

/// Couleur d'un rang (source unique, réutilisée accueil/profil/arène).
Color gilousRankColor(Object rank) {
  // Comparaison par nom pour éviter un couplage au type de gilous_progress ici.
  switch (rank.toString().split('.').last) {
    case 'bronze':
      return const Color(0xFFCD7F32);
    case 'silver':
      return const Color(0xFFC0C0C0);
    case 'gold':
      return const Color(0xFFFFD700);
    case 'platinum':
      return const Color(0xFFE5E4E2);
    case 'diamond':
      return const Color(0xFFB9F2FF);
    case 'legend':
      return const Color(0xFFF7E03C);
    default:
      return GilousColors.goldLight;
  }
}

class GilousThemePalette {
  const GilousThemePalette(
    this.primary,
    this.secondary,
    this.surface,
    this.card,
    this.top,
    this.mid,
    this.bottom,
    this.onPrimary,
  );
  final Color primary, secondary, surface, card, top, mid, bottom, onPrimary;
  LinearGradient get backgroundGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [top, mid, bottom],
  );
}

GilousThemePalette gilousThemePaletteFor(int id) => switch (id) {
  1 => const GilousThemePalette(
    Color(0xFFFFD700),
    Color(0xFFFF8F00),
    Color(0xFF2B1E07),
    Color(0xFF3A2A0A),
    Color(0xFF1C1203),
    Color(0xFF2E1F05),
    Color(0xFF453005),
    Color(0xFF2A1A00),
  ),
  2 => const GilousThemePalette(
    Color(0xFF00E5FF),
    Color(0xFFFF2E88),
    Color(0xFF160A2E),
    Color(0xFF200F42),
    Color(0xFF050510),
    Color(0xFF12002E),
    Color(0xFF2A0050),
    Color(0xFF001318),
  ),
  3 => const GilousThemePalette(
    Color(0xFF9D7BFF),
    Color(0xFF00BFA5),
    Color(0xFF1E1033),
    Color(0xFF2A1845),
    Color(0xFF0D0221),
    Color(0xFF1E0A3C),
    Color(0xFF2E1065),
    Color(0xFFFFFFFF),
  ),
  4 => const GilousThemePalette(
    Color(0xFF38BDF8),
    Color(0xFF818CF8),
    Color(0xFF0F172A),
    Color(0xFF1E293B),
    Color(0xFF020617),
    Color(0xFF0F172A),
    Color(0xFF1E1B4B),
    Color(0xFF082F49),
  ),
  5 => const GilousThemePalette(
    Color(0xFFFFD700),
    Color(0xFFFF6D00),
    Color(0xFF2E0A0A),
    Color(0xFF3D1212),
    Color(0xFF1A0505),
    Color(0xFF2E0A0A),
    Color(0xFF451A03),
    Color(0xFF2A1A00),
  ),
  _ => const GilousThemePalette(
    GilousColors.gold,
    GilousColors.violetLight,
    GilousColors.indigoSurface,
    GilousColors.indigoCard,
    GilousColors.nightTop,
    GilousColors.nightMid,
    GilousColors.nightBottom,
    GilousColors.onGold,
  ),
};

ThemeData buildGilousTheme({bool highContrast = false, int themeId = 0}) {
  final palette = gilousThemePaletteFor(themeId);
  final surface = highContrast ? palette.mid : palette.surface;
  final cardColor = highContrast ? palette.surface : palette.card;
  final goldBorder = palette.primary.withValues(alpha: 0.45);
  final softBorder = Colors.white.withValues(alpha: 0.10);

  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    // Transparent : le dégradé royal est fourni par GilousBackground
    // (MaterialApp.builder dans main.dart) derrière tous les écrans.
    scaffoldBackgroundColor: Colors.transparent,
    colorScheme: ColorScheme.dark(
      primary: palette.primary,
      onPrimary: palette.onPrimary,
      secondary: palette.secondary,
      onSecondary: Colors.white,
      tertiary: palette.primary,
      surface: surface,
      onSurface: GilousColors.textLight,
      error: GilousColors.penaltyRed,
      onError: Colors.white,
      outline: softBorder,
    ),
    textTheme: base.textTheme
        .apply(
          fontFamily: 'Nunito',
          bodyColor: GilousColors.textLight,
          displayColor: GilousColors.textLight,
        )
        .copyWith(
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
          bodyMedium: const TextStyle(
            color: GilousColors.textLight,
            height: 1.35,
          ),
          bodySmall: const TextStyle(color: GilousColors.lavender, height: 1.3),
          labelLarge: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            color: GilousColors.textLight,
          ),
        ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: GilousColors.textLight,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: GilousColors.textLight,
      ),
      iconTheme: IconThemeData(color: palette.primary),
    ),
    // Bouton principal : or (même action = même style partout).
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: palette.primary,
        foregroundColor: palette.onPrimary,
        disabledBackgroundColor: palette.primary.withValues(alpha: 0.45),
        disabledForegroundColor: palette.onPrimary.withValues(alpha: 0.6),
        elevation: 4,
        shadowColor: palette.primary.withValues(alpha: 0.45),
        textStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: palette.secondary,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    // Bouton secondaire : violet profond, bordure lavande.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: GilousColors.lavender,
        side: BorderSide(color: palette.secondary.withValues(alpha: 0.7)),
        backgroundColor: palette.secondary.withValues(alpha: 0.25),
        textStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    // Bouton discret.
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: palette.primary,
        textStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: palette.surface.withValues(alpha: 0.9),
        foregroundColor: GilousColors.lavender,
        selectedBackgroundColor: palette.primary,
        selectedForegroundColor: palette.onPrimary,
        side: BorderSide(color: goldBorder),
        textStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    cardTheme: CardThemeData(
      color: cardColor.withValues(alpha: 0.94),
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.35),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: softBorder),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.surface.withValues(alpha: 0.92),
      labelStyle: const TextStyle(color: GilousColors.lavender),
      hintStyle: TextStyle(
        color: GilousColors.textMuted.withValues(alpha: 0.8),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: softBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: softBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: GilousColors.penaltyRed),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: GilousColors.penaltyRed,
          width: 1.6,
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cardColor,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: goldBorder),
      ),
      titleTextStyle: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: GilousColors.textLight,
      ),
      contentTextStyle: const TextStyle(
        color: GilousColors.lavender,
        fontSize: 14,
        height: 1.4,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: cardColor,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: cardColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: softBorder),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: palette.surface,
      contentTextStyle: const TextStyle(color: GilousColors.textLight),
      actionTextColor: GilousColors.goldLight,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: goldBorder),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: GilousColors.indigoSurface,
      selectedColor: palette.primary.withValues(alpha: 0.85),
      labelStyle: const TextStyle(color: GilousColors.textLight),
      secondaryLabelStyle: const TextStyle(color: GilousColors.lavender),
      side: BorderSide(color: softBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: palette.primary,
      linearTrackColor: Color(0x1FFFFFFF),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? palette.onPrimary
            : GilousColors.lavender,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? palette.primary
            : GilousColors.indigoSurface,
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: palette.primary,
      inactiveTrackColor: Colors.white.withValues(alpha: 0.15),
      thumbColor: palette.primary,
      overlayColor: palette.primary.withValues(alpha: 0.2),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? palette.primary
            : GilousColors.lavender,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? palette.primary
            : Colors.transparent,
      ),
      checkColor: WidgetStateProperty.all(GilousColors.onGold),
      side: const BorderSide(color: GilousColors.lavender),
    ),
    listTileTheme: ListTileThemeData(
      textColor: GilousColors.textLight,
      iconColor: palette.primary,
      subtitleTextStyle: TextStyle(color: GilousColors.lavender, fontSize: 13),
    ),
    dividerTheme: DividerThemeData(
      color: Colors.white.withValues(alpha: 0.10),
      thickness: 1,
    ),
    iconTheme: IconThemeData(color: palette.primary),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
      },
    ),
  );
}
