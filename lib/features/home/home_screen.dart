import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nuvtune/app/localization/strings.dart';
import 'package:nuvtune/app/theme/design_tokens.dart';
import 'package:nuvtune/app/theme/theme_scope.dart';
import 'package:nuvtune/data/db/database.dart';
import 'package:nuvtune/core/platform/engine_bridge.dart';
import 'package:nuvtune/core/platform/music_engine.g.dart';
import 'package:nuvtune/core/providers.dart';
import 'package:nuvtune/core/utils/formatters.dart';
import 'package:nuvtune/data/repositories/library_repository.dart';
import 'package:nuvtune/features/library/library_controller.dart';
import 'package:nuvtune/features/player/player_controller.dart';
import 'package:nuvtune/shared/widgets/cover_art.dart';
import 'package:nuvtune/shared/widgets/empty_state.dart';
import 'package:nuvtune/shared/widgets/glass.dart';
import 'package:nuvtune/shared/widgets/song_actions_sheet.dart';
import 'package:nuvtune/shared/widgets/song_tile.dart';

/// Pantalla Inicio con las secciones configurables del requerimiento
/// seccion 11.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(libraryProvider);
    final settings = ref.watch(settingsProvider).valueOrNull;
    final enabledSections = sectionsOf(settings);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: Tokens.gutter,
        title: const _HomeTitle(),
        actions: [
          IconButton(
            tooltip: AppStrings.equalizer,
            icon: const Icon(Icons.graphic_eq_rounded),
            onPressed: () => context.push('/equalizer'),
          ),
          IconButton(
            tooltip: 'Configurar secciones',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => _showSectionSettings(context),
          ),
          const SizedBox(width: Tokens.space1),
        ],
      ),
      body: library.isEmpty
          ? EmptyState(
              icon: Icons.library_music_outlined,
              title: library.isScanning
                  ? AppStrings.scanning
                  : AppStrings.emptyLibrary,
              message: library.isScanning ? null : AppStrings.emptyLibraryHint,
              actionLabel: library.isScanning ? null : AppStrings.rescanLibrary,
              onAction: library.isScanning
                  ? null
                  : () => ref.read(libraryProvider.notifier).scan(force: true),
            )
          : _HomeBody(
              sections: enabledSections,
              songs: library.songs,
              buildSection: (section) =>
                  _buildSection(context, ref, section, library.songs),
            ),
    );
  }

  Widget _buildSection(
    BuildContext context,
    WidgetRef ref,
    HomeSection section,
    List<Song> allSongs,
  ) {
    final repository = ref.watch(libraryRepositoryProvider);

    switch (section) {
      case HomeSection.continueListening:
        final current = ref.watch(
          playbackProvider.select((state) => state.currentSong),
        );
        if (current == null) return const SizedBox.shrink();
        return _ContinueCard(song: current);

      case HomeSection.favorites:
        final ids = ref.watch(favoriteIdsProvider).valueOrNull ?? const {};
        final songs = allSongs.where((song) => ids.contains(song.id)).toList();
        return _SongRow(
          title: AppStrings.homeFavorites,
          route: '/collection/favorites',
          songs: songs,
        );

      case HomeSection.recentlyPlayed:
        final ids =
            ref.watch(recentlyPlayedIdsProvider).valueOrNull ?? const [];
        return _SongRow(
          title: AppStrings.homeRecentlyPlayed,
          route: '/collection/recently-played',
          songs: repository.songsByIds(ids),
        );

      case HomeSection.recentAlbums:
        return _AlbumRow(
          title: AppStrings.homeRecentAlbums,
          albums: repository.recentAlbums(),
        );

      case HomeSection.mostPlayed:
        final ids = ref.watch(mostPlayedIdsProvider).valueOrNull ?? const [];
        return _SongRow(
          title: AppStrings.homeMostPlayed,
          route: '/collection/most-played',
          songs: repository.songsByIds(ids),
        );

      case HomeSection.featuredPlaylists:
        final playlists = ref.watch(playlistsProvider).valueOrNull ?? const [];
        final counts =
            ref.watch(playlistSongCountsProvider).valueOrNull ?? const {};
        if (playlists.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: AppStrings.homeFeaturedPlaylists,
              actionLabel: 'Ver todas',
              onAction: () => context.go('/playlists'),
            ),
            for (final playlist in playlists.take(4))
              ListTile(
                leading: GroupCover(
                  song: null,
                  customPath: playlist.coverPath,
                  size: 48,
                  borderRadius: 12,
                  icon: Icons.queue_music_rounded,
                ),
                title: Text(playlist.name),
                subtitle: Text(Formatters.trackCount(counts[playlist.id] ?? 0)),
                onTap: () => context.push('/playlist/${playlist.id}'),
              ),
          ],
        );
    }
  }

  /// Secciones activas, en el orden en que se muestran. Unica lectura de este
  /// dato: Inicio y la hoja de configuracion pasan por aqui.
  static List<HomeSection> sectionsOf(AppSetting? settings) {
    if (settings == null) return HomeSection.values;
    final decoded = _decodeSections(settings.homeSectionsJson);
    return decoded.isEmpty ? HomeSection.values : decoded;
  }

  static List<HomeSection> _decodeSections(String source) {
    // El JSON guarda las claves de las secciones activas, en orden.
    final decoded = jsonDecode(source);
    if (decoded is! List) return const [];
    return decoded
        .whereType<String>()
        .map(HomeSection.fromKey)
        .whereType<HomeSection>()
        .toList();
  }

  void _showSectionSettings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _SectionSettingsSheet(),
    );
  }
}

