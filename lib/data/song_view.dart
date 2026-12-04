import 'package:drift/drift.dart' show QueryRow;

class SongView {
  final int id;
  final String songName;
  final String authorName;
  final String? audioPath;
  final String? coverPath;

  SongView({
    required this.id,
    required this.songName,
    required this.authorName,
    this.audioPath,
    this.coverPath,
  });

  factory SongView.fromRow(QueryRow r) => SongView(
    id: r.read<int>('id'),
    songName: r.read<String>('song_name'),
    authorName: r.read<String>('author_name'),
    audioPath: r.read<String?>('audio_path'),
    coverPath: r.read<String?>('cover_path'),
  );
}
