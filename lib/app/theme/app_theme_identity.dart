import 'package:flutter/material.dart';
import 'package:nuvtune/app/theme/design_tokens.dart';

/// Estilo de las superficies: qué material y qué geometría aparenta la
/// interfaz. Es la única definición de la forma de las piezas: portadas,
/// paneles, controles y la miniatura de cada tema la leen de aquí.
enum SurfaceStyle {
  glass('glass', 'Glass', 'Vidrio esmerilado con profundidad'),
  flat('flat', 'Flat', 'Geometría plana, sin desenfoque'),
  paper('paper', 'Paper', 'Tarjetas claras con sombra suave'),
  vinyl('vinyl', 'Vinilo', 'Portadas convertidas en discos'),
  neon('neon', 'Neón', 'Esquinas cortadas y contornos que brillan'),
  poster('poster', 'Póster', 'Trazo grueso y sombra dura');

  const SurfaceStyle(this.id, this.label, this.description);

  final String id;
  final String label;
  final String description;

  /// Intensidad de vidrio equivalente. Solo `glass` desenfoca.
  GlassIntensity get glassIntensity => switch (this) {
    SurfaceStyle.glass => GlassIntensity.strong,
    SurfaceStyle.flat ||
    SurfaceStyle.paper ||
    SurfaceStyle.vinyl ||
    SurfaceStyle.neon ||
    SurfaceStyle.poster => GlassIntensity.subtle,
  };

  double get cardElevation => this == SurfaceStyle.paper ? 2 : 0;

  /// Cuánto se redondean las esquinas respecto al radio base de cada
  /// componente. En `neon` es el tamaño del corte en bisel.
  double get cornerScale => switch (this) {
    SurfaceStyle.glass => 1,
    SurfaceStyle.flat => 0.12,
    SurfaceStyle.paper => 0.45,
    SurfaceStyle.vinyl => 0.8,
    SurfaceStyle.neon => 0.75,
    SurfaceStyle.poster => 0,
  };

  double corner(double base) => base * cornerScale;

  /// Forma de una pieza cuyo radio base es [base].
  OutlinedBorder shape(double base, {BorderSide side = BorderSide.none}) {
    final radius = BorderRadius.circular(corner(base));
    return this == SurfaceStyle.neon
        ? BeveledRectangleBorder(borderRadius: radius, side: side)
        : RoundedRectangleBorder(borderRadius: radius, side: side);
  }

  /// Forma de una portada: en vinilo es un disco.
  OutlinedBorder coverShape(double base, {BorderSide side = BorderSide.none}) =>
      this == SurfaceStyle.vinyl
      ? CircleBorder(side: side)
      : shape(base, side: side);

  /// Contorno propio de la superficie. Las que no tienen uno usan [plain].
  BorderSide outline(
    Color accent,
    Color ink, {
    BorderSide plain = BorderSide.none,
  }) => switch (this) {
    SurfaceStyle.vinyl => BorderSide(color: accent.withValues(alpha: 0.45)),
    SurfaceStyle.neon => BorderSide(color: accent, width: 1.4),
    SurfaceStyle.poster => BorderSide(color: ink, width: 2.5),
    SurfaceStyle.glass || SurfaceStyle.flat || SurfaceStyle.paper => plain,
  };

  /// Sombra de los paneles: resplandor en neón, bloque desplazado en póster.
  List<BoxShadow> shadows(Color accent, Color ink) => switch (this) {
    SurfaceStyle.neon => [
      BoxShadow(color: accent.withValues(alpha: 0.45), blurRadius: 12),
    ],
    SurfaceStyle.poster => [BoxShadow(color: ink, offset: const Offset(4, 4))],
    SurfaceStyle.glass ||
    SurfaceStyle.flat ||
    SurfaceStyle.paper ||
    SurfaceStyle.vinyl => const [],
  };

  static SurfaceStyle byId(String? id) =>
      values.firstWhere((value) => value.id == id, orElse: () => glass);
}

