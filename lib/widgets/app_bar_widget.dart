import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AppBarWidget extends StatelessWidget implements PreferredSizeWidget {
  final String url;
  final Function(String)? onUrlChanged;
  final VoidCallback? onSettingsPressed;
  final VoidCallback? onMenuPressed;

  const AppBarWidget({
    super.key,
    required this.url,
    this.onUrlChanged,
    this.onSettingsPressed,
    this.onMenuPressed,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: _buildUrlBar(),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: () {
            // This would trigger a reload in the WebView
            onUrlChanged?.call(url);
          },
          tooltip: 'Reload',
        ),
        IconButton(
          icon: const Icon(Icons.open_in_browser),
          onPressed: _openInExternalBrowser,
          tooltip: 'Open in Browser',
        ),
        IconButton(
          icon: const Icon(Icons.settings),
          onPressed: onSettingsPressed,
          tooltip: 'Settings',
        ),
      ],
      leading: IconButton(
        icon: const Icon(Icons.menu),
        onPressed: onMenuPressed,
        tooltip: 'Menu',
      ),
    );
  }

  Widget _buildUrlBar() {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(
            Icons.lock,
            size: 16,
            color: url.startsWith('https') ? Colors.green : Colors.grey,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              url,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }

  Future<void> _openInExternalBrowser() async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      print('Error opening URL in external browser: $e');
    }
  }
}
