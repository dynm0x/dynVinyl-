import 'package:flutter/material.dart';

void main() {
  runApp(DynVinylApp());
}

class DynVinylApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Dyn Vinyl',
      theme: ThemeData.dark(),
      home: HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? playingSong;
  bool isPlaying = false;

  final songs = [
    {"title": "Midnight Drive", "artist": "Dyn"},
    {"title": "Bacolod Nights", "artist": "Dyn"},
    {"title": "Vinyl Love", "artist": "Dyn"},
    {"title": "Offline Vibes", "artist": "Dyn"},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text("Dyn Vinyl", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 26)),
        actions: [Icon(Icons.search), SizedBox(width: 16)],
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text("Your Library", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: songs.length,
              itemBuilder: (context, index) {
                final song = songs[index];
                final isCurrent = playingSong == song["title"];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.purple,
                    child: Icon(isCurrent ? Icons.music_note : Icons.album, color: Colors.white),
                  ),
                  title: Text(song["title"]!, style: TextStyle(color: Colors.white)),
                  subtitle: Text(song["artist"]!, style: TextStyle(color: Colors.white60)),
                  trailing: IconButton(
                    icon: Icon(isCurrent && isPlaying ? Icons.pause_circle : Icons.play_circle, size: 36, color: Colors.white),
                    onPressed: () {
                      setState(() {
                        if (playingSong == song["title"]) {
                          isPlaying = !isPlaying;
                        } else {
                          playingSong = song["title"];
                          isPlaying = true;
                        }
                      });
                    },
                  ),
                );
              },
            ),
          ),
          // MINI PLAYER
          if (playingSong != null)
            Container(
              color: Color(0xFF1A1A1A),
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  CircleAvatar(backgroundColor: Colors.purple, child: Icon(Icons.music_note, color: Colors.white)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(playingSong!, style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(isPlaying ? "Playing..." : "Paused", style: TextStyle(color: Colors.white60, fontSize: 12)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white),
                    onPressed: () => setState(() => isPlaying = !isPlaying),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}