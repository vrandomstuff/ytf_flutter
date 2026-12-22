import 'dart:io';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:ytf_flutter/api.dart';
import 'package:ytf_flutter/ytfCore.g.dart' as ytf_ffi;
import 'dart:ffi' as ffi;

class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({
    required this.ytf,
    required this.ctx,
    required this.videoId,
    super.key,
  });

  final ytf_ffi.YtfCore ytf;
  final String videoId;
  final ffi.Pointer<ytf_ffi.YtfContext> ctx;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final Api _api = Api(widget.ytf);
  Player? _player;
  VideoController? _controller;
  File? _playlistFile;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializeVideoPlayer();
  }

  Future<void> _initializeVideoPlayer() async {
    try {
      final playlist = _api.getM3u8Playlist(widget.ctx, widget.videoId);
      if (playlist == null) {
        if (!mounted) return;
        setState(() {
          _error = 'Could not load video.';
        });
        return;
      }

      final tempDir = await Directory.systemTemp.createTemp('ytf_');
      final playlistFile = File('${tempDir.path}/${_safeFileName(widget.videoId)}.m3u8');
      await playlistFile.writeAsString(playlist);

      final player = Player();
      final controller = VideoController(player);
      if (!mounted) {
        await player.dispose();
        await _deleteTempFile(playlistFile);
        return;
      }
      setState(() {
        _playlistFile = playlistFile;
        _player = player;
        _controller = controller;
      });
      await player.open(Media(playlistFile.path));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load video.';
      });
    }
  }

  String _safeFileName(String value) {
    return value.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  }

  Future<void> _deleteTempFile(File file) async {
    try {
      final dir = file.parent;
      if (await file.exists()) {
        await file.delete();
      }
      if (await dir.exists()) {
        await dir.delete();
      }
    } catch (_) {
      // Best-effort cleanup.
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
            )
          : controller != null
              ? Video(controller: controller)
              : const Center(child: CircularProgressIndicator()),
    );
  }

  @override
  void dispose() {
    _player?.dispose();
    final playlistFile = _playlistFile;
    if (playlistFile != null) {
      _deleteTempFile(playlistFile);
    }
    super.dispose();
  }
}
