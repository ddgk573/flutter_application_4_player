import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_4_player/core/app_state.dart';
import 'package:flutter_application_4_player/data/database.dart';

class PlayerController extends ChangeNotifier {
  PlayerController._() {
    _player.onPlayerComplete.listen((_) => next());
    _player.onPlayerStateChanged.listen((s) {
      isPlaying = s == PlayerState.playing;
      notifyListeners();
    });
    _player.onPositionChanged.listen((p) => position.value = p);
    _player.onDurationChanged.listen((d) => duration.value = d);
  }
  static final PlayerController instance = PlayerController._();

  final AudioPlayer _player = AudioPlayer();
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> duration = ValueNotifier(Duration.zero);
  List<SongView> queue = [];
  int index = -1;
  bool isPlaying = false;

  SongView? get current =>
      (index >= 0 && index < queue.length) ? queue[index] : null;

  Future<void> playQueue(List<SongView> songs, int start) async {
    queue = List.of(songs);
    await _playAt(start);
  }

  Future<void> playShuffled(List<SongView> songs) async {
    if (songs.isEmpty) return;
    final shuffled = List.of(songs)..shuffle();
    await playQueue(shuffled, 0);
  }

  void moveInQueue(int oldIndex, int newIndex) {
    if (oldIndex == newIndex) return;

    final item = queue.removeAt(oldIndex);
    queue.insert(newIndex, item);

    if (index == oldIndex) {
      index = newIndex;
    } else if (oldIndex < index && newIndex >= index) {
      index--;
    } else if (oldIndex > index && newIndex <= index) {
      index++;
    }

    notifyListeners();
  }

  void shuffleQueue() {
    if (queue.length < 2) return;
    final playing = current;
    final remaining = List.of(queue);
    if (playing != null) remaining.removeAt(index);
    remaining.shuffle();
    queue = [?playing, ...remaining];
    index = playing == null ? -1 : 0;
    notifyListeners();
  }

  Future<void> onSongDeleted(int songId) async {
    final songIndex = queue.indexWhere((song) => song.id == songId);
    if (songIndex == -1) return;

    final wasCurrent = songIndex == index;
    queue = List.of(queue)..removeAt(songIndex);

    if (wasCurrent) {
      await _player.stop();
      if (queue.isEmpty) {
        index = -1;
        isPlaying = false;
        notifyListeners();
      } else {
        await _playAt(songIndex < queue.length ? songIndex : 0);
      }
    } else {
      if (songIndex < index) index--;
      notifyListeners();
    }
  }

  Future<void> seek(Duration to) => _player.seek(to);
  Future<void> pause() => _player.pause();
  Future<void> resume() => _player.resume();
  Future<Duration?> getCurrentPosition() => _player.getCurrentPosition();

  Future<void> _playAt(int i) async {
    if (i < 0 || i >= queue.length) return;

    index = i;
    position.value = Duration.zero;
    duration.value = Duration.zero;
    isPlaying = false;

    notifyListeners();
    final song = queue[i];
    final path = queue[i].audioPath;
    try {
      await _player.stop();
    } on Object catch (e) {
      _showPlaybackError('Не удалось остановить предыдущее воспроизведение', e);
      return;
    }
    if (path == null) {
      _showPlaybackError('У выбранной песни отсутствует аудиофайл');
      return;
    }
    try {
      if (!await File(path).exists()) {
        _showPlaybackError('Аудиофайл не найден. Проверьте путь к файлу.');
        return;
      }
      await _player.play(DeviceFileSource(path));
    } on Object catch (e) {
      _showPlaybackError('Не удалось воспроизвести песню', e);
      return;
    }

    try {
      await db.incrementListens(song.id);
    } on Object catch (e) {
      _showPlaybackError('Не удалось обновить число прослушиваний', e);
    }
  }

  void _showPlaybackError(String message, [Object? error]) {
    if (error != null) debugPrint('$message: $error');
    scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(message)),
    );
    notifyListeners();
  }

  Future<void> toggle() async {
    if (current == null) {
      final all = await db.watchAllSongs().first;
      if (all.isNotEmpty) await playQueue(all, 0);
    } else if (isPlaying) {
      await _player.pause();
    } else {
      await _player.resume();
    }
  }

  Future<void> next() async {
    if (queue.isEmpty) return;
    await _playAt(index + 1 < queue.length ? index + 1 : 0);
  }

  Future<void> prev() async {
    if (queue.isEmpty) return;
    await _playAt(index - 1 >= 0 ? index - 1 : queue.length - 1);
  }
}