/// Marca de la aplicación en la barra superior, con el degradado de identidad.
class _HomeTitle extends StatelessWidget {
  const _HomeTitle();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        GradientText(
          AppStrings.appName,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        Text(
          AppStrings.tagline,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: 11.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Cuerpo de Inicio.
///
/// Las secciones sin datos se colapsan, de modo que una biblioteca recién
/// escaneada dejaba la pantalla practicamente vacía. Aquí se cuenta cuántas
/// quedan visibles y, si son muy pocas, se completa con material que existe
/// desde el primer escaneo y no necesita historial.
class _HomeBody extends ConsumerWidget {
  const _HomeBody({
    required this.sections,
    required this.songs,
    required this.buildSection,
  });

  final List<HomeSection> sections;
  final List<Song> songs;
  final Widget Function(HomeSection) buildSection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(libraryRepositoryProvider);
    final playCounts = ref.watch(playCountsProvider).valueOrNull ?? const {};
    final favorites = ref.watch(favoriteIdsProvider).valueOrNull ?? const {};

    // Una seccion se considera con contenido si su fuente tiene elementos.
    final populated = sections.where((section) {
      return switch (section) {
        HomeSection.continueListening => ref.watch(
          playbackProvider.select((state) => state.currentSong != null),
        ),
        HomeSection.favorites => favorites.isNotEmpty,
        HomeSection.recentlyPlayed => playCounts.isNotEmpty,
        HomeSection.recentAlbums => repository.recentAlbums().isNotEmpty,
        HomeSection.mostPlayed => playCounts.isNotEmpty,
        HomeSection.featuredPlaylists =>
          (ref.watch(playlistsProvider).valueOrNull ?? const []).isNotEmpty,
      };
    }).length;

    return ListView(
      padding: const EdgeInsets.only(bottom: Tokens.space6),
      children: [
        for (final section in sections) buildSection(section),

        // Relleno honesto: no inventa datos, muestra lo que ya hay.
        if (populated < _minimumSections) ...[
          _SongRow(
            title: AppStrings.recentlyAdded,
            route: '/collection/recently-added',
            songs: repository.recentlyAdded(limit: 12),
          ),
          _ArtistRow(artists: repository.artists()),
        ],
      ],
    );
  }

  /// Por debajo de esto la pantalla se ve rota, no minimalista.
  static const _minimumSections = 3;
}

/// Los artistas con más música en la biblioteca, cada uno con la portada de
/// uno de sus temas.
class _ArtistRow extends StatelessWidget {
  const _ArtistRow({required this.artists});

  final List<SongGroup> artists;

  @override
  Widget build(BuildContext context) {
    final featured =
        artists
            .where((artist) => artist.songs.first.hasIdentifiedArtist)
            .toList()
          ..sort((a, b) => b.songs.length.compareTo(a.songs.length));
    if (featured.isEmpty) return const SizedBox.shrink();
    final visible = featured.take(12).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: AppStrings.homeArtists),
        SizedBox(
          // El margen inferior deja sitio a la sombra de las tarjetas.
          height: _ArtistCard.height + Tokens.space2,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(
              Tokens.space4,
              0,
              Tokens.space4,
              Tokens.space2,
            ),
            itemCount: visible.length,
            separatorBuilder: (context, index) =>
                const SizedBox(width: Tokens.space3),
            itemBuilder: (context, index) =>
                _ArtistCard(artist: visible[index]),
          ),
        ),
      ],
    );
  }
}

