import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_application_4_player/data/database.dart';
import 'package:flutter_application_4_player/features/player/player.dart';

Future<void> confirmDeleteSong(BuildContext context, SongView song) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('Удалить «${song.songName}»?'),
      content: const Text(
        'Песня будет удалена из приложения и из всех плейлистов, '
        'а её копия — с устройства. Отменить это нельзя.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Удалить'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;

  await PlayerController.instance.onSongDeleted(song.id);
  final files = await db.deleteSong(song.id);

  if (files != null) {
    for (final path in [files.audio, files.cover]) {
      if (path == null) continue;
      try {
        final file = File(path);
        if (await file.exists()) await file.delete();
      } catch (error) {
        debugPrint('Не удалось удалить файл $path: $error');
      }
    }
  }

  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('«${song.songName}» удалена')));
  }
}
