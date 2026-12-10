import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvtune/app/theme/app_theme_identity.dart';
import 'package:nuvtune/app/theme/theme_scope.dart';
import 'package:nuvtune/core/platform/music_engine.g.dart';
import 'package:nuvtune/core/providers.dart';
import 'package:nuvtune/data/repositories/cover_repository.dart';
import 'package:nuvtune/shared/widgets/cover_cache.dart';

/// Portada de una cancion.
///
/// Resuelve las tres procedencias que distingue el requerimiento seccion 7.2, en
/// este orden de prioridad:
///  1. Portada personalizada de la cancion, guardada solo por la aplicacion.
///  2. Portada personalizada del album.
///  3. Portada incrustada en el archivo, que resuelve el motor.
/// Si no hay ninguna, se dibuja un marcador con la inicial.
class CoverArt extends ConsumerWidget {
  const CoverArt({
    required this.song,
    this.size = 56,
    this.borderRadius = 12,
    this.fallback,
    this.themedShape = true,
    super.key,
  });

  final Song? song;
  final double size;
  final double borderRadius;
  final Widget? fallback;

  /// Si la forma sigue la superficie del tema. El reproductor fija la suya.
  final bool themedShape;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final art = _art(context, ref);
    if (themedShape) {
      return _ThemedFrame(size: size, radius: borderRadius, child: art);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: art,
    );
  }

  /// La imagen cuadrada, sin recortar: la forma la pone quien la enmarca.
  Widget _art(BuildContext context, WidgetRef ref) {
    final current = song;

    if (current == null) {
      return _Placeholder(size: size, letter: null, fallback: fallback);
    }

    final customCovers =
        ref.watch(customCoversProvider).valueOrNull ?? const {};
    final customPath =
        customCovers[CoverRepository.songTarget(current.id)] ??
        customCovers[CoverRepository.albumTarget(current.albumId)];

    if (customPath != null && File(customPath).existsSync()) {
      return Image.file(
        File(customPath),
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: _cacheDimension(context),
      );
    }

    if (!current.hasCover) {
      return _Placeholder(
        size: size,
        letter: _initialOf(current),
        fallback: fallback,
      );
    }

    return _EmbeddedCover(
      song: current,
      size: size,
      requestSize: _requestSize(),
      fallback: fallback,
    );
  }

  int _requestSize() {
    if (size <= 72) return CoverCache.listSize;
    if (size <= 360) return CoverCache.gridSize;
    return CoverCache.playerSize;
  }

  /// Se decodifica a la resolucion en pixeles que realmente ocupa en pantalla.
  int _cacheDimension(BuildContext context) =>
      (size * MediaQuery.devicePixelRatioOf(context)).round();

  static String _initialOf(Song song) => song.title.isEmpty
      ? '?'
      : song.title.trim().characters.first.toUpperCase();
}

class _EmbeddedCover extends ConsumerWidget {
  const _EmbeddedCover({
    required this.song,
    required this.size,
    required this.requestSize,
    this.fallback,
  });

  final Song song;
  final double size;
  final int requestSize;
  final Widget? fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cache = ref.watch(coverCacheProvider);

    return FutureBuilder<Uint8List?>(
      future: cache.thumbnail(song.id, requestSize),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: bytes == null
              ? _Placeholder(
                  key: const ValueKey('cover-placeholder'),
                  size: size,
                  letter: CoverArt._initialOf(song),
                  fallback: fallback,
                )
              : Image.memory(
                  bytes,
                  key: ValueKey('cover-${song.id}-$requestSize'),
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
        );
      },
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.size,
    required this.letter,
    this.fallback,
    super.key,
  });

  final double size;
  final String? letter;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    if (fallback != null) {
      return SizedBox.square(dimension: size, child: fallback);
    }
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.surfaceContainerHighest, scheme.surfaceContainerHigh],
        ),
      ),
      alignment: Alignment.center,
      child: letter == null
          ? Icon(
              Icons.music_note_rounded,
              size: size * 0.45,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
            )
          : Text(
              letter!,
              style: TextStyle(
                fontSize: size * 0.38,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
    );
  }
}

/// Recorta y enmarca una portada según la superficie del tema.
class _ThemedFrame extends StatelessWidget {
  const _ThemedFrame({
    required this.size,
    required this.radius,
    required this.child,
  });

  final double size;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final surface = ThemeScope.of(context).surface;
    final scheme = Theme.of(context).colorScheme;
    final clipped = ClipPath(
      clipper: ShapeBorderClipper(shape: surface.coverShape(radius)),
      child: child,
    );

    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: ShapeDecoration(
          shape: surface.coverShape(
            radius,
            side: surface.outline(scheme.primary, scheme.onSurface),
          ),
        ),
        child: surface == SurfaceStyle.vinyl
            ? CustomPaint(
                foregroundPainter: _DiscPainter(
                  hole: scheme.surface,
                  rim: scheme.primary,
                ),
                child: clipped,
              )
            : clipped,
      ),
    );
  }
}

/// Surcos y agujero central que convierten una portada redonda en un disco.
class _DiscPainter extends CustomPainter {
  const _DiscPainter({required this.hole, required this.rim});

  final Color hole;
  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.black.withValues(alpha: 0.32);
    for (final factor in const [0.62, 0.76, 0.9]) {
      canvas.drawCircle(center, radius * factor, groove);
    }
    canvas.drawCircle(center, radius * 0.16, Paint()..color = hole);
    canvas.drawCircle(
      center,
      radius * 0.16,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = rim,
    );
  }

  @override
  bool shouldRepaint(_DiscPainter old) => old.hole != hole || old.rim != rim;
}

/// Portada de un grupo (album, artista, carpeta) o de una lista.
class GroupCover extends StatelessWidget {
  const GroupCover({
    required this.song,
    this.customPath,
    this.size = 160,
    this.borderRadius = 16,
    this.icon = Icons.album_rounded,
    super.key,
  });

  final Song? song;
  final String? customPath;
  final double size;
  final double borderRadius;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final path = customPath;
    if (path != null && File(path).existsSync()) {
      return _ThemedFrame(
        size: size,
        radius: borderRadius,
        child: Image.file(
          File(path),
          width: size,
          height: size,
          fit: BoxFit.cover,
          cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
        ),
      );
    }

    if (song != null) {
      return CoverArt(song: song, size: size, borderRadius: borderRadius);
    }

    final scheme = Theme.of(context).colorScheme;
    return _ThemedFrame(
      size: size,
      radius: borderRadius,
      child: ColoredBox(
        color: scheme.surfaceContainerHigh,
        child: Icon(icon, size: size * 0.4, color: scheme.onSurfaceVariant),
      ),
    );
  }
}
