import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../services/offline_service.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/mini_player.dart';
import 'player_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final OfflineService service = OfflineService();
  int tab = 0;
  bool scanning = false;
  String? message;
  List<SongModel> songs = [];

  @override
  void initState() {
    super.initState();
    _scan();
  }

  Future<void> _scan() async {
    setState(() {
      scanning = true;
      message = null;
    });
    try {
      final result = await service.scanDevice();
      if (!mounted) return;
      setState(() {
        songs = result;
        message = result.isEmpty ? 'No local music found or permission not granted.' : null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => message = 'Could not scan music: $error');
    } finally {
      if (mounted) setState(() => scanning = false);
    }
  }

  Future<void> _play(SongModel song) async {
    try {
      await service.playSong(song, queue: songs);
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const PlayerScreen()),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to play this file: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Home', 'Library', 'Search'];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
              child: Row(
                children: [
                  const Icon(Icons.album_rounded, color: Color(0xFFC8102E), size: 30),
                  const SizedBox(width: 9),
                  const Text('DYN vinyl',
                      style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Scan music',
                    onPressed: scanning ? null : _scan,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: tab == 2
                  ? _SearchView(songs: songs, onPlay: _play)
                  : tab == 1
                      ? _LibraryView(songs: songs, onPlay: _play)
                      : _homeContent(),
            ),
            DynVinylMiniPlayer(
              onOpen: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PlayerScreen()),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: LiquidGlass(
                radius: 30,
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _nav(Icons.home_rounded, 'Home', 0),
                    _nav(Icons.library_music_rounded, 'Library', 1),
                    _nav(Icons.search_rounded, 'Search', 2),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _homeContent() => ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
        children: [
          const Text('Your music, your way.',
              style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          const Text('Offline listening starts here.',
              style: TextStyle(color: Colors.white60)),
          const SizedBox(height: 22),
          LiquidGlass(
            radius: 24,
            child: Row(
              children: [
                const Icon(Icons.folder_open_rounded, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Local music library',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                      Text('${songs.length} tracks on this device',
                          style: const TextStyle(color: Colors.white60, fontSize: 12)),
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: scanning ? null : _scan,
                  child: Text(scanning ? 'Scanning' : 'Scan'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              const Expanded(
                child: Text('Recently available',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              ),
              Text('${songs.length} songs',
                  style: const TextStyle(color: Colors.white54)),
            ],
          ),
          const SizedBox(height: 8),
          if (scanning)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (songs.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(message ?? 'Scan your device to find music.',
                  style: const TextStyle(color: Colors.white60)),
            )
          else
            ...songs.take(12).map((song) => _SongTile(song: song, onTap: () => _play(song))),
        ],
      );

  Widget _nav(IconData icon, String label, int index) {
    final active = tab == index;
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => setState(() => tab = index),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: active ? Colors.white : Colors.white54),
            Text(label, style: TextStyle(
              fontSize: 11,
              color: active ? Colors.white : Colors.white54,
              fontWeight: active ? FontWeight.w700 : FontWeight.w400,
            )),
          ],
        ),
      ),
    );
  }
}

class _LibraryView extends StatelessWidget {
  const _LibraryView({required this.songs, required this.onPlay});
  final List<SongModel> songs;
  final ValueChanged<SongModel> onPlay;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Your Library',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          if (songs.isEmpty)
            const Text('No songs loaded. Use Scan on the Home tab.',
                style: TextStyle(color: Colors.white60))
          else
            ...songs.map((song) => _SongTile(song: song, onTap: () => onPlay(song))),
        ],
      );
}

class _SearchView extends StatefulWidget {
  const _SearchView({required this.songs, required this.onPlay});
  final List<SongModel> songs;
  final ValueChanged<SongModel> onPlay;

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.songs.where((song) {
      final haystack = '${song.title} ${song.artist ?? ''} ${song.album ?? ''}'.toLowerCase();
      return haystack.contains(query.toLowerCase());
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            onChanged: (value) => setState(() => query = value),
            decoration: InputDecoration(
              hintText: 'Search your music',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white.withOpacity(0.08),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: filtered.map((song) =>
                _SongTile(song: song, onTap: () => widget.onPlay(song))).toList(),
          ),
        ),
      ],
    );
  }
}

class _SongTile extends StatelessWidget {
  const _SongTile({required this.song, required this.onTap});
  final SongModel song;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 3, horizontal: 2),
        onTap: onTap,
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: QueryArtworkWidget(
            id: song.id,
            type: ArtworkType.AUDIO,
            artworkWidth: 52,
            artworkHeight: 52,
            artworkFit: BoxFit.cover,
            nullArtworkWidget: Container(
              width: 52,
              height: 52,
              color: const Color(0xFF24242A),
              child: const Icon(Icons.album_rounded, color: Colors.white70),
            ),
          ),
        ),
        title: Text(song.title,
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(song.artist ?? 'Unknown artist',
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white60)),
        trailing: const Icon(Icons.play_circle_outline_rounded, color: Colors.white70),
      );
}
