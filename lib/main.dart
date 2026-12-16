import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_fonts/google_fonts.dart';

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

// =====================================================
// RANDOM FONT + COLOR - SAME ARTIST = SAME STYLE EVERYWHERE
// =====================================================
class ArtistStyle {
  // 8 aesthetic fonts - pick 1 per artist
  static TextStyle fontFor(String artist, {double size = 18}) {
    final h = _hash(artist);
    switch (h % 8) {
      case 0: return GoogleFonts.bebasNeue(fontSize: size + 6, letterSpacing: 1.5, fontWeight: FontWeight.bold);
      case 1: return GoogleFonts.oswald(fontSize: size + 4, fontWeight: FontWeight.w900);
      case 2: return GoogleFonts.playfairDisplay(fontSize: size + 4, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic);
      case 3: return GoogleFonts.pacifico(fontSize: size + 2);
      case 4: return GoogleFonts.bungee(fontSize: size);
      case 5: return GoogleFonts.anton(fontSize: size + 4, letterSpacing: 1.0);
      case 6: return GoogleFonts.lobster(fontSize: size + 4);
      default: return GoogleFonts.montserrat(fontSize: size + 2, fontWeight: FontWeight.w900);
    }
  }

  // Random font color per artist
  static Color fontColorFor(String artist) {
    final colors = [Colors.white, Colors.red, Colors.orange, Colors.green, Colors.pink, Colors.cyan, Colors.amber, Colors.lime, Colors.tealAccent, Colors.purpleAccent];
    return colors[_hash(artist) % colors.length];
  }

  // Random background per artist / playlist
  static Color bgFor(String artist) {
    final bgs = [Color(0xFF1A1A1A), Color(0xFF0F2B1A), Color(0xFF2B1A0F), Color(0xFF1A0F2B), Color(0xFF2B0F1A), Color(0xFF0F1A2B), Color(0xFF1A2B0F), Color(0xFF3B0A0A)];
    return bgs[_hash(artist) % bgs.length];
  }

  static Color accentFor(String artist) {
    final accents = [Colors.red, Colors.green, Colors.orange, Colors.purple, Colors.pink, Colors.teal, Colors.blue, Colors.amber];
    return accents[(_hash(artist) + 3) % accents.length];
  }

  static int _hash(String s) {
    int h = 0;
    for (var c in s.codeUnits) { h = (h * 31 + c) % 100000; }
    return h;
  }
}

Widget glass({required Widget child, double radius = 28}) {
  return ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: Container(
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), border: Border.all(color: Colors.white.withOpacity(0.35)), borderRadius: BorderRadius.circular(radius)),
        child: child,
      ),
    ),
  );
}

class DynVinylApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: Colors.black), home: MainNav());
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
    player.playingStream.listen((_) => setState(() {}));
  }

  Future<void> load() async {
    await Permission.audio.request();
    await Permission.storage.request();
    var s = await q.querySongs(sortType: SongSortType.TITLE, uriType: UriType.EXTERNAL, ignoreCase: true);
    setState(() => globalSongs = s);
  }

  Future<void> playSong(SongModel song) async {
    setState(() => globalCurrent = song);
    final idx = globalSongs.indexOf(song);
    final sources = globalSongs.map((s) => AudioSource.uri(Uri.parse(s.uri ?? ""), tag: MediaItem(id: s.uri ?? "", album: s.album ?? "Dyn Vinyl", title: s.title, artist: s.artist ?? "Unknown"))).toList();
    await player.setAudioSource(ConcatenatedAudioSource(children: sources), initialIndex: idx);
    await player.play();
  }

  void openArtist(String artist) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ArtistPage(artist: artist, songs: globalSongs.where((s) => (s.artist ?? "") == artist).toList(), onPlay: playSong)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(child: tab == 0 ? HomeTab(onPlay: playSong, onArtist: openArtist) : LibraryTab(onPlay: playSong, onArtist: openArtist)),
          if (globalCurrent != null)
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FullPlayer(song: globalCurrent!))),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: glass(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Row(children: [
                      ClipRRect(borderRadius: BorderRadius.circular(18), child: QueryArtworkWidget(id: globalCurrent!.id, type: ArtworkType.AUDIO, nullArtworkWidget: Container(width: 44, height: 44, color: ArtistStyle.accentFor(globalCurrent!.artist ?? "Dyn"), child: Icon(Icons.music_note, color: Colors.white)), artworkWidth: 44, artworkHeight: 44)),
                      SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(globalCurrent!.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ArtistStyle.fontFor(globalCurrent!.artist ?? "Dyn", size: 14).copyWith(color: ArtistStyle.fontColorFor(globalCurrent!.artist ?? "Dyn"))),
                        Text(globalCurrent!.artist ?? "Unknown", style: TextStyle(color: Colors.white70, fontSize: 12)),
                        StreamBuilder<Duration>(stream: player.positionStream, builder: (_, snap) {
                          final pos = snap.data ?? Duration.zero;
                          final total = player.duration ?? Duration(seconds: 1);
                          return LinearProgressIndicator(value: (pos.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0), backgroundColor: Colors.white24, valueColor: AlwaysStoppedAnimation(Colors.white));
                        }),
                      ])),
                      IconButton(icon: Icon(Icons.skip_previous, color: Colors.white), onPressed: () => player.seekToPrevious()),
                      IconButton(icon: Icon(player.playing ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 30), onPressed: () => player.playing ? player.pause() : player.play()),
                      IconButton(icon: Icon(Icons.skip_next, color: Colors.white), onPressed: () => player.seekToNext()),
                    ]),
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(backgroundColor: Colors.black, selectedItemColor: Colors.white, unselectedItemColor: Colors.white54, currentIndex: tab, onTap: (i) => setState(() => tab = i), items: [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
        BottomNavigationBarItem(icon: Icon(Icons.library_music), label: "Library"),
      ]),
    );
  }
}

