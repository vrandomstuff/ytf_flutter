import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:isolate';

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

ffi.DynamicLibrary openYtfLibrary() {
  if (Platform.isAndroid || Platform.isLinux) {
    return ffi.DynamicLibrary.open('libytf_core.so');
  }
  if (Platform.isWindows) {
    for (final name in ['ytf_core.dll', 'libytf_core.dll']) {
      try {
        return ffi.DynamicLibrary.open(name);
      } catch (_) {
        // Try next candidate.
      }
    }
    return ffi.DynamicLibrary.process();
  }
  return ffi.DynamicLibrary.process();
}

class Api {
  Api();

  static List<VideoItem> _parseVideoList(String jsonString) {
    final parsedList = jsonDecode(jsonString) as List<dynamic>;
    return parsedList
        .map((item) => VideoItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<VideoItem>?> ytSearch(
    ffi.Pointer<ytf_ffi.YtfContext> ctx,
    String query,
    int page,
  ) async {
    final ctxAddress = ctx.address;
    final jsonString = await Isolate.run(() {
      final ytfCore = ytf_ffi.YtfCore(openYtfLibrary());
      final queryPtr = query.toNativeUtf8().cast<ffi.Char>();
      final resultPtr = ytfCore.ytfSearch(
        ffi.Pointer<ytf_ffi.YtfContext>.fromAddress(ctxAddress),
        queryPtr,
        page,
        true,
        ffi.nullptr,
      );
      malloc.free(queryPtr);

      if (resultPtr == ffi.nullptr) {
        return null;
      }

      final json = resultPtr.cast<Utf8>().toDartString();
      ytfCore.ytfStringFree(resultPtr);
      return json;
    });

    if (jsonString == null) {
      return null;
    }
    return _parseVideoList(jsonString);
  }

  Future<String?> getM3u8Playlist(
    ffi.Pointer<ytf_ffi.YtfContext> ctx,
    String videoId,
  ) async {
    final ctxAddress = ctx.address;
    return Isolate.run(() {
      final ytfCore = ytf_ffi.YtfCore(openYtfLibrary());
      final videoIdPtr = videoId.toNativeUtf8().cast<ffi.Char>();
      final baseUrlPtr = ''.toNativeUtf8().cast<ffi.Char>();
      final resultPtr = ytfCore.ytfGetM3u8Playlist(
        ffi.Pointer<ytf_ffi.YtfContext>.fromAddress(ctxAddress),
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
      ytfCore.ytfStringFree(resultPtr);
      return playlist;
    });
  }
}
