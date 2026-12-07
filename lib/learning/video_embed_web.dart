import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:web/web.dart' as web;

Widget buildYoutubePlayer(String videoId) => Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.end,
  children: [
    _YoutubeEmbed(videoId: videoId),
    TextButton.icon(
      onPressed: () => launchUrl(
        Uri.https('www.youtube.com', '/watch', {'v': videoId}),
        mode: LaunchMode.externalApplication,
      ),
      icon: const Icon(Icons.open_in_new_rounded, size: 18),
      label: const Text('Buka YouTube'),
    ),
  ],
);

class _YoutubeEmbed extends StatefulWidget {
  const _YoutubeEmbed({required this.videoId});

  final String videoId;

  @override
  State<_YoutubeEmbed> createState() => _YoutubeEmbedState();
}

class _YoutubeEmbedState extends State<_YoutubeEmbed> {
  late final String _viewType;

  @override
  void initState() {
    super.initState();
    _viewType = 'equilearn-youtube-${widget.videoId}';
    if (!_registeredViews.contains(_viewType)) {
      ui_web.platformViewRegistry.registerViewFactory(_viewType, (viewId) {
        final frame = web.HTMLIFrameElement()
          ..src =
              'https://www.youtube-nocookie.com/embed/${widget.videoId}?playsinline=1&rel=0'
          ..title = 'Video pembelajaran EquiLearn'
          ..allow = 'accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share'
          ..setAttribute('allowfullscreen', 'true');
        frame.style
          ..border = '0'
          ..width = '100%'
          ..height = '100%';
        return frame;
      });
      _registeredViews.add(_viewType);
    }
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(18),
    child: AspectRatio(
      aspectRatio: 16 / 9,
      child: HtmlElementView(viewType: _viewType),
    ),
  );
}

final Set<String> _registeredViews = <String>{};