// HOME - Spotify + Top 10 + Random Font/Color
class HomeTab extends StatelessWidget {
  final Function(SongModel) onPlay;
  final Function(String) onArtist;
  HomeTab({required this.onPlay, required this.onArtist});

  @override
  Widget build(BuildContext context) {
    final songs = globalSongs;
    return ListView(padding: EdgeInsets.all(16), children: [
      Row(children: [CircleAvatar(backgroundColor: Colors.red, child: Text("D", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white))), SizedBox(width: 10), Text("Good evening", style: GoogleFonts.montserrat(fontSize: 26, fontWeight: FontWeight.bold))]),
      SizedBox(height: 14),
      Row(children: [Chip(label: Text("All"), backgroundColor: Colors.green), SizedBox(width: 8), Chip(label: Text("Music")), SizedBox(width: 8), Chip(label: Text("Downloaded"))]),
      SizedBox(height: 18),
      Text("Made For You >", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      SizedBox(height: 10),
      SizedBox(height: 170, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: songs.length, separatorBuilder: (_, __) => SizedBox(width: 10), itemBuilder: (_, i) {
        final s = songs[i];
        final artist = s.artist ?? "Dyn";
        return GestureDetector(onTap: () => onArtist(artist), child: Container(width: 130, decoration: BoxDecoration(color: ArtistStyle.bgFor(artist), borderRadius: BorderRadius.circular(12)), padding: EdgeInsets.all(8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(10), child: QueryArtworkWidget(id: s.id, type: ArtworkType.AUDIO, nullArtworkWidget: Container(color: ArtistStyle.accentFor(artist), child: Icon(Icons.album, color: Colors.white, size: 40)), artworkWidth: 130, artworkHeight: 110))),
          SizedBox(height: 6),
          Text(artist.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: ArtistStyle.fontFor(artist, size: 14).copyWith(color: ArtistStyle.fontColorFor(artist))),
          Text("Mix ${i+1}", style: TextStyle(color: Colors.white60, fontSize: 12)),
        ])));
      })),
      SizedBox(height: 18),
      Text("Top 10 in the Philippines Today >", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      SizedBox(height: 10),
      SizedBox(height: 190, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: songs.length > 10 ? 10 : songs.length, separatorBuilder: (_, __) => SizedBox(width: 4), itemBuilder: (_, i) {
        final s = songs[i];
        final artist = s.artist ?? "Dyn";
        return Stack(children: [
          Padding(padding: EdgeInsets.only(left: 28), child: GestureDetector(onTap: () => onPlay(s), child: Container(width: 130, decoration: BoxDecoration(color: ArtistStyle.bgFor(artist), borderRadius: BorderRadius.circular(12)), child: ClipRRect(borderRadius: BorderRadius.circular(12), child: QueryArtworkWidget(id: s.id, type: ArtworkType.AUDIO, nullArtworkWidget: Container(color: ArtistStyle.accentFor(artist), child: Icon(Icons.music_note, color: Colors.white, size: 40)), artworkWidth: 130, artworkHeight: 150))))),
          Positioned(left: 0, bottom: 20, child: Text("${i+1}", style: TextStyle(fontSize: 90, fontWeight: FontWeight.w900, color: Colors.black, shadows: [Shadow(color: ArtistStyle.fontColorFor(artist), blurRadius: 2)]))),
        ]);
      })),
      SizedBox(height: 18),
      Text("Daily Mix >", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      SizedBox(height: 10),
      SizedBox(height: 160, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: songs.length, separatorBuilder: (_, __) => SizedBox(width: 10), itemBuilder: (_, i) {
        final s = songs[i];
        final artist = s.artist ?? "Dyn";
        return GestureDetector(onTap: () => onPlay(s), child: Container(width: 130, decoration: BoxDecoration(color: ArtistStyle.bgFor(artist), borderRadius: BorderRadius.circular(12)), child: Column(children: [Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(12), child: QueryArtworkWidget(id: s.id, type: ArtworkType.AUDIO, nullArtworkWidget: Container(color: ArtistStyle.accentFor(artist)), artworkWidth: 130, artworkHeight: 130))), Padding(padding: EdgeInsets.all(6), child: Text("Daily Mix ${i+1}", style: ArtistStyle.fontFor(artist, size: 12).copyWith(color: ArtistStyle.fontColorFor(artist))))])));
      })),
      if (songs.isEmpty) Padding(padding: EdgeInsets.only(top: 40), child: Center(child: Text("No songs yet. Add MP3s to your phone."))),
    ]);
  }
}

