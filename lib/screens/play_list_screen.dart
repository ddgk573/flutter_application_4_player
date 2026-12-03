import 'dart:async';

import 'package:drift/drift.dart' show QueryRow;
import 'package:flutter/material.dart';
import 'package:flutter_application_4_player/core/app_state.dart';
import 'package:flutter_application_4_player/data/database.dart';
import 'package:flutter_application_4_player/features/playlists/add_song_dialog.dart';
import 'package:flutter_application_4_player/features/playlists/playlist_detail_screen.dart';

typedef _PlaylistItem = ({int id, String name, int count});

class PlayListScreen extends StatefulWidget {
  const PlayListScreen({super.key});

  @override
  State<PlayListScreen> createState() => _PlayListScreenState();
}

class _PlayListScreenState extends State<PlayListScreen> {
  List<_PlaylistItem> _items = [];
  StreamSubscription<List<QueryRow>>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = db.watchPlaylists().listen((rows) {
      if (!mounted) return;
      setState(() {
        _items = [
          for (final row in rows)
            (
              id: row.read<int>('id'),
              name: row.read<String>('name'),
              count: row.read<int>('songs_count'),
            ),
        ];
      });
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _open(BuildContext context, int? id, String title) {
    if (id != null) setLastPlaylist(id);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlaylistDetailScreen(playlistId: id, title: title),
      ),
    );
  }

  Future<void> _createPlaylist(BuildContext context) async {
    final controller = TextEditingController();
    try {
      final name = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Новый плейлист'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Название'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('Создать'),
            ),
          ],
        ),
      );
      if (name != null && name.isNotEmpty) await db.createPlaylist(name);
    } finally {
      controller.dispose();
    }
  }

  Future<void> _confirmDelete(BuildContext context, int id, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Удалить «$name»?'),
        content: const Text('Песни останутся в приложении.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (ok == true) await db.deletePlaylist(id);
  }

  Future<void> _reorder(int oldIndex, int newIndex) async {
    if (oldIndex == newIndex) return;

    setState(() {
      final item = _items.removeAt(oldIndex);
      _items.insert(newIndex, item);
    });
    await db.reorderPlaylists([for (final item in _items) item.id]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.library_music),
            title: const Text('Все песни'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, null, 'Все песни'),
          ),
          ListTile(
            leading: const Icon(Icons.playlist_add),
            title: const Text('Новый плейлист'),
            onTap: () => _createPlaylist(context),
          ),
          const Divider(height: 1),
          Expanded(
            child: ReorderableListView.builder(
              buildDefaultDragHandles: false,
              itemCount: _items.length,
              onReorderItem: _reorder,
              itemBuilder: (_, index) {
                final playlist = _items[index];
                return ListTile(
                  key: ValueKey(playlist.id),
                  leading: const Icon(Icons.queue_music),
                  title: Text(playlist.name),
                  subtitle: Text('Песен: ${playlist.count}'),
                  trailing: ReorderableDragStartListener(
                    index: index,
                    child: const Icon(Icons.drag_handle),
                  ),
                  onTap: () => _open(context, playlist.id, playlist.name),
                  onLongPress: () =>
                      _confirmDelete(context, playlist.id, playlist.name),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Добавить песню',
        onPressed: () => showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const AddSongDialog(),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}
