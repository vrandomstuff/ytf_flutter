import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:ytf_flutter/api.dart';
import 'package:ytf_flutter/video_list.dart';
import 'package:ytf_flutter/ytfCore.g.dart' as ytf_ffi;

ffi.DynamicLibrary _openYtfLibrary() {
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

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();

  final ytfCore = ytf_ffi.YtfCore(_openYtfLibrary());
  final ytfContext = ytfCore.ytfContextNew(ffi.nullptr, ffi.nullptr);
  if (ytfContext == ffi.nullptr) {
    throw FlutterError('Unable to initialize ytf-core context.');
  }
  runApp(App(ytf: ytfCore, ctx: ytfContext));
}

class App extends StatelessWidget {
  const App({required this.ytf, required this.ctx, super.key});

  final ytf_ffi.YtfCore ytf;
  final ffi.Pointer<ytf_ffi.YtfContext> ctx;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ytf',
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: AppHome(ytf: ytf, ctx: ctx),
    );
  }
}

class AppHome extends StatefulWidget {
  const AppHome({required this.ytf, required this.ctx, super.key});

  final ytf_ffi.YtfCore ytf;
  final ffi.Pointer<ytf_ffi.YtfContext> ctx;

  @override
  State<AppHome> createState() => _AppHomeState();
}

class _AppHomeState extends State<AppHome> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submitSearch() {
    final query = _controller.text.trim();
    if (query.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SearchResults(
          ytf: widget.ytf,
          ctx: widget.ctx,
          query: query,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ytf'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SearchBar(
            controller: _controller,
            hintText: 'Search...',
            onSubmitted: (_) => _submitSearch(),
            trailing: [
              IconButton(
                icon: const Icon(Icons.search),
                onPressed: _submitSearch,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SearchResults extends StatefulWidget {
  const SearchResults({
    required this.ytf,
    required this.ctx,
    required this.query,
    super.key,
  });

  final ytf_ffi.YtfCore ytf;
  final ffi.Pointer<ytf_ffi.YtfContext> ctx;
  final String query;

  @override
  State<SearchResults> createState() => _SearchResultsState();
}

class _SearchResultsState extends State<SearchResults> {
  List<VideoItem> _videos = [];
  bool _isLoading = true;
  int _page = 1;
  String? _error;

  late final Api _api = Api(widget.ytf);

  @override
  void initState() {
    super.initState();
    _fetchVideos();
  }

  Future<void> _loadMore() async {
    _page += 1;
    await _fetchVideos();
  }

  Future<void> _fetchVideos() async {
    try {
      final videos = _api.ytSearch(widget.ctx, widget.query, _page);
      if (!mounted) return;
      if (videos == null) {
        setState(() {
          _error = 'Could not load videos.';
          _isLoading = false;
        });
        return;
      }
      setState(() {
        _videos = [..._videos, ...videos];
        _error = null;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load videos.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.query),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _videos.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _videos.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  setState(() {
                    _error = null;
                    _isLoading = true;
                  });
                  _fetchVideos();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    return VideoList(
      ytf: widget.ytf,
      ctx: widget.ctx,
      videos: _videos,
      loadMore: _loadMore,
    );
  }
}
