import 'dart:ui';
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

// FIXED NEXT / PREV - No ConcatenatedAudioSource
Future<void> playNextGlobal(int delta) async {
  if (globalCurrent == null || globalSongs.isEmpty) return;
  final idx = globalSongs.indexOf(globalCurrent!);
  final nextIdx = (idx + delta + globalSongs.length) % globalSongs.length;
  final song = globalSongs[nextIdx];
  globalCurrent = song;
  await player.setAudioSource(
    AudioSource.uri(
      Uri.parse(song.uri ?? ""),
      tag: MediaItem(id: song.uri ?? "", album: song.album ?? "Dyn Vinyl", title: song.title, artist: song.artist ?? "Unknown"),
    ),
  );
  await player.play();
}

// RANDOM FONT + COLOR - SAME ARTIST = SAME STYLE
class ArtistStyle {
  static int _hash(String s) {
    int h = 0;
    for (var c in s.codeUnits) { h = (h * 31 + c) % 100000; }
    return h;
  }
  static TextStyle fontFor(String artist, {double size = 18}) {
    final h = _hash(artist) % 8;
    final families = ['monospace', 'serif', 'sans-serif', 'monospace', 'serif', 'sans-serif', 'monospace', 'serif'];
    final weights = [FontWeight.w900, FontWeight.bold, FontWeight.w700, FontWeight.w900, FontWeight.bold, FontWeight.w800, FontWeight.w900, FontWeight.bold];
    final spacing = [1.5, 0.0, 0.5, 1.0, 0.0, 1.2, 0.0, 0.8];
    return TextStyle(fontFamily: families[h], fontWeight: weights[h], letterSpacing: spacing[h], fontSize: size);
  }
  static Color fontColorFor(String artist) {
    final c = [Colors.white, Colors.red, Colors.orange, Colors.green, Colors.pink, Colors.cyan, Colors.amber, Colors.lime, Colors.tealAccent, Colors.purpleAccent];
    return c[_hash(artist) % c.length];
  }
  static Color bgFor(String artist) {
    final b = [Color(0xFF1A1A1A), Color(0xFF0F2B1A), Color(0xFF2B1A0F), Color(0xFF1A0F2B), Color(0xFF2B0F1A), Color(0xFF0F1A2B), Color(0xFF1A2B0F), Color(0xFF3B0A0A)];
    return b[_hash(artist) % b.length];
  }
  static Color accentFor(String artist) {
    final a = [Colors.red, Colors.green, Colors.orange, Colors.purple, Colors.pink, Colors.teal, Colors.blue, Colors.amber];
    return a[(_hash(artist) + 3) % a.length];
  }
}

Widget glass({required Widget child, double radius = 28}) {
  return ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: Container(
        decoration: BoxDecoration(color: Colors.white.withOpacity(0