/// Tarjeta vertical: la imagen ocupa todo y el nombre va encima, sobre un
/// oscurecido que lo mantiene legible con cualquier portada.
class _ArtistCard extends StatelessWidget {
  const _ArtistCard({required this.artist});

  final SongGroup artist;

  static const width = 144.0;
  static const height = 188.0;

  @override
  Widget build(BuildContext context) {
    final surface = ThemeScope.of(context).surface;
    final scheme = Theme.of(context).colorScheme;
    final shape = surface.shape(Tokens.radiusLarge);

    return SizedBox(
      width: width,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: shape,
          shadows: surface.shadows(scheme.primary, scheme.onSurface),
        ),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: ShapeDecoration(
            shape: surface.shape(
              Tokens.radiusLarge,
              side: surface.outline(scheme.primary, scheme.onSurface),
            ),
          ),
          child: ClipPath(
            clipper: ShapeBorderClipper(shape: shape),
            child: Stack(
              fit: StackFit.expand,
              children: [
                FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: CoverArt(
                    song: artist.coverSong,
                    size: height,
                    borderRadius: 0,
                    themedShape: false,
                    fallback: _ArtistMonogram(artist: artist),
                  ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xE6000000)],
                      stops: [0.42, 1],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(Tokens.space3),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        artist.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: Tokens.space1),
                      Text(
                        Formatters.trackCount(artist.songs.length),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => context.push('/artist/${artist.key}'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Imagen de un artista sin portada: su inicial sobre un color propio, estable
/// porque sale de su identificador.
class _ArtistMonogram extends StatelessWidget {
  const _ArtistMonogram({required this.artist});

  final SongGroup artist;

  @override
  Widget build(BuildContext context) {
    final hue = (artist.songs.first.artistId * 47 % 360).toDouble();
    final tone = AccentIdentity.fromCover(
      HSLColor.fromAHSL(1, hue, 0.6, 0.48).toColor(),
    );

    return DecoratedBox(
      decoration: BoxDecoration(gradient: tone.compactGradient),
      child: Align(
        alignment: const Alignment(0, -0.3),
        child: Text(
          artist.title.characters.first.toUpperCase(),
          style: const TextStyle(
            fontSize: 64,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// Secciones de Inicio, en el orden del requerimiento seccion 11.
enum HomeSection {
  continueListening('continue'),
  favorites('favorites'),
  recentlyPlayed('recentlyPlayed'),
  recentAlbums('recentAlbums'),
  mostPlayed('mostPlayed'),
  featuredPlaylists('featuredPlaylists');

  const HomeSection(this.key);

  final String key;

  String get label => switch (this) {
    HomeSection.continueListening => AppStrings.homeContinue,
    HomeSection.favorites => AppStrings.homeFavorites,
    HomeSection.recentlyPlayed => AppStrings.homeRecentlyPlayed,
    HomeSection.recentAlbums => AppStrings.homeRecentAlbums,
    HomeSection.mostPlayed => AppStrings.homeMostPlayed,
    HomeSection.featuredPlaylists => AppStrings.homeFeaturedPlaylists,
  };

  static HomeSection? fromKey(String key) {
    for (final value in values) {
      if (value.key == key) return value;
    }
    return null;
  }
}

/// Configuracion de las secciones de Inicio: las activas se pueden arrastrar
/// para cambiar su orden y las ocultas se reactivan con su interruptor.
///
/// Lee los ajustes en vivo: antes recibia una copia al abrirse y los
/// interruptores no reflejaban el cambio que acababan de guardar.
class _SectionSettingsSheet extends ConsumerWidget {
  const _SectionSettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = HomeScreen.sectionsOf(
      ref.watch(settingsProvider).valueOrNull,
    );
    final hidden = HomeSection.values
        .where((section) => !enabled.contains(section))
        .toList();
    final repository = ref.read(settingsRepositoryProvider);

    void save(List<HomeSection> sections) => repository.saveHomeSections(
      sections.map((section) => section.key).toList(),
    );

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Secciones de Inicio',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Mantén pulsado el asa y arrastra para cambiar el orden.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: enabled.length,
              onReorderItem: (oldIndex, newIndex) {
                final reordered = [...enabled];
                reordered.insert(newIndex, reordered.removeAt(oldIndex));
                save(reordered);
              },
              itemBuilder: (context, index) {
                final section = enabled[index];
                return SwitchListTile(
                  key: ValueKey(section.key),
                  secondary: ReorderableDragStartListener(
                    index: index,
                    child: const Icon(Icons.drag_handle_rounded),
                  ),
                  title: Text(section.label),
                  value: true,
                  onChanged: (_) =>
                      save(enabled.where((item) => item != section).toList()),
                );
              },
            ),
            if (hidden.isNotEmpty) ...[
              const Divider(),
              for (final section in hidden)
                SwitchListTile(
                  secondary: const SizedBox(width: 24),
                  title: Text(section.label),
                  value: false,
                  onChanged: (_) => save([...enabled, section]),
                ),
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ContinueCard extends ConsumerWidget {
  const _ContinueCard({required this.song});

  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPlaying = ref.watch(playbackProvider.select((s) => s.isPlaying));
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push('/player'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CoverArt(song: song, size: 74, borderRadius: 14),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.homeContinue,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        song.displayArtist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                IconButton.filled(
                  onPressed: ref
                      .read(playbackProvider.notifier)
                      .togglePlayPause,
                  icon: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SongRow extends ConsumerWidget {
  const _SongRow({
    required this.title,
    required this.route,
    required this.songs,
  });

  final String title;
  final String route;
  final List<Song> songs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (songs.isEmpty) return const SizedBox.shrink();

    final visible = songs.take(6).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: title,
          actionLabel: songs.length > visible.length ? 'Ver todo' : null,
          onAction: songs.length > visible.length
              ? () => context.push(route)
              : null,
        ),
        for (final song in visible)
          SongTile(
            song: song,
            dense: true,
            onTap: () => ref
                .read(playbackProvider.notifier)
                .playSong(song, within: songs),
            onMore: () =>
                showSongActions(context, song: song, contextSongs: songs),
          ),
      ],
    );
  }
}

class _AlbumRow extends StatelessWidget {
  const _AlbumRow({required this.title, required this.albums});

  final String title;
  final List<SongGroup> albums;

  @override
  Widget build(BuildContext context) {
    if (albums.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title),
        SizedBox(
          height: 196,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: albums.length,
            separatorBuilder: (context, index) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final album = albums[index];
              return SizedBox(
                width: 140,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => context.push('/album/${album.key}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GroupCover(song: album.coverSong, size: 140),
                      const SizedBox(height: 8),
                      Text(
                        album.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        album.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
