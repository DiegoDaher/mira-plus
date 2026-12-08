import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the trailer link (YouTube) outside the app. Hidden when there is none.
class TrailerButton extends StatelessWidget {
  const TrailerButton({super.key, required this.url, this.outlined = false});

  final String? url;
  final bool outlined;

  Future<void> _open(BuildContext context) async {
    final uri = Uri.tryParse(url ?? '');
    final opened = uri != null && await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No pudimos abrir el trailer.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) return const SizedBox.shrink();
    const icon = Icon(Icons.play_circle_outline, size: 18);
    const label = Text('Ver trailer');
    return outlined
        ? OutlinedButton.icon(onPressed: () => _open(context), icon: icon, label: label)
        : FilledButton.icon(onPressed: () => _open(context), icon: icon, label: label);
  }
}
