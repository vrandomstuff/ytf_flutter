import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:ytf_flutter/api.dart';
import 'package:ytf_flutter/video_player_screen.dart';
import 'package:ytf_flutter/ytfCore.g.dart' as ytf_ffi;
import 'dart:ffi' as ffi;

class VideoEntry extends StatelessWidget {
  const VideoEntry({
    required this.ytf,
    required this.ctx,
    required this._video,
    super.key,
  });

  final ytf_ffi.YtfCore ytf;
  final VideoItem _video;
  final ffi.Pointer<ytf_ffi.YtfContext> ctx;
  
  void _playVideo(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VideoPlayerScreen(
          ytf: ytf,
          ctx: ctx,
          videoId: _video.id,
        ),
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        _playVideo(context);
      },
      child: SizedBox(
        width: 420,
        // padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(15), // Replaces borderRadius
                child: Semantics(
                  label: 'Thumbnail for the video: ${_video.title}', // Replaces alt
                  image: true,
                   child: CachedNetworkImage(
                     imageUrl: _video.thumbnail,
                     width: 420,             // Fixed width
                     height: 236,            // Fixed height
                     fit: BoxFit.cover,      // Ensures it fills the box like an img tag
                     fadeInDuration: Duration.zero,
                     fadeOutDuration: Duration.zero,
                     errorWidget: (context, url, error) => Container(
                       width: 420,
                       height: 236,
                       color: Colors.grey[800],
                     ),
                   ),
                ),
              ),
               SizedBox(
                 width: 420,
                 child: Text(
                   _video.title,
                   style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
                   maxLines: 2,
                   overflow: TextOverflow.ellipsis,
                 ),
               ),
            Row(
              children: [
                Text(_video.channelName, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),)
              ],
             )
            ],
          ),
        ],
      ),
      ),
    );
  }
}
