import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_application_4_player/core/app_state.dart';
import 'package:flutter_application_4_player/data/database.dart';
import 'package:flutter_application_4_player/features/player/player.dart';
import 'package:flutter_application_4_player/features/playlists/add_song_dialog.dart';
import 'package:flutter_application_4_player/features/songs/delete_song.dart';
import 'package:flutter_application_4_player/widgets/song_cover.dart';
import 'package:flutter_application_4_player/widgets/swipe_song_tile.dart';

class PlaylistDetailScreen extends StatefulWidget {
  final int? playlistId;
  final String title;

  const PlaylistDetailScreen({
    super.key,
    required this.playlistId,
    required this.title,
  });

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  List<SongView> _songs = [];
  StreamSubscription<List<SongView>>? _subscription;

  bool get _reorderable => widget.playlistId != null;

  @override
  void initState() {
    super.initState();
    _listenToSongs();
  }

  @override
  void didUpdateWidget(covariant PlaylistDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playlistId != widget.playlistId) {
      _subscription?.cancel();
      _songs = [];
      _listenToSongs();
    }
  }

  void _listenToSongs() {
    final stream = widget.playlistId == null
        ? db.watchAllSongs()
        : db.watchPlaylistSongs(widget.playlistId!);
    _subscription = stream.listen((songs) {
      if (mounted) setState(() => _songs = songs);
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _reorder(int oldIndex, int newIndex) async {
    if (oldIndex == newIndex) return;

    setState(() {
      final song = _songs.removeAt(oldIndex);
      _songs.insert(newIndex, song);
    });
    await db.reorderPlaylist(
      widget.playlistId!,
      _songs.map((song) => song.id).toList(),
    );
  }

  Future<void> _play(int start) async {
    await PlayerController.instance.playQueue(_songs, start);
    currentTab.value = kPlayerTab;
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _playShuffled() async {
    await PlayerController.instance.playShuffled(_songs);
    currentTab.value = kPlayerTab;
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _addSongs() {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        final added = <int>{};
        return StatefulBuilder(
          builder: (context, setSheetState) => StreamBuilder<List<SongView>>(
            stream: db.watchAllSongs(),
            builder: (_, snap) {
              final inPlaylist = {..._songs.map((song) => song.id), ...added};
              final available = (snap.data ?? [])
                  .where((song) => !inPlaylist.contains(song.id))
                  .toList();
              return ListView(
                children: [
                  const ListTile(title: Text('Добавить в плейлист')),
                  ListTile(
                    leading: const Icon(Icons.library_add),
                    title: const Text('Импортировать новую песню'),
                    onTap: () => showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) =>
                          AddSongDialog(playlistId: widget.playlistId),
                    ),
                  ),
                  if (available.isEmpty)
                    const ListTile(title: Text('Все песни уже добавлены')),
                  for (final song in available)
                    ListTile(
                      leading: SongCover(path: song.coverPath),
                      title: Text(song.songName),
                      subtitle: Text(song.authorName),
                      trailing: const Icon(Icons.add),
                      onTap: () async {
                        final wasAdded = await db.addSongToPlaylist(
                          widget.playlistId!,
                          song.id,
                        );
                        if (!sheetContext.mounted) return;
                        setSheetState(() => added.add(song.id));
                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                          SnackBar(
                            content: Text(
                              wasAdded
                                  ? '«${song.songName}» добавлена'
                                  : '«${song.songName}» уже в плейлисте',
                            ),
                          ),
                        );
                      },
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _songTile(int index) {
    final song = _songs[index];
    return SwipeSongTile(
      key: ValueKey(song.id),
      song: song,
      currentPlaylistId: widget.playlistId,
      onTap: () => _play(index),
      onLongPress: () => confirmDeleteSong(context, song),
      trailing: _reorderable
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  tooltip: 'Убрать из плейлиста',
                  onPressed: () =>
                      db.removeSongFromPlaylist(widget.playlistId!, song.id),
                ),
                ReorderableDragStartListener(
                  index: index,
                  child: const Icon(Icons.drag_handle),
                ),
              ],
            )
          : IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Удалить песню',
              onPressed: () => confirmDeleteSong(context, song),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (_reorderable)
            IconButton(
              tooltip: 'Добавить песни',
              icon: const Icon(Icons.playlist_add),
              onPressed: _addSongs,
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _songs.isEmpty ? null : () => _play(0),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Воспроизвести'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _songs.isEmpty ? null : _playShuffled,
                    icon: const Icon(Icons.shuffle),
                    label: const Text('Перемешать'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _songs.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('В плейлисте пока нет песен'),
                        if (_reorderable)
                          TextButton(
                            onPressed: _addSongs,
                            child: const Text('Добавить'),
                          ),
                      ],
                    ),
                  )
                : _reorderable
                ? ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    itemCount: _songs.length,
                    onReorderItem: _reorder,
                    itemBuilder: (_, index) => _songTile(index),
                  )
                : ListView.builder(
                    itemCount: _songs.length,
                    itemBuilder: (_, index) => _songTile(index),
                  ),
          ),
        ],
      ),
      floatingActionButton: _reorderable
          ? FloatingActionButton(
              tooltip: 'Добавить песню из библиотеки',
              onPressed: _addSongs,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
