import 'package:flutter/material.dart';
import 'package:ytf_flutter/api.dart';
import 'package:ytf_flutter/video.dart';
import 'package:ytf_flutter/ytfCore.g.dart' as ytf_ffi;
import 'dart:ffi' as ffi;

class VideoList extends StatelessWidget {
  const VideoList({
    super.key,
    required this._videos,
    required this._loadMore,
    required this.ytf,
    required this.ctx,
  });
  
  final List<VideoItem> _videos;
  final ytf_ffi.YtfCore ytf;
  final ffi.Pointer<ytf_ffi.YtfContext> ctx;
  
  final dynamic _loadMore;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          // 1. The Video Grid
          Padding(
            padding: const EdgeInsets.all(10.0), // Give it some breathing room
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: _videos
                  .map((video) => VideoEntry(ytf: ytf, ctx: ctx, video: video))
                  .toList(),
            ),
          ),
    
          // 2. The Load More button
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: IconButton.filled(
                onPressed: _loadMore,
                icon: const Icon(Icons.expand_more),
                tooltip: "Load more",
                iconSize: 50,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
