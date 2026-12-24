import 'package:hive_flutter/hive_flutter.dart';
import 'package:kenoverse/functionality/playlist_model.dart';

class LocalStorageService {
  static const String playlistBoxName = 'playlists';
  static const String likedSongsBoxName = 'likedSongs';

  late Box<dynamic> playlistBox;
  late Box<List<String>> likedSongsBox;

  Future<void> init() async {
    await Hive.initFlutter();
    playlistBox = await Hive.openBox(playlistBoxName);
    likedSongsBox = await Hive.openBox(likedSongsBoxName);
  }

  // Playlist operations
  void savePlaylist(Playlist playlist) {
    playlistBox.put(playlist.id, playlist.toMap());
  }

  List<Playlist> getPlaylists() {
    return playlistBox.values.map((e) => Playlist(
      id: e['id'] ?? 'unknown',
      userId: e['userId'] ?? 'guest',
      name: e['name'] ?? 'Untitled',
      description: e['description'],
      songIds: List<String>.from(e['songIds'] ?? []),
      thumbnailUrl: e['thumbnailUrl'],
    )).toList();
  }

  // Liked songs operations
  void likeSong(String songId) {
    final liked = likedSongsBox.get('liked', defaultValue: <String>[]);
    if (!liked!.contains(songId)) {
      liked.add(songId);
      likedSongsBox.put('liked', liked);
    }
  }
}
