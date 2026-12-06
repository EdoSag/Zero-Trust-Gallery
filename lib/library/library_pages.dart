import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../phone/phone_library.dart';
import '../phone/phone_pages.dart';
import '../ui/media_grid.dart';
import '../viewer/viewer_page.dart';
import 'favourites.dart';
import 'memories.dart';
import 'trash.dart';

void _snack(BuildContext context, String text) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 4)),
    );
}

/// Favourites and Trash, at the top of the Albums tab.
class LibraryShortcuts extends ConsumerWidget {
  const LibraryShortcuts({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final favourites = ref.watch(favouritesProvider).length;
    final trash = ref.watch(trashProvider).value?.length ?? 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Row(
        children: [
          Expanded(
            child: _Shortcut(
              key: const Key('openFavourites'),
              icon: Icons.favorite_outline,
              title: l.favourites,
              subtitle: l.itemCount(favourites),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const FavouritesPage()),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _Shortcut(
              key: const Key('openTrash'),
              icon: Icons.delete_outline,
              title: l.trash,
              subtitle: l.itemCount(trash),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const TrashPage()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The phone photos marked as favourites, by day.
class FavouritesPage extends ConsumerStatefulWidget {
  const FavouritesPage({super.key});

  @override
  ConsumerState<FavouritesPage> createState() => _FavouritesPageState();
}

class _FavouritesPageState extends ConsumerState<FavouritesPage>
    with PhoneSelection<FavouritesPage> {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final media = ref.watch(phoneMediaProvider);
    final favourites = ref.watch(favouritesProvider);
    final library = ref.watch(phoneLibraryProvider);
    return PopScope(
      canPop: selected.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) clearSelection();
      },
      child: Scaffold(
        appBar: selected.isNotEmpty
            ? selectionBar(context)
            : AppBar(title: Text(l.favourites)),
        body: switch (media) {
          AsyncData(:final value) => () {
            final items = [
              for (final m in value)
                if (favourites.contains(m.id)) m,
            ];
            if (items.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(l.noFavourites, textAlign: TextAlign.center),
                ),
              );
            }
            return MediaGrid<PhoneMedia>(
              items: items,
              keyOf: (m) => m.id,
              dateOf: (m) => m.takenAt,
              thumbnail: (m) => library.thumbnail(m),
              isVideo: (m) => m.isVideo,
              durationOf: (m) => m.duration,
              selected: selected,
              onSelect: toggle,
              onOpen: (sorted, i) => openPhoneViewer(context, ref, sorted, i),
            );
          }(),
          AsyncError() => Center(child: Text(l.photosCantLoad)),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

/// "On this day" above the Photos tab's first day: one tile per earlier
/// year that has photos from today's date. Shows nothing on a day
/// without any.
class MemoriesStrip extends ConsumerWidget {
  const MemoriesStrip({super.key, required this.items, this.now});

  final List<PhoneMedia> items;

  /// Today; tests set it.
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final library = ref.watch(phoneLibraryProvider);
    final years = memoriesByYearsAgo(items, now ?? DateTime.now());
    if (years.isEmpty) return const SizedBox.shrink();
    final all = [for (final y in years.values) ...y];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 8),
          child: Text(l.onThisDay, style: theme.textTheme.titleSmall),
        ),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: years.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final ago = years.keys.elementAt(i);
              final cover = years[ago]!.first;
              return InkWell(
                key: ValueKey('memory_$ago'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MemoriesPage(items: all),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 132,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image(
                          image: library.thumbnail(cover, size: 384),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => ColoredBox(
                            color: theme.colorScheme.surfaceContainerHighest,
                          ),
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.center,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Colors.black54],
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          start: 8,
                          end: 8,
                          bottom: 8,
                          child: Text(
                            l.yearsAgo(ago),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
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

/// The photos of "On this day", by the day they were taken.
class MemoriesPage extends ConsumerStatefulWidget {
  const MemoriesPage({super.key, required this.items});

  final List<PhoneMedia> items;

  @override
  ConsumerState<MemoriesPage> createState() => _MemoriesPageState();
}

class _MemoriesPageState extends ConsumerState<MemoriesPage>
    with PhoneSelection<MemoriesPage> {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final library = ref.watch(phoneLibraryProvider);
    final favourites = ref.watch(favouritesProvider);
    // What was deleted meanwhile is gone from here too.
    final onPhone = ref.watch(phoneMediaProvider).value;
    final live = onPhone == null ? null : {for (final m in onPhone) m.id};
    final items = [
      for (final m in widget.items)
        if (live == null || live.contains(m.id)) m,
    ];
    return PopScope(
      canPop: selected.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) clearSelection();
      },
      child: Scaffold(
        appBar: selected.isNotEmpty
            ? selectionBar(context)
            : AppBar(title: Text(l.onThisDay)),
        body: MediaGrid<PhoneMedia>(
          items: items,
          keyOf: (m) => m.id,
          dateOf: (m) => m.takenAt,
          thumbnail: (m) => library.thumbnail(m),
          isVideo: (m) => m.isVideo,
          durationOf: (m) => m.duration,
          isFavourite: (m) => favourites.contains(m.id),
          selected: selected,
          onSelect: toggle,
          onOpen: (sorted, i) => openPhoneViewer(context, ref, sorted, i),
        ),
      ),
    );
  }
}

/// The trash: what was deleted in the last 30 days. Put things back on
/// the phone, or delete them for good.
class TrashPage extends ConsumerStatefulWidget {
  const TrashPage({super.key});

  @override
  ConsumerState<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends ConsumerState<TrashPage> {
  final Set<String> _selected = {};
  bool _busy = false;

  void _toggle(TrashedItem i) => setState(() {
    if (!_selected.remove(i.id)) _selected.add(i.id);
  });

  Future<bool> _confirm({
    required String title,
    required String body,
    required String action,
  }) async {
    final l = context.l10n;
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(title),
            content: Text(body),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l.cancel),
              ),
              TextButton(
                key: const Key('confirmDeleteForever'),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _restore(List<TrashedItem> items) async {
    final l = context.l10n;
    setState(() => _busy = true);
    final failed = await ref.read(trashProvider.notifier).restore(items);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _selected.clear();
    });
    _snack(context, failed == 0 ? l.restored : l.restoreFailed(failed));
  }

  Future<void> _deleteForever(List<TrashedItem> items) async {
    final l = context.l10n;
    final yes = await _confirm(
      title: l.deleteForeverTitle,
      body: l.deleteForeverBody(items.length),
      action: l.deleteForever,
    );
    if (!yes || !mounted) return;
    await ref.read(trashProvider.notifier).deleteForever(items);
    if (mounted) setState(_selected.clear);
  }

  Future<void> _empty() async {
    final l = context.l10n;
    final yes = await _confirm(
      title: l.emptyTrash,
      body: l.emptyTrashBody,
      action: l.emptyTrash,
    );
    if (!yes || !mounted) return;
    await ref.read(trashProvider.notifier).empty();
    if (mounted) setState(_selected.clear);
  }

  Future<void> _open(List<TrashedItem> items, int index) async {
    final l = context.l10n;
    final store = await ref.read(trashProvider.notifier).store();
    if (!mounted) return;
    final byId = {for (final i in items) i.id: i};
    final now = ref.read(trashClockProvider)();
    await Navigator.of(context).push(
      ViewerPage.route(
        initialIndex: index,
        entries: [
          for (final i in items)
            ViewerEntry(
              key: i.id,
              isVideo: i.isVideo,
              takenAt: i.takenAt,
              image: i.isVideo
                  ? FileImage(store.thumbOf(i))
                  : FileImage(store.fileOf(i)),
              videoFile: i.isVideo ? () async => store.fileOf(i) : null,
              details: [
                (l.detailName, i.name),
                if (i.width > 0 && i.height > 0)
                  (l.detailSize, '${i.width} × ${i.height}'),
                if (i.isVideo && i.duration > Duration.zero)
                  (l.detailLength, formatDuration(i.duration)),
                (l.detailWhere, l.inTrash),
                (l.inTrash, l.daysLeft(i.daysLeft(now))),
              ],
            ),
        ],
        actions: [
          ViewerAction(
            key: const Key('viewerRestore'),
            icon: Icons.restore_from_trash_outlined,
            label: l.restore,
            run: (context, e) async {
              final failed = await ref.read(trashProvider.notifier).restore([
                byId[e.key]!,
              ]);
              if (context.mounted) {
                _snack(
                  context,
                  failed == 0 ? l.restored : l.restoreFailed(failed),
                );
              }
              return failed == 0;
            },
          ),
          ViewerAction(
            key: const Key('viewerDeleteForever'),
            icon: Icons.delete_forever_outlined,
            label: l.deleteForever,
            run: (context, e) async {
              final yes = await _confirm(
                title: l.deleteForeverTitle,
                body: l.deleteForeverBody(1),
                action: l.deleteForever,
              );
              if (!yes) return false;
              await ref.read(trashProvider.notifier).deleteForever([
                byId[e.key]!,
              ]);
              return true;
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final trash = ref.watch(trashProvider);
    final items = trash.value ?? const <TrashedItem>[];
    final picked = [
      for (final i in items)
        if (_selected.contains(i.id)) i,
    ];
    final selecting = picked.isNotEmpty;
    return PopScope(
      canPop: !selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(_selected.clear);
      },
      child: Scaffold(
        appBar: selecting
            ? AppBar(
                leading: IconButton(
                  tooltip: l.cancel,
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(_selected.clear),
                ),
                title: Text(l.selectedCount(picked.length)),
                actions: [
                  IconButton(
                    key: const Key('trashRestore'),
                    tooltip: l.restore,
                    icon: const Icon(Icons.restore_from_trash_outlined),
                    onPressed: _busy ? null : () => _restore(picked),
                  ),
                  IconButton(
                    key: const Key('trashDeleteForever'),
                    tooltip: l.deleteForever,
                    icon: const Icon(Icons.delete_forever_outlined),
                    onPressed: _busy ? null : () => _deleteForever(picked),
                  ),
                ],
              )
            : AppBar(
                title: Text(l.trash),
                actions: [
                  if (items.isNotEmpty)
                    TextButton(
                      key: const Key('emptyTrash'),
                      onPressed: _empty,
                      child: Text(l.emptyTrash),
                    ),
                ],
              ),
        body: switch (trash) {
          AsyncData() when items.isEmpty => Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.delete_outline,
                    size: 56,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 12),
                  Text(l.trashEmpty, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(l.trashInfo, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
          AsyncData() => CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Text(
                    '${l.trashInfo} '
                    '${l.megabytes(_megabytes(items))}',
                    key: const Key('trashInfo'),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
              SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 130,
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 2,
                ),
                delegate: SliverChildBuilderDelegate(
                  childCount: items.length,
                  (context, i) => _TrashTile(
                    key: ValueKey('trash_${items[i].id}'),
                    item: items[i],
                    selecting: selecting,
                    selected: _selected.contains(items[i].id),
                    onTap: selecting
                        ? () => _toggle(items[i])
                        : () => _open(items, i),
                    onLongPress: () => _toggle(items[i]),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          ),
          AsyncError() => Center(child: Text(l.photosCantLoad)),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

/// The room the trash takes, in MB with one decimal.
String _megabytes(List<TrashedItem> items) {
  final bytes = items.fold<int>(0, (sum, i) => sum + i.size);
  return (bytes / (1024 * 1024)).toStringAsFixed(1);
}

class _TrashTile extends ConsumerWidget {
  const _TrashTile({
    super.key,
    required this.item,
    required this.selecting,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final TrashedItem item;
  final bool selecting;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final dir = ref.watch(_trashStoreProvider).value;
    final now = ref.watch(trashClockProvider)();
    final File? thumb = dir?.thumbOf(item);
    return Semantics(
      button: true,
      selected: selected,
      label: item.isVideo ? l.video : l.photo,
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedPadding(
              duration: const Duration(milliseconds: 120),
              padding: EdgeInsets.all(selected ? 10 : 0),
              child: thumb == null
                  ? ColoredBox(color: scheme.surfaceContainerHighest)
                  : Image(
                      image: ResizeImage(FileImage(thumb), width: 384),
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) => ColoredBox(
                        color: scheme.surfaceContainerHighest,
                        child: Icon(
                          item.isVideo
                              ? Icons.videocam_outlined
                              : Icons.image_outlined,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
            ),
            PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 0,
              child: ColoredBox(
                color: Colors.black54,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(
                    l.daysLeft(item.daysLeft(now)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ),
            ),
            if (item.isVideo)
              const PositionedDirectional(
                top: 4,
                end: 4,
                child: Icon(
                  Icons.play_circle_outline,
                  color: Colors.white,
                  size: 18,
                  shadows: [Shadow(blurRadius: 4)],
                ),
              ),
            if (selecting)
              PositionedDirectional(
                top: 4,
                start: 4,
                child: Icon(
                  selected ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: selected ? scheme.primary : Colors.white,
                  shadows: const [Shadow(blurRadius: 4)],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The trash's files, once the trash is read.
final _trashStoreProvider = FutureProvider<TrashStore>((ref) async {
  // Read again when the trash changes hands (a test's new folder).
  ref.watch(trashDirProvider);
  return ref.watch(trashProvider.notifier).store();
});