/// Personalidad del texto y los iconos.
enum TypographyStyle {
  expressive('expressive', 'Expresivo', 'Títulos con carácter'),
  minimal('minimal', 'Minimal', 'Monoespaciado y sobrio'),
  editorial('editorial', 'Editorial', 'Serifa amplia y serena'),
  vintage('vintage', 'Vintage', 'Serifa en cursiva'),
  condensed('condensed', 'Condensado', 'Mayúsculas estrechas y espaciadas'),
  headline('headline', 'Titular', 'Mayúsculas muy gruesas');

  const TypographyStyle(this.id, this.label, this.description);

  final String id;
  final String label;
  final String description;

  /// Familia de los títulos. El texto corrido se queda en Space Grotesk; las
  /// demás son familias genéricas de Android.
  String get titleFont => switch (this) {
    TypographyStyle.expressive => Tokens.fontFamily,
    TypographyStyle.minimal => 'monospace',
    TypographyStyle.editorial || TypographyStyle.vintage => 'serif',
    TypographyStyle.condensed => 'sans-serif-condensed',
    TypographyStyle.headline => 'sans-serif',
  };

  FontStyle get titleSlant => this == TypographyStyle.vintage
      ? FontStyle.italic
      : FontStyle.normal;

  /// Si los encabezados de sección van en mayúsculas.
  bool get uppercaseSections =>
      this == TypographyStyle.condensed || this == TypographyStyle.headline;

  /// Factor sobre el tamaño base. Se mantiene cerca de 1 a propósito: pasado
  /// ese margen la interfaz deja de caber en pantallas estrechas.
  double get scale => switch (this) {
    TypographyStyle.expressive => 1.0,
    TypographyStyle.minimal => 0.96,
    TypographyStyle.editorial => 1.05,
    TypographyStyle.vintage => 1.06,
    TypographyStyle.condensed => 1.08,
    TypographyStyle.headline => 1.02,
  };

  double get titleSpacing => switch (this) {
    TypographyStyle.expressive => -0.4,
    TypographyStyle.minimal => 0,
    TypographyStyle.editorial => 0.2,
    TypographyStyle.vintage => 0,
    TypographyStyle.condensed => 1.4,
    TypographyStyle.headline => -0.2,
  };

  FontWeight get titleWeight => switch (this) {
    TypographyStyle.expressive => FontWeight.w700,
    TypographyStyle.minimal => FontWeight.w600,
    TypographyStyle.editorial => FontWeight.w500,
    TypographyStyle.vintage => FontWeight.w600,
    TypographyStyle.condensed => FontWeight.w700,
    TypographyStyle.headline => FontWeight.w900,
  };

  static TypographyStyle byId(String? id) =>
      values.firstWhere((value) => value.id == id, orElse: () => expressive);
}

/// Cuánta información cabe en pantalla.
enum LayoutDensity {
  compact('compact', 'Compacto', 'Más contenido a la vista'),
  balanced('balanced', 'Equilibrado', 'El reparto por defecto'),
  airy('airy', 'Aireado', 'Más aire entre elementos');

  const LayoutDensity(this.id, this.label, this.description);

  final String id;
  final String label;
  final String description;

  VisualDensity get visualDensity => switch (this) {
    LayoutDensity.compact => VisualDensity.compact,
    LayoutDensity.balanced => VisualDensity.standard,
    LayoutDensity.airy => const VisualDensity(horizontal: 1, vertical: 1),
  };

  /// Factor de separación para los espacios que se calculan a mano.
  double get spacingScale => switch (this) {
    LayoutDensity.compact => 0.84,
    LayoutDensity.balanced => 1.0,
    LayoutDensity.airy => 1.2,
  };

  static LayoutDensity byId(String? id) =>
      values.firstWhere((value) => value.id == id, orElse: () => balanced);
}