// LIBRARY - Playlist UI with SAME font per artist
class LibraryTab extends StatelessWidget {
  final Function(SongModel) onPlay;
  final Function(String) onArtist;
  LibraryTab({required this.onPlay, required this.onArtist});
  @override
  Widget build(BuildContext context) {
    final songs = globalSongs;
    final artists = songs.map((s) => s.artist ?? "Unknown").toSet().toList();
    return ListView(padding: EdgeInsets.all(16), children: [
      Row(children: [CircleAvatar(backgroundColor: Colors.red, child: Text("D")), SizedBox(width: 10), Text("Your Library", style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)), Spacer(), Icon(Icons.search), SizedBox(width: 12), Icon(Icons.add)]),
      SizedBox(height: 14),
      Row(children: [Chip(label: Text("Playlists")), SizedBox(width: 8), Chip(label: Text("Albums")), SizedBox(width: 8), Chip(label: Text("Downloaded"))]),
      SizedBox(height: 14),
      Text("Recents", style: TextStyle(fontWeight: FontWeight.bold)),
      SizedBox(height: 10),
      GridView.builder(shrinkWrap: true, physics: NeverScrollableScrollPhysics(), gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.75, crossAxisSpacing: 10, mainAxisSpacing: 10), itemCount: artists.length, itemBuilder: (_, i) {
        final artist = artists[i];
        final first = songs.firstWhere((s) => (s.artist ?? "Unknown") == artist);
        return GestureDetector(onTap: () => onArtist(artist), child: Container(decoration: BoxDecoration(color: ArtistStyle.bgFor(artist), borderRadius: BorderRadius.circular(14)), padding: EdgeInsets.all(8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(10), child: QueryArtworkWidget(id: first.id, type: ArtworkType.AUDIO, nullArtworkWidget: Container(color: ArtistStyle.accentFor(artist), child: Icon(Icons.music_note, color: Colors.white, size: 40)), artworkWidth: 200, artworkHeight: 200))),
          SizedBox(height: 6),
          Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: ArtistStyle.fontFor(artist, size: 13).copyWith(color: ArtistStyle.fontColorFor(artist))),
          Text("Playlist • Dyn Vinyl", style: TextStyle(color: Colors.white60, fontSize: 11)),
        ])));
      }),
    ]);
  }
}

// ARTIST PAGE - Bruno / Benson / Taylor photo
class ArtistPage extends StatelessWidget {
  final String artist;
  final List<SongModel> songs;
  final Function(SongModel) onPlay;
  ArtistPage({required this.artist, required this.songs, required this.onPlay});
  @override
  Widget build(BuildContext context) {
    final bg = ArtistStyle.bgFor(artist);
    final fontColor = ArtistStyle.fontColorFor(artist);
    final accent = ArtistStyle.accentFor(artist);
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(children: [
          Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Row(children: [IconButton(icon: Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)), Spacer(), Icon(Icons.share, color: Colors.white), SizedBox(width: 12), Icon(Icons.more_horiz, color: Colors.white)])),
          SizedBox(height: 10),
          Container(height: 220, width: double.infinity, child: songs.isNotEmpty ? QueryArtworkWidget(id: songs[0].id, type: ArtworkType.AUDIO, nullArtworkWidget: Container(color: accent, child: Icon(Icons.person, size: 100, color: Colors.white)), artworkWidth: 400, artworkHeight: 220, artworkFit: BoxFit.cover) : Container(color: accent)),
          Padding(padding: EdgeInsets.all(16), child: Row(children: [
            Expanded(child: Text(artist.toUpperCase(), style: ArtistStyle.fontFor(artist, size: 28).copyWith(color: fontColor))),
            Icon(Icons.star_border, color: Colors.white),
            SizedBox(width: 12),
            Container(decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: IconButton(icon: Icon(Icons.play_arrow, color: Colors.black), onPressed: () { if (songs.isNotEmpty) onPlay(songs[0]); })),
          ])),
          Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Align(alignment: Alignment.centerLeft, child: Text("Top Songs >", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: fontColor)))),
          Expanded(child: ListView.builder(itemCount: songs.length, itemBuilder: (_, i) {
            final s = songs[i];
            return ListTile(
              leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: QueryArtworkWidget(id: s.id, type: ArtworkType.AUDIO, nullArtworkWidget: Container(width: 48, height: 48, color: accent, child: Icon(Icons.music_note, color: Colors.white)), artworkWidth: 48, artworkHeight: 48)),
              title: Text(s.title, style: ArtistStyle.fontFor(artist, size: 14).copyWith(color: fontColor)),
              subtitle: Text(artist, style: TextStyle(color: Colors.white70)),
              trailing: Icon(Icons.more_vert, color: Colors.white),
              onTap: () => onPlay(s),
            );
          })),
        ]),
      ),
    );
  }
}

