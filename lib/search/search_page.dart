import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../library/favourites.dart';
import '../phone/phone_library.dart';
import '../phone/phone_pages.dart';
import '../places/place_index.dart';
import '../places/place_names.dart';
import '../ui/media_grid.dart';
import 'photo_search.dart';

/// Opens search (the magnifier in the Photos and Albums bars).
class SearchButton extends StatelessWidget {
  const SearchButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    key: const Key('openSearch'),
    tooltip: context.l10n.search,
    icon: const Icon(Icons.search),
    onPressed: () => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const SearchPage())),
  );
}

/// Search over the phone's photos: by date, album (folder), file name and
/// kind. Everything is worked out on the phone; nothing is sent anywhere.
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key, this.now});

  /// Today; tests set it.
  final DateTime? now;

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage>
    with PhoneSelection<SearchPage> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  DateTimeRange? _dates;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// A suggestion was tapped: it becomes the query.
  void _use(String term) {
    _text.value = TextEditingValue(
      text: term,
      selection: TextSelection.collapsed(offset: term.length),
    );
    _focus.unfocus();
  }

  Future<void> _pickDates(List<PhoneMedia> items) async {
    final now = widget.now ?? DateTime.now();
    var first = now;
    for (final m in items) {
      if (m.takenAt.isBefore(first)) first = m.takenAt;
    }
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(first.year, first.month, first.day),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: _dates,
    );
    if (picked != null && mounted) setState(() => _dates = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final media = ref.watch(phoneMediaProvider);
    final favourites = ref.watch(favouritesProvider);
    final library = ref.watch(phoneLibraryProvider);
    final items = media.value ?? const <PhoneMedia>[];
    final searching = _text.text.trim().isNotEmpty || _dates != null;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final places = ref.watch(placeSearchProvider);
    final results = searching
        ? PhotoSearch(
            favourites: favourites,
            now: widget.now,
            placeOf: (m) => places.places[m.id]?.search,
          ).run(items, _text.text, from: _dates?.start, to: _dates?.end)
        : const <PhoneMedia>[];
    return PopScope(
      canPop: selected.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) clearSelection();
      },
      child: Scaffold(
        appBar: selected.isNotEmpty
            ? selectionBar(context)
            : AppBar(
                titleSpacing: 0,
                title: TextField(
                  key: const Key('searchField'),
                  controller: _text,
                  focusNode: _focus,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: l.searchHint,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                  ),
                ),
                actions: [
                  if (_text.text.isNotEmpty)
                    IconButton(
                      key: const Key('searchClear'),
                      tooltip: l.searchClear,
                      icon: const Icon(Icons.close),
                      onPressed: _text.clear,
                    ),
                  IconButton(
                    key: const Key('searchDates'),
                    tooltip: l.searchDates,
                    icon: const Icon(Icons.date_range_outlined),
                    onPressed: () => _pickDates(items),
                  ),
                ],
              ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_dates != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 0),
                  child: InputChip(
                    key: const Key('searchDatesChip'),
                    avatar: const Icon(Icons.date_range_outlined, size: 18),
                    label: Text(
                      '${DateFormat.yMMMd(locale).format(_dates!.start)} – '
                      '${DateFormat.yMMMd(locale).format(_dates!.end)}',
                    ),
                    deleteIcon: const Icon(Icons.close, size: 18),
                    deleteButtonTooltipMessage: l.searchClear,
                    onDeleted: () => setState(() => _dates = null),
                  ),
                ),
              ),
            Expanded(
              child: switch (media) {
                AsyncData() when !searching => _Suggestions(
                  items: items,
                  hasFavourites: favourites.isNotEmpty,
                  places: places,
                  onPick: _use,
                ),
                AsyncData() when results.isEmpty => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(l.searchNothing, textAlign: TextAlign.center),
                  ),
                ),
                AsyncData() => MediaGrid<PhoneMedia>(
                  items: results,
                  keyOf: (m) => m.id,
                  dateOf: (m) => m.takenAt,
                  thumbnail: (m) => library.thumbnail(m),
                  isVideo: (m) => m.isVideo,
                  durationOf: (m) => m.duration,
                  isFavourite: (m) => favourites.contains(m.id),
                  selected: selected,
                  onSelect: toggle,
                  header: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      12,
                      16,
                      0,
                    ),
                    child: Text(
                      l.searchFound(results.length),
                      key: const Key('searchFound'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  onOpen: (sorted, i) =>
                      openPhoneViewer(context, ref, sorted, i),
                ),
                AsyncError() => Center(child: Text(l.photosCantLoad)),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Before anything is typed: what can be searched for, as chips made
/// from the photos themselves (their years and folders).
class _Suggestions extends StatelessWidget {
  const _Suggestions({
    required this.items,
    required this.hasFavourites,
    required this.places,
    required this.onPick,
  });

  final List<PhoneMedia> items;
  final bool hasFavourites;
  final PlaceSearchState places;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final hebrew = Localizations.localeOf(context).languageCode == 'he';
    final cities = PhotoSearch.top(
      items,
      (m) => places.places[m.id]?.cityLabel(hebrew: hebrew),
    );
    final years = PhotoSearch.years(items).take(12).toList();
    final folders = PhotoSearch.top(items, (m) => m.folder);
    final hasVideos = items.any((m) => m.isVideo);

    Widget section(String title, List<(String, String)> chips) => Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (label, term) in chips)
                ActionChip(
                  key: ValueKey('suggest_$term'),
                  label: Text(label),
                  onPressed: () => onPick(term),
                ),
            ],
          ),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
          child: Text(l.searchTips, style: theme.textTheme.bodyMedium),
        ),
        if (hasVideos || hasFavourites)
          section(l.searchKinds, [
            if (hasVideos) (l.searchVideos, l.searchVideosWord),
            if (hasFavourites) (l.favourites, l.searchFavouritesWord),
          ]),
        if (years.isNotEmpty)
          section(l.searchYears, [for (final y in years) ('$y', '$y')]),
        if (folders.isNotEmpty)
          section(l.albumsTab, [for (final f in folders) (f, f)]),
        if (cities.isNotEmpty)
          section(l.searchPlaces, [for (final c in cities) (c, c)]),
        if (places.enabled && places.reading)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.placesReading(places.read, places.total),
                  key: const Key('placesReading'),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: places.total == 0 ? null : places.read / places.total,
                ),
              ],
            ),
          ),
        if (places.enabled && !places.reading && cities.isEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
            child: Text(l.placesNone, style: theme.textTheme.bodySmall),
          ),
        if (!places.enabled) const PlaceSearchOffer(),
      ],
    );
  }
}

/// Offers search by place, which is off until the person turns it on:
/// it needs Android's access to the place inside photos.
class PlaceSearchOffer extends ConsumerWidget {
  const PlaceSearchOffer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Card(
      key: const Key('placeSearchOffer'),
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.place_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l.placeSearchTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l.placeSearchBody),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const Key('placeSearchOn'),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.maybeOf(context);
                  final refused = l.placeSearchRefused;
                  final on = await ref
                      .read(placeSearchProvider.notifier)
                      .enable();
                  if (!on) {
                    messenger?.showSnackBar(
                      SnackBar(
                        content: Text(refused),
                        duration: const Duration(seconds: 4),
                      ),
                    );
                  }
                },
                child: Text(l.placeSearchOn),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The place of a photo for the viewer's details, when it is known.
String? placeLabel(BuildContext context, Place? place) =>
    place?.label(hebrew: Localizations.localeOf(context).languageCode == 'he');
