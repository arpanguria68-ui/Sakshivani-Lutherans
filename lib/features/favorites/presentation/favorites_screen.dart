import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/providers.dart';
import '../../../data/models/favorite_item.dart';
import '../../../shared/widgets/app_backdrop.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import '../../onboarding/presentation/widgets/awassi_sheep_mascot.dart';
import '../../share/presentation/verse_share_sheet.dart';

/// Dedicated Saved / Favorites archive for all favorited songs and verses.
class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  String _filter = 'all'; // 'all' | 'song' | 'verse'

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<FavoriteItem>> songFavs = ref.watch(favoriteItemsProvider('song'));
    final AsyncValue<List<FavoriteItem>> verseFavs = ref.watch(favoriteItemsProvider('verse'));
    final AppStrings s = ref.watch(appStringsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.favoritesTitle)),
      body: AppBackdrop(
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SegmentedButton<String>(
                  segments: <ButtonSegment<String>>[
                    ButtonSegment<String>(value: 'all', label: Text(s.filterAll)),
                    ButtonSegment<String>(value: 'song', label: Text(s.tabSongs)),
                    ButtonSegment<String>(value: 'verse', label: Text(s.isHi ? 'वचन' : 'Verses')),
                  ],
                  selected: <String>{_filter},
                  onSelectionChanged: (Set<String> v) => setState(() => _filter = v.first),
                ),
              ),
              Expanded(
                child: Builder(
                  builder: (BuildContext context) {
                    if (songFavs.isLoading || verseFavs.isLoading) {
                      return const SongListSkeleton(itemCount: 6);
                    }
                    final List<FavoriteItem> songs = songFavs.valueOrNull ?? const <FavoriteItem>[];
                    final List<FavoriteItem> verses = verseFavs.valueOrNull ?? const <FavoriteItem>[];
                    final List<FavoriteItem> items = switch (_filter) {
                      'song' => songs,
                      'verse' => verses,
                      _ => <FavoriteItem>[...verses, ...songs]
                        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
                    };

                    if (items.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const AwassiSheepMascot(
                                mood: SheepMood.sleep,
                                size: 152,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                s.noSavedYet,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                s.noSavedSub,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                onPressed: () => context.go('/tab/songs'),
                                icon: const Icon(Icons.music_note_rounded),
                                label: Text(s.isHi ? 'गीत देखें' : 'Browse songs'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
            key: const PageStorageKey<String>('favorites_list_scroll'),
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (BuildContext context, int i) {
                        final FavoriteItem item = items[i];
                        final bool isSong = item.itemType == 'song';
                        final String label = _displayLabel(item);
                        return GlassCard(
                          onTap: () => _openItem(context, item),
                          child: Row(
                            children: <Widget>[
                              Image.asset(
                                isSong
                                    ? 'assets/3d-icons/musical_note.webp'
                                    : 'assets/3d-icons/holy_bible.webp',
                                width: 32,
                                height: 32,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      label,
                                      style: Theme.of(context).textTheme.titleMedium,
                                    ),
                                    Text(
                                      isSong ? s.savedHymnLabel : s.savedVerseLabel,
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              if (!isSong)
                                IconButton(
                                  tooltip: s.shareAsImageTooltip,
                                  icon: const Icon(Icons.ios_share_outlined, size: 20),
                                  onPressed: () {
                                    final bgSettings = ref.read(verseBackgroundControllerProvider);
                                    showVerseShareSheet(
                                      context,
                                      quote: label,
                                      reference: 'Sakshi Vani',
                                      backgroundAsset: bgSettings.resolve(DateTime.now()),
                                    );
                                  },
                                ),
                              IconButton(
                                tooltip: s.removeFavoriteTooltip,
                                icon: Icon(
                                  Icons.favorite,
                                  color: Theme.of(context).colorScheme.primary,
                                  size: 20,
                                ),
                                onPressed: () async {
                                  HapticFeedback.lightImpact();
                                  await ref.read(favoritesRepositoryProvider).toggleFavorite(
                                        itemType: item.itemType,
                                        itemRef: item.itemRef,
                                      );
                                  ref.invalidate(favoriteItemsProvider(item.itemType));
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _displayLabel(FavoriteItem item) {
    if (item.itemType == 'song') {
      if (item.itemRef.contains(':')) {
        final List<String> parts = item.itemRef.split(':');
        final String book = parts.first == 'durang' ? 'Durang Puthi' : 'Sakshi Vani';
        return '$book #${parts.last}';
      }
      return 'Sakshi Vani #${item.itemRef}';
    }
    return item.itemRef;
  }

  void _openItem(BuildContext context, FavoriteItem item) {
    if (item.itemType == 'song') {
      if (item.itemRef.contains(':')) {
        final List<String> parts = item.itemRef.split(':');
        context.push('/song/${parts.first}/${parts.last}');
      } else {
        context.push('/song/sakshivani/${item.itemRef}');
      }
      return;
    }
    context.go('/tab/bible');
  }
}

final favoriteItemsProvider =
    FutureProvider.family<List<FavoriteItem>, String>((Ref ref, String itemType) async {
  return ref.read(favoritesRepositoryProvider).listFavoritesByType(itemType);
});
