import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:on_audio_query/on_audio_query.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(DynVinylApp());
  JustAudioBackground.init(
    androidNotificationChannelId: 'com.dynvinyl.audio',
    androidNotificationChannelName: 'Dyn Vinyl Audio',
    androidNotificationOngoing: true,
    androidNotificationIcon: 'mipmap/ic_launcher',
  );
}

final AudioPlayer player = AudioPlayer();
List<SongModel> globalSongs = [];
SongModel? globalCurrent;

Future<void> playNextGlobal(int delta) async {
  if (globalCurrent == null || globalSongs.isEmpty) return;
  int idx = globalSongs.indexOf(globalCurrent!);
  int nextIdx = (idx + delta + globalSongs.length) % globalSongs.length;
  SongModel song = globalSongs[nextIdx];
  globalCurrent = song;
  await player.setAudioSource(
    AudioSource.uri(
      Uri.parse(song.uri ?? ""),
      tag: MediaItem(
        id: song.uri ?? "",
        album: song.album ?? "Dyn Vinyl",
        title: song.title,
        artist: song.artist ?? "Unknown",
      ),
    ),
  );
  await player.play();
}

class ArtistStyle {
  static int hash(String s) {
    int h = 0;
    for (int i = 0; i < s.length; i++) {
      h = (h * 31 + s.codeUnitAt(i)) % 100000;
    }
    return h;
  }

  static TextStyle fontFor(String artist, double size) {
    int h = hash(artist) % 4;
    if (h == 0) {
      return TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: size);
    }
    if (h == 1) {
      return TextStyle(fontFamily: 'serif', fontWeight: FontWeight.bold, fontSize: size);
    }
    if (h == 2) {
      return TextStyle(fontFamily: 'sans-serif', fontWeight: FontWeight.w700, letterSpacing: 0.5, fontSize: size);
    }
    return TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: size);
  }

  static Color fontColorFor(String artist) {
    List<Color> c = [Colors.white, Colors.red, Colors.orange, Colors.green, Colors.pink, Colors.cyan, Colors.amber, Colors.lime];
    return c[hash(artist) % c.length];
  }

  static Color bgFor(String artist) {
    List<Color> b = [Color(0xFF1A1A1A), Color(0xFF0F2B1A), Color(0xFF2B1A0F), Color(0xFF1A0F2B), Color(0xFF2B0F1A), Color(0xFF0F1A2B)];
    return b[hash(artist) % b.length];
  }

  static Color accentFor(String artist) {
    List<Color> a = [Colors.red, Colors.green, Colors.orange, Colors.purple, Colors.pink, Colors.teal, Colors.blue, Colors.amber];
    return a[(hash(artist) + 3) % a.length];
  }
}

// FIXED GLASS - SIMPLE, NO NESTED BRACKETS
Widget glass(Widget child, double radius) {
  return Container(
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.15),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: Colors.white.withOpacity(0.35),
      ),
    ),
    child: child,
  );
}

Widget artwork(int id, double w, double h, Color fallback) {
  return ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: QueryArtworkWidget(
      id: id,
      type: ArtworkType.AUDIO,
      artworkWidth: w,
      artworkHeight: h,
      nullArtworkWidget: Container(
        width: w,
        height: h,
        color: fallback,
        child: Icon(Icons.music_note, color: Colors.white),
      ),
    ),
  );
}

class DynVinylApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: Colors.black),
      home: MainNav(),
    );
  }
}

class MainNav extends StatefulWidget {
  @override
  _MainNavState createState() => _MainNavState();
}

class _MainNavState extends State<MainNav> {
  int tab = 0;
  final OnAudioQuery q = OnAudioQuery();