// FULL PLAYER - Stargazing style + Random Font/Color
class FullPlayer extends StatefulWidget {
  final SongModel song;
  FullPlayer({required this.song});
  @override
  _FullPlayerState createState() => _FullPlayerState();
}

class _FullPlayerState extends State<FullPlayer> {
  @override
  Widget build(BuildContext context) {
    final artist = widget.song.artist ?? "Dyn";
    final bg = ArtistStyle.bgFor(artist);
    final fontColor = ArtistStyle.fontColorFor(artist);
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: QueryArtworkWidget(id: widget.song.id, type: ArtworkType.AUDIO, nullArtworkWidget: Container(color: bg), artworkFit: BoxFit.cover)),
        Positioned.fill(child: Container(color: bg.withOpacity(0.45))),
        Positioned.fill(child: Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black.withOpacity(0.2), Colors.black.withOpacity(0.6)])))),
        SafeArea(child: Column(children: [
          Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Row(children: [glass(radius: 100, child: IconButton(icon: Icon(Icons.keyboard_arrow_down, color: Colors.white), onPressed: () => Navigator.pop(context))), Spacer(), glass(radius: 25, child: Padding(padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6), child: Text("•••", style: TextStyle(color: Colors.white, fontSize: 18))))])),
          Spacer(),
          Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: glass(child: Padding(padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ArtistStyle.fontFor(artist, size: 22).copyWith(color: fontColor)), Text(artist, style: TextStyle(color: Colors.white70, fontSize: 16))])), Icon(Icons.devices, color: Colors.white), SizedBox(width: 12), Icon(Icons.add_circle_outline, color: Colors.white, size: 32)])))),
          SizedBox(height: 20),
          Padding(padding: EdgeInsets.symmetric(horizontal: 24), child: StreamBuilder<Duration>(stream: player.positionStream, builder: (_, snap) {
            final pos = snap.data ?? Duration.zero;
            final total = player.duration ?? Duration(seconds: 1);
            return Column(children: [Slider(value: (pos.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0), onChanged: (v) => player.seek(Duration(milliseconds: (v * total.inMilliseconds).toInt())), activeColor: Colors.white, inactiveColor: Colors.white.withOpacity(0.35)), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("${pos.inMinutes}:${(pos.inSeconds % 60).toString().padLeft(2, '0')}", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)), Text("-${(total - pos).inMinutes}:${((total - pos).inSeconds % 60).toString().padLeft(2, '0')}", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600))])]);
          })),
          SizedBox(height: 16),
          Padding(padding: EdgeInsets.symmetric(horizontal: 28), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [glass(radius: 100, child: Container(width: 72, height: 72, child: IconButton(icon: Icon(Icons.skip_previous, color: Colors.white, size: 32), onPressed: () => player.seekToPrevious()))), glass(radius: 100, child: Container(width: 84, height: 84, child: IconButton(icon: Icon(player.playing ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 36), onPressed: () => setState(() => player.playing ? player.pause() : player.play())))), glass(radius: 100, child: Container(width: 72, height: 72, child: IconButton(icon: Icon(Icons.skip_next, color: Colors.white, size: 32), onPressed: () => player.seekToNext())))])),
          SizedBox(height: 20),
          Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: glass(child: Padding(padding: EdgeInsets.fromLTRB(20, 16, 20, 24), child: Row(children: [Text("Lyrics", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)), Spacer(), Icon(Icons.keyboard_arrow_up, color: Colors.white54)])))),
          SizedBox(height: 12),
        ])),
      ]),
    );
  }
}