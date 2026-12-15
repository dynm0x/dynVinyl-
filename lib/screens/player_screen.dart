
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../services/offline_service.dart';
import '../widgets/liquid_glass.dart';

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});

  String _time(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString();
    final seconds =
        duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final service = OfflineService();

    return Scaffold(
      body: StreamBuilder<int?>(
        stream: service.player.currentIndexStream,
        builder: (context, snapshot) {
          final song = service.currentSong;

          if (song == null) {
            return SafeArea(
              child: Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Back'),
                ),
              ),
            );
          }

          return Stack(
            fit: StackFit.expand,
            children: [
              Container(color: const Color(0xFF11131A)),
              Positioned.fill(
                child: QueryArtworkWidget(
                  id: song.id,
                  type: ArtworkType.AUDIO,
                  artworkFit: BoxFit.cover,
                  artworkQuality: FilterQuality.high,
                  nullArtworkWidget:
                      const ColoredBox(color: Color(0xFF11131A)),
                ),
              ),
              Positioned.fill(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 55, sigmaY: 55),
                  child: Container(
                    color: Colors.black.withOpacity(0.60),
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 32,
                            ),
                          ),
                          const Spacer(),
                          const Text(
                            'NOW PLAYING',
                            style: TextStyle(
                              letterSpacing: 2,
                              fontSize: 11,
                              color: Colors.white70,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () {},
                            icon: const Icon(Icons.more_horiz),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(26),
                          child: QueryArtworkWidget(
                            id: song.id,
                            type: ArtworkType.AUDIO,
                            artworkFit: BoxFit.cover,
                            nullArtworkWidget: Container(
                              color: const Color(0xFF24242A),
                              child: const Icon(
                                Icons.album_rounded,
                                size: 120,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: LiquidGlass(
                        radius: 24,
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    song.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    song.artist ?? 'Unknown artist',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.favorite_border_rounded),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: StreamBuilder<Duration>(
                        stream: service.player.positionStream,
                        builder: (context, positionSnapshot) {
                          final position =
                              positionSnapshot.data ?? Duration.zero;
                          final duration =
                              service.player.duration ?? Duration.zero;

                          // FIX: Convert clamp results to double.
                          final double max = duration.inMilliseconds
                              .toDouble()
                              .clamp(1.0, double.infinity)
                              .toDouble();

                          final double value = position.inMilliseconds
                              .toDouble()
                              .clamp(0.0, max)
                              .toDouble();

                          final remaining = duration - position;

                          return Column(
                            children: [
                              Slider(
                                value: value,
                                max: max,
                                onChanged: (v) {
                                  service.seek(
                                    Duration(milliseconds: v.round()),
                                  );
                                },
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _time(position),
                                    style: const TextStyle(
                                      color: Colors.white70,
                                    ),
                                  ),
                                  Text(
                                    '-${_time(remaining.isNegative ? Duration.zero : remaining)}',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 34),
                      child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            iconSize: 34,
                            onPressed: service.previous,
                            icon: const Icon(
                              Icons.skip_previous_rounded,
                            ),
                          ),
                          StreamBuilder<bool>(
                            stream: service.player.playingStream,
                            builder: (context, playingSnapshot) {
                              return GestureDetector(
                                onTap: service.togglePlay,
                                child: Container(
                                  width: 76,
                                  height: 76,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    playingSnapshot.data == true
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: Colors.black,
                                    size: 42,
                                  ),
                                ),
                              );
                            },
                          ),
                          IconButton(
                            iconSize: 34,
                            onPressed: service.next,
                            icon: const Icon(
                              Icons.skip_next_rounded,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