  @override
  void initState() {
    super.initState();
    load();
    player.playingStream.listen((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> load() async {
    await q.permissionsRequest();
    var s = await q.querySongs(
      sortType: SongSortType.TITLE,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );
    setState(() {
      globalSongs = s;
    });
  }

  Future<void> playSong(SongModel song) async {
    setState(() {
      globalCurrent = song;
    });
    await player.setAudioSource(
      AudioSource.uri(
        Uri.parse(song.uri ?? ""),
        tag: MediaItem(
          id: song.uri ?? "",
          album: song.album ?? "Dyn Vinyl",
          title: song.title,
          artist: song.artist ?? "Unknown",
        ),
      ),
    );
    await player.play();
  }

  void openArtist(String artist) {
    List<SongModel> list = globalSongs.where((s) => (s.artist ?? "") == artist).toList();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ArtistPage(artist: artist, songs: list, onPlay: playSong),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: tab == 0
                ? HomeTab(onPlay: playSong, onArtist: openArtist)
                : LibraryTab(onPlay: playSong, onArtist: openArtist),
          ),
          if (globalCurrent != null)
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FullPlayer(song: globalCurrent!),
                  ),
                );
              },
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: glass(
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Row(
                      children: [
                        artwork(globalCurrent!.id, 44, 44, ArtistStyle.accentFor(globalCurrent!.artist ?? "Dyn")),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                globalCurrent!.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ArtistStyle.fontFor(globalCurrent!.artist ?? "Dyn", 14).copyWith(
                                  color: ArtistStyle.fontColorFor(globalCurrent!.artist ?? "Dyn"),
                                ),
                              ),
                              Text(
                                globalCurrent!.artist ?? "Unknown",
                                style: TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.skip_previous, color: Colors.white),
                          onPressed: () => playNextGlobal(-1),
                        ),
                        IconButton(
                          icon: Icon(player.playing ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 30),
                          onPressed: () => player.playing ? player.pause() : player.play(),
                        ),
                        IconButton(
                          icon: Icon(Icons.skip_next, color: Colors.white),
                          onPressed: () => playNextGlobal(1),
                        ),
                      ],
                    ),
                  ),
                  28,
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.black,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white54,
        currentIndex: tab,
        onTap: (i) {
          setState(() {
            tab = i;
          });
        },
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.library_music), label: "Library"),
        ],
      ),
    );
  }
}

class HomeTab extends StatelessWidget {
  final Function(SongModel) onPlay;
  final Function(String) onArtist;
  HomeTab({required this.onPlay, required this.onArtist});

