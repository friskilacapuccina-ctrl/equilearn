import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

Widget buildYoutubePlayer(String videoId) => _ExternalVideo(videoId: videoId);

class _ExternalVideo extends StatelessWidget {
  const _ExternalVideo({required this.videoId});

  final String videoId;

  Future<void> _open(BuildContext context) async {
    final url = Uri.https('www.youtube.com', '/watch', {'v': videoId});
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Video tidak dapat dibuka. Periksa koneksi internet.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 16 / 9,
    child: Material(
      color: const Color(0xFFE6EFE4),
      borderRadius: BorderRadius.circular(18),
      child: Center(
        child: FilledButton.icon(
          onPressed: () => _open(context),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Tonton video'),
        ),
      ),
    ),
  );
}
