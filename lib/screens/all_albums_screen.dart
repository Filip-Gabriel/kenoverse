// Displays a complete grid of all available albums/songs in the library.
// Uses a responsive grid layout with a pinned search bar/header.
import 'package:flutter/material.dart';
import 'package:kenoverse/functionality/theme/theme_extensions.dart';
import 'package:kenoverse/functionality/lyrics.dart';
import 'package:provider/provider.dart';
import 'package:kenoverse/functionality/sync_service.dart';
import 'package:kenoverse/screens/lyric_screen.dart';

enum SortOption { date, alphabetical }

class AllAlbumsScreen extends StatefulWidget {
  const AllAlbumsScreen({super.key});

  @override
  State<AllAlbumsScreen> createState() => _AllAlbumsScreenState();
}

class _AllAlbumsScreenState extends State<AllAlbumsScreen> {
  SortOption _sortOption = SortOption.date;
  bool? _filterCollab; // null: all, true: collab, false: no collab
  DateTimeRange? _dateRange;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<List<Song>>(
          stream: context.read<SyncService>().getLocalSongsStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Center(
                child: Text(
                  'No albums found',
                  style: TextStyle(color: context.colorScheme.secondary),
                ),
              );
            }
            var songs = List<Song>.from(snapshot.data!);

            // Filtering
            if (_filterCollab != null) {
              songs = songs.where((song) {
                final isCollab = (song.vocals.length > 1 || song.featuredArtists.isNotEmpty);
                return isCollab == _filterCollab;
              }).toList();
            }
            
            if (_dateRange != null) {
              songs = songs.where((song) {
                final date = song.songReleaseDate;
                if (date == null) return false;
                return date.isAfter(_dateRange!.start.subtract(const Duration(days: 1))) &&
                    date.isBefore(_dateRange!.end.add(const Duration(days: 1)));
              }).toList();
            }

            // Sorting
            songs.sort((a, b) {
              if (_sortOption == SortOption.date) {
                final aDate = a.songReleaseDate ?? DateTime(0);
                final bDate = b.songReleaseDate ?? DateTime(0);
                return bDate.compareTo(aDate); // Newest first
              } else {
                return a.songTitle.toLowerCase().compareTo(b.songTitle.toLowerCase());
              }
            });

            return CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: 120.0,
                  floating: false,
                  pinned: true,
                  backgroundColor: context.colorScheme.surface,
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.filter_list),
                      onPressed: () => _showFilterModal(context),
                    ),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    title: Padding(
                      padding: const EdgeInsets.only(left: 32.0),
                      child: Text(
                        'All Albums',
                        style: context.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: context.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 200,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 20,
                      childAspectRatio: 0.8,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        return _buildGridAlbum(context, songs[index]);
                      },
                      childCount: songs.length,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _showFilterModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Sort & Filter', style: context.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Sort By', style: context.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  SegmentedButton<SortOption>(
                    segments: const [
                      ButtonSegment(value: SortOption.date, label: Text('Date'), icon: Icon(Icons.calendar_today)),
                      ButtonSegment(value: SortOption.alphabetical, label: Text('A-Z'), icon: Icon(Icons.sort_by_alpha)),
                    ],
                    selected: {_sortOption},
                    onSelectionChanged: (newSelection) {
                      setState(() => _sortOption = newSelection.first);
                      setModalState(() {});
                    },
                  ),
                  const SizedBox(height: 24),
                  Text('Filter Type', style: context.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilterChip(
                        label: const Text('All'),
                        selected: _filterCollab == null,
                        onSelected: (s) {
                          setState(() => _filterCollab = null);
                          setModalState(() {});
                        },
                      ),
                      FilterChip(
                        label: const Text('Collab'),
                        selected: _filterCollab == true,
                        onSelected: (s) {
                          setState(() => _filterCollab = true);
                          setModalState(() {});
                        },
                      ),
                      FilterChip(
                        label: const Text('Solo'),
                        selected: _filterCollab == false,
                        onSelected: (s) {
                          setState(() => _filterCollab = false);
                          setModalState(() {});
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text('Date Range', style: context.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now(),
                        initialDateRange: _dateRange,
                      );
                      if (picked != null) {
                        setState(() => _dateRange = picked);
                        setModalState(() {});
                      }
                    },
                    icon: const Icon(Icons.date_range),
                    label: Text(_dateRange == null
                        ? 'Select Range'
                        : '${_dateRange!.start.month}/${_dateRange!.start.day}/${_dateRange!.start.year} - ${_dateRange!.end.month}/${_dateRange!.end.day}/${_dateRange!.end.year}'),
                  ),
                  if (_dateRange != null)
                    TextButton(
                      onPressed: () {
                        setState(() => _dateRange = null);
                        setModalState(() {});
                      },
                      child: const Text('Clear Date Filter'),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildGridAlbum(BuildContext context, Song song) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => LyricScreen(song: song)),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.0,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: context.colorScheme.surfaceContainerHighest,
                borderRadius: context.radiusMD,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(color: context.colorScheme.outlineVariant.withValues(alpha: 0.5)),
              ),
              child: Hero(
                tag: 'song-art-${song.id}',
                child: (song.songThumbnailUrl != null && song.songThumbnailUrl!.isNotEmpty)
                    ? Image.network(
                        song.songThumbnailUrl!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                      )
                    : Image(
                        image: Song.defaultThumbnail.image,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                      ),
              ),
            ),
          ),
          context.gapSM,
          Padding(
            padding: const EdgeInsets.only(left: 4.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song.title(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  song.songAlbums.isNotEmpty ? song.songAlbums.first : 'Single',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: context.colorScheme.secondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