  @override
  Widget build(BuildContext context) {
    List<SongModel> songs = globalSongs;
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.red,
              child: Text("D", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
            ),
            SizedBox(width: 10),
            Text("Good evening", style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
          ],
        ),
        SizedBox(height: 14),
        Row(
          children: [
            Chip(label: Text("All"), backgroundColor: Colors.green),
            SizedBox(width: 8),
            Chip(label: Text("Music")),
            SizedBox(width: 8),
            Chip(label: Text("Downloaded")),
          ],
        ),
        SizedBox(height: 18),
        Text("Made For You >", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        SizedBox(height: 10),
        SizedBox(
          height: 170,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: songs.length,
            separatorBuilder: (_, __) => SizedBox(width: 10),
            itemBuilder: (_, i) {
              SongModel s = songs[i];
              String artist = s.artist ?? "Dyn";
              return GestureDetector(
                onTap: () => onArtist(artist),
                child: Container(
                  width: 130,
                  decoration: BoxDecoration(
                    color: ArtistStyle.bgFor(artist),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: artwork(s.id, 110, 110, ArtistStyle.accentFor(artist))),
                      SizedBox(height: 6),
                      Text(
                        artist.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ArtistStyle.fontFor(artist, 14).copyWith(
                          color: ArtistStyle.fontColorFor(artist),
                        ),
                      ),
                      Text("Mix ${i + 1}", style: TextStyle(color: Colors.white60, fontSize: 12)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(height: 18),
        Text("Top 10 in the Philippines Today >", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        SizedBox(height: 10),
        SizedBox(
          height: 190,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: songs.length > 10 ? 10 : songs.length,
            separatorBuilder: (_, __) => SizedBox(width: 4),
            itemBuilder: (_, i) {
              SongModel s = songs[i];
              String artist = s.artist ?? "Dyn";
              return Stack(
                children: [
                  Padding(
                    padding: EdgeInsets.only(left: 28),
                    child: GestureDetector(
                      onTap: () => onPlay(s),
                      child: Container(
                        width: 130,
                        height: 170,
                        decoration: BoxDecoration(
                          color: ArtistStyle.bgFor(artist),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: artwork(s.id, 130, 170, ArtistStyle.accentFor(artist)),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    bottom: 20,
                    child: Text(
                      "${i + 1}",
                      style: TextStyle(
                        fontSize: 90,
                        fontWeight: FontWeight.w900,
                        color: Colors.black,
                        shadows: [Shadow(color: ArtistStyle.fontColorFor(artist), blurRadius: 2)],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        if (songs.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: 40),
            child: Center(child: Text("No songs yet. Add MP3s to your phone.")),
          ),
      ],
    );
  }
}

class LibraryTab extends StatelessWidget {
  final Function(SongModel) onPlay;
  final Function(String) onArtist;
  LibraryTab({required this.onPlay, required this.onArtist});

  @override
  Widget build(BuildContext context) {
    List<SongModel> songs = globalSongs;
    List<String> artists = songs.map((s) => s.artist ?? "Unknown").toSet().toList();
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        Row(
          children: [
            CircleAvatar(backgroundColor: Colors.red, child: Text("D")),
            SizedBox(width: 10),
            Text("Your Library", style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            Spacer(),
            Icon(Icons.search),
            SizedBox(width: 12),
            Icon(Icons.add),
          ],
        ),
        SizedBox(height: 14),
        Row(
          children: [
            Chip(label: Text("Playlists")),
            SizedBox(width: 8),
            Chip(label: Text("Albums")),
            SizedBox(width: 8),
            Chip(label: Text("Downloaded")),
          ],
        ),
        SizedBox(height: 14),
        Text("Recents", style: TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            childAspectRatio: 0.75,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemCount: artists.length,
          itemBuilder: (_, i) {
            String artist = artists[i];
            SongModel first = songs.firstWhere((s) => (s.artist ?? "Unknown") == artist);
            return GestureDetector(
              onTap: () => onArtist(artist),
              child: Container(
                decoration: BoxDecoration(
                  color: ArtistStyle.bgFor(artist),
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: artwork(first.id, 120, 120, ArtistStyle.accentFor(artist))),
                    SizedBox(height: 6),
                    Text(
                      artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ArtistStyle.fontFor(artist, 13).copyWith(
                        color: ArtistStyle.fontColorFor(artist),
                      ),
                    ),
                    Text("Playlist - Dyn Vinyl", style: TextStyle(color: Colors.white60, fontSize: 11)),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class ArtistPage extends StatelessWidget {
  final String artist;
  final List<SongModel> songs;
  final Function(SongModel) onPlay;
  ArtistPage({required this.artist, required this.songs, required this.onPlay});

  @override
  Widget build(BuildContext context) {
    Color bg = ArtistStyle.bgFor(artist);
    Color fontColor = ArtistStyle.fontColorFor(artist);
    Color accent = ArtistStyle.accentFor(artist);
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Spacer(),
                  Icon(Icons.share, color: Colors.white),
                  SizedBox(width: 12),
                  Icon(Icons.more_horiz, color: Colors.white),
                ],
              ),
            ),
            SizedBox(height: 10),
            Container(
              height: 200,
              width: double.infinity,
              child: songs.isNotEmpty
                  ? artwork(songs[0].id, 400, 200, accent)
                  : Container(color: accent),
            ),
            Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      artist.toUpperCase(),
                      style: ArtistStyle.fontFor(artist, 28).copyWith(color: fontColor),
                    ),
                  ),
                  Icon(Icons.star_border, color: Colors.white),
                  SizedBox(width: 12),
                  Container(
                    decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: IconButton(
                      icon: Icon(Icons.play_arrow, color: Colors.black),
                      onPressed: () {
                        if (songs.isNotEmpty) onPlay(songs[0]);
                      },
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text("Top Songs >", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: fontColor)),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: songs.length,
                itemBuilder: (_, i) {
                  SongModel s = songs[i];
                  return ListTile(
                    leading: artwork(s.id, 48, 48, accent),
                    title: Text(s.title, style: ArtistStyle.fontFor(artist, 14).copyWith(color: fontColor)),
                    subtitle: Text(artist, style: TextStyle(color: Colors.white70)),
                    trailing: Icon(Icons.more_vert, color: Colors.white),
                    onTap: () => onPlay(s),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FullPlayer extends StatefulWidget {
  final SongModel song;
  FullPlayer({required this.song});
  @override
  _FullPlayerState createState() => _FullPlayerState();
}

class _FullPlayerState extends State<FullPlayer> {
  @override
  Widget build(BuildContext context) {
    String artist = widget.song.artist ?? "Dyn";
    Color bg = ArtistStyle.bgFor(artist);
    Color fontColor = ArtistStyle.fontColorFor(artist);
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: artwork(widget.song.id, 500, 800, bg)),
          Positioned.fill(child: Container(color: bg.withOpacity(0.45))),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black.withOpacity(0.2), Colors.black.withOpacity(0.6)],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      glass(
                        IconButton(
                          icon: Icon(Icons.keyboard_arrow_down, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                        100,
                      ),
                      Spacer(),
                      glass(
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          child: Text("...", style: TextStyle(color: Colors.white, fontSize: 18)),
                        ),
                        25,
                      ),
                    ],
                  ),
                ),
                Spacer(),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: glass(
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ArtistStyle.fontFor(artist, 22).copyWith(color: fontColor),
                                ),
                                Text(artist, style: TextStyle(color: Colors.white70, fontSize: 16)),
                              ],
                            ),
                          ),
                          Icon(Icons.devices, color: Colors.white),
                          SizedBox(width: 12),
                          Icon(Icons.add_circle_outline, color: Colors.white, size: 32),
                        ],
                      ),
                    ),
                    28,
                  ),
                ),
                SizedBox(height: 20),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: StreamBuilder<Duration>(
                    stream: player.positionStream,
                    builder: (_, snap) {
                      Duration pos = snap.data ?? Duration.zero;
                      Duration total = player.duration ?? Duration(seconds: 1);
                      double v = (pos.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
                      return Column(
                        children: [
                          Slider(
                            value: v,
                            onChanged: (val) {
                              player.seek(Duration(milliseconds: (val * total.inMilliseconds).toInt()));
                            },
                            activeColor: Colors.white,
                            inactiveColor: Colors.white.withOpacity(0.35),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("${pos.inMinutes}:${(pos.inSeconds % 60).toString().padLeft(2, '0')}", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                              Text("-${(total - pos).inMinutes}:${((total - pos).inSeconds % 60).toString().padLeft(2, '0')}", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
                SizedBox(height: 16),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 28),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      glass(
                        Container(
                          width: 72,
                          height: 72,
                          child: IconButton(
                            icon: Icon(Icons.skip_previous, color: Colors.white, size: 32),
                            onPressed: () => playNextGlobal(-1),
                          ),
                        ),
                        100,
                      ),
                      glass(
                        Container(
                          width: 84,
                          height: 84,
                          child: IconButton(
                            icon: Icon(player.playing ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 36),
                            onPressed: () {
                              setState(() {
                                if (player.playing) {
                                  player.pause();
                                } else {
                                  player.play();
                                }
                              });
                            },
                          ),
                        ),
                        100,
                      ),
                      glass(
                        Container(
                          width: 72,
                          height: 72,
                          child: IconButton(
                            icon: Icon(Icons.skip_next, color: Colors.white, size: 32),
                            onPressed: () => playNextGlobal(1),
                          ),
                        ),
                        100,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 20),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: glass(
                    Padding(
                      padding: EdgeInsets.fromLTRB(20, 16, 20, 24),
                      child: Row(
                        children: [
                          Text("Lyrics", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                          Spacer(),
                          Icon(Icons.keyboard_arrow_up, color: Colors.white54),
                        ],
                      ),
                    ),
                    28,
                  ),
                ),
                SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}