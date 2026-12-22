import 'dart:convert';
import 'dart:ffi' as ffi;

import 'package:ffi/ffi.dart';
import 'package:ytf_flutter/ytfCore.g.dart' as ytf_ffi;

class VideoItem {
  final String id;
  final String thumbnail;
  final String channel;
  final String channelName;
  final String title;
  final String channelAvatar;

  VideoItem({
    required this.id,
    required this.thumbnail,
    required this.channel,
    required this.channelName,
    required this.title,
    this.channelAvatar = '',
  });

  factory VideoItem.fromJson(Map<String, dynamic> json) {
    return VideoItem(
      id: json['id'] as String,
      thumbnail: json['thumbnail'] as String? ?? '',
      channel: json['channel'] as String? ?? '',
      channelName: json['channelName'] as String? ?? '',
      title: json['title'] as String? ?? '',
      channelAvatar: json['channelAvatar'] as String? ?? '',
    );
  }
}

class Api {
  Api(this._ytf);

  final ytf_ffi.YtfCore _ytf;

  List<VideoItem> _parseVideoList(String jsonString) {
    final parsedList = jsonDecode(jsonString) as List<dynamic>;
    return parsedList
        .map((item) => VideoItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  List<VideoItem>? ytSearch(
    ffi.Pointer<ytf_ffi.YtfContext> ctx,
    String query,
    int page,
  ) {
    final queryPtr = query.toNativeUtf8().cast<ffi.Char>();
    final resultPtr = _ytf.ytfSearch(
      ctx,
      queryPtr,
      page,
      true,
      ffi.nullptr,
    );
    malloc.free(queryPtr);

    if (resultPtr == ffi.nullptr) {
      return null;
    }

    final jsonString = resultPtr.cast<Utf8>().toDartString();
    _ytf.ytfStringFree(resultPtr);
    return _parseVideoList(jsonString);
  }

  String? getM3u8Playlist(
    ffi.Pointer<ytf_ffi.YtfContext> ctx,
    String videoId,
  ) {
    final videoIdPtr = videoId.toNativeUtf8().cast<ffi.Char>();
    final baseUrlPtr = ''.toNativeUtf8().cast<ffi.Char>();
    final resultPtr = _ytf.ytfGetM3u8Playlist(
      ctx,
      videoIdPtr,
      baseUrlPtr,
      true,
      ffi.nullptr,
    );
    malloc.free(videoIdPtr);
    malloc.free(baseUrlPtr);

    if (resultPtr == ffi.nullptr) {
      return null;
    }

    final playlist = resultPtr.cast<Utf8>().toDartString();
    _ytf.ytfStringFree(resultPtr);
    return playlist;
  }

}