/// Identidad visual completa de la aplicación.
///
/// Existe porque los ajustes sueltos (modo, profundidad, vidrio, acento) podían
/// combinarse en resultados incoherentes y, sobre todo, indistinguibles entre
/// sí: elegir «claro» u «oscuro» no cambiaba la personalidad de la interfaz.
/// Cada identidad fija de una vez brillo, fondo, superficie, tipografía,
/// densidad y acento, y el usuario puede desviarse después eje por eje.
enum AppThemeIdentity {
  nebulaGlass(
    'nebulaGlass',
    'Nebula Glass',
    ['Cósmico', 'Premium', 'Inmersivo'],
    Brightness.dark,
    BackgroundDepth.violet,
    SurfaceStyle.glass,
    TypographyStyle.expressive,
    LayoutDensity.balanced,
    'nebula',
  ),
  amoledMono(
    'amoledMono',
    'AMOLED Mono',
    ['Minimalista', 'Ultra oscuro', 'Eficiente'],
    Brightness.dark,
    BackgroundDepth.pureBlack,
    SurfaceStyle.flat,
    TypographyStyle.minimal,
    LayoutDensity.compact,
    'aurora',
  ),
  paperLoft(
    'paperLoft',
    'Paper Loft',
    ['Cálido', 'Editorial', 'Sereno'],
    Brightness.light,
    BackgroundDepth.warm,
    SurfaceStyle.paper,
    TypographyStyle.editorial,
    LayoutDensity.airy,
    'solar',
  ),
  vinylRoom(
    'vinylRoom',
    'Sala de Vinilo',
    ['Retro', 'Analógico', 'Cálido'],
    Brightness.dark,
    BackgroundDepth.warm,
    SurfaceStyle.vinyl,
    TypographyStyle.vintage,
    LayoutDensity.airy,
    'ruby',
  ),
  neonClub(
    'neonClub',
    'Neón Club',
    ['Eléctrico', 'Biselado', 'Nocturno'],
    Brightness.dark,
    BackgroundDepth.night,
    SurfaceStyle.neon,
    TypographyStyle.condensed,
    LayoutDensity.balanced,
    'magenta',
  ),
  posterPop(
    'posterPop',
    'Cartel Pop',
    ['Audaz', 'Gráfico', 'Contrastado'],
    Brightness.light,
    BackgroundDepth.monochrome,
    SurfaceStyle.poster,
    TypographyStyle.headline,
    LayoutDensity.balanced,
    'ice',
  );

  const AppThemeIdentity(
    this.id,
    this.name,
    this.tags,
    this.brightness,
    this.depth,
    this.surface,
    this.typography,
    this.density,
    this.accentId,
  );

  final String id;
  final String name;
  final List<String> tags;
  final Brightness brightness;
  final BackgroundDepth depth;
  final SurfaceStyle surface;
  final TypographyStyle typography;
  final LayoutDensity density;
  final String accentId;

  AccentIdentity get accent => AccentIdentity.byId(accentId);

  /// Color de fondo representativo, para la tarjeta de selección.
  Color get previewBackground => switch (this) {
    AppThemeIdentity.nebulaGlass => const Color(0xFF120A24),
    AppThemeIdentity.amoledMono => const Color(0xFF000000),
    AppThemeIdentity.paperLoft => const Color(0xFFF6EFE6),
    AppThemeIdentity.vinylRoom => const Color(0xFF160D0D),
    AppThemeIdentity.neonClub => const Color(0xFF0B0F17),
    AppThemeIdentity.posterPop => const Color(0xFFF6F6F6),
  };

  Color get previewSurface => switch (this) {
    AppThemeIdentity.nebulaGlass => const Color(0xFF1E1235),
    AppThemeIdentity.amoledMono => const Color(0xFF0D0D0D),
    AppThemeIdentity.paperLoft => const Color(0xFFFFFBF5),
    AppThemeIdentity.vinylRoom => const Color(0xFF241515),
    AppThemeIdentity.neonClub => const Color(0xFF131726),
    AppThemeIdentity.posterPop => const Color(0xFFFFFFFF),
  };

  Color get previewText => switch (this) {
    AppThemeIdentity.paperLoft => const Color(0xFF2A2420),
    AppThemeIdentity.posterPop => const Color(0xFF111111),
    _ => const Color(0xFFF4F1FA),
  };

  static AppThemeIdentity byId(String? id) =>
      values.firstWhere((value) => value.id == id, orElse: () => nebulaGlass);
}
