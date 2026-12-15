import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../services/offline_service.dart';
import 'liquid_glass.dart';

class DynVinylMiniPlayer extends StatelessWidget {
  const DynVinylMiniPlayer({super.key, required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final service = OfflineService();

    return StreamBuilder<int?>(
      stream: service.player.currentIndexStream,
      builder: (context, indexSnapshot) {
        final song = service.currentSong;
        if (song == null) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
          child: LiquidGlass(
            radius: 25,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            child: Row(
              children: [
                GestureDetector(
                  onTap: onOpen,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: QueryArtworkWidget(
                      id: song.id,
                      type: ArtworkType.AUDIO,
                      artworkWidth: 46,
                      artworkHeight: 46,
                      artworkFit: BoxFit.cover,
                      nullArtworkWidget: _fallback(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: onOpen,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(song.artist ?? 'Unknown artist',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white60, fontSize: 12)),
                        const SizedBox(height: 5),
                        StreamBuilder<Duration>(
                          stream: service.player.positionStream,
                          builder: (context, snapshot) {
                            final duration = service.player.duration ?? Duration.zero;
                            final position = snapshot.data ?? Duration.zero;
                            final value = duration.inMilliseconds == 0
                                ? 0.0
                                : (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
                            return LinearProgressIndicator(
                              value: value,
                              minHeight: 2,
                              backgroundColor: Colors.white24,
                              valueColor: const AlwaysStoppedAnimation(Colors.white),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Previous',
                  onPressed: service.previous,
                  icon: const Icon(Icons.skip_previous_rounded),
                ),
                StreamBuilder<bool>(
                  stream: service.player.playingStream,
                  builder: (context, snapshot) => IconButton(
                    tooltip: snapshot.data == true ? 'Pause' : 'Play',
                    onPressed: service.togglePlay,
                    icon: Icon(snapshot.data == true
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded),
                  ),
                ),
                IconButton(
                  tooltip: 'Next',
                  onPressed: service.next,
                  icon: const Icon(Icons.skip_next_rounded),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _fallback() => Container(
        width: 46,
        height: 46,
        color: const Color(0xFF25252B),
        child: const Icon(Icons.album_rounded, color: Colors.white70),
      );
}
