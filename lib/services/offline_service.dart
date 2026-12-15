import 'package:audio_service/audio_service.dart' show MediaItem;
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';

class OfflineService {
  OfflineService._();
  static final OfflineService instance = OfflineService._();
  factory OfflineService() => instance;

  final AudioPlayer player = AudioPlayer();
  final OnAudioQuery query = OnAudioQuery();

  List<SongModel> songs = <SongModel>[];
  SongModel? get currentSong {
    final index = player.currentIndex;
    if (index == null || index < 0 || index >= songs.length) return null;
    return songs[index];
  }

  Future<bool> requestPermission() async {
    return query.permissionsRequest();
  }

  Future<List<SongModel>> scanDevice() async {
    final allowed = await requestPermission();
    if (!allowed) return <SongModel>[];

    final result = await query.querySongs(
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
    );

    songs = result.where((song) => song.uri != null && song.uri!.isNotEmpty).toList();
    return songs;
  }

  Future<void> playSong(SongModel song, {List<SongModel>? queue}) async {
    final selectedQueue = queue ?? songs;
    if (selectedQueue.isEmpty) return;

    songs = List<SongModel>.from(selectedQueue);
    final selectedIndex = songs.indexWhere((item) => item.id == song.id);
    if (selectedIndex < 0) return;

    final sources = songs.map((item) {
      final uri = item.uri;
      if (uri == null || uri.isEmpty) {
        throw StateError('Missing audio URI for ${item.title}');
      }
      return AudioSource.uri(
        Uri.parse(uri),
        tag: MediaItem(
          id: uri,
          title: item.title,
          artist: item.artist?.trim().isNotEmpty == true ? item.artist! : 'Unknown artist',
          album: item.album?.trim().isNotEmpty == true ? item.album! : 'DYN Vinyl',
        ),
      );
    }).toList();

    await player.setAudioSource(
      ConcatenatingAudioSource(children: sources),
      initialIndex: selectedIndex,
    );
    await player.play();
  }

  Future<void> togglePlay() async {
    if (player.playing) {
      await player.pause();
    } else if (player.audioSource != null) {
      await player.play();
    }
  }

  Future<void> next() async {
    if (player.hasNext) await player.seekToNext();
  }

  Future<void> previous() async {
    if (player.hasPrevious) {
      await player.seekToPrevious();
    } else {
      await player.seek(Duration.zero);
    }
  }

  Future<void> seek(Duration position) => player.seek(position);

  Future<void> dispose() => player.dispose();
}
