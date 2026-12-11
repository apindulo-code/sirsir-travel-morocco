import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// A compact, non-obstructive photo attribution control. Credits stay out of
/// the photograph and are shown only when the visitor opens the information
/// dialog.
class ImageCreditInfoButton extends StatelessWidget {
  const ImageCreditInfoButton({
    super.key,
    required this.assetPath,
    this.showLabel = false,
  });

  final String assetPath;
  final bool showLabel;

  String _label(String language, String ar, String en, String fr, String es) {
    switch (language) {
      case 'en':
        return en;
      case 'fr':
        return fr;
      case 'es':
        return es;
      default:
        return ar;
    }
  }

  Future<void> _showCredit(BuildContext context) async {
    final language = Localizations.localeOf(context).languageCode;
    final filename = assetPath.split('/').last;
    String? author;
    String? license;
    String? source;
    try {
      final markdown = await rootBundle.loadString('assets/images/CREDITS.md');
      for (final line in markdown.split('\n')) {
        if (!line.startsWith('|') || line.startsWith('|---')) continue;
        final columns = line.split('|').map((value) => value.trim()).toList();
        if (columns.length < 7 || columns[1] != filename) continue;
        author = columns[3];
        license = columns[4];
        source = columns[5];
        break;
      }
    } catch (_) {
      // Keep the dialog usable if the bundled register cannot be read.
    }
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_label(language, 'حقوق الصورة', 'Photo credits', 'Crédits photo', 'Créditos de la foto')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(filename, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text(author == null
                ? _label(language, 'بيانات المصور غير متاحة في السجل.', 'Author details are not available in the register.', 'Auteur non indiqué dans le registre.', 'Autor no indicado en el registro.')
                : author),
            if (license != null) ...[
              const SizedBox(height: 4),
              Text(license),
            ],
          ],
        ),
        actions: [
          if (source != null)
            TextButton.icon(
              onPressed: () async {
                final uri = Uri.tryParse(source!);
                if (uri != null) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
              icon: const Icon(Icons.open_in_new),
              label: Text(_label(language, 'المصدر', 'Source', 'Source', 'Fuente')),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(_label(language, 'إغلاق', 'Close', 'Fermer', 'Cerrar')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final label = _label(
      language,
      'حقوق الصورة',
      'Photo credits',
      'Crédits photo',
      'Créditos de la foto',
    );
    if (showLabel) {
      return TextButton.icon(
        onPressed: () => _showCredit(context),
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: Colors.blueGrey.shade700,
        ),
        icon: const Icon(Icons.info_outline_rounded, size: 15),
        label: Text(label, style: const TextStyle(fontSize: 10)),
      );
    }
    return Material(
      color: Colors.black.withValues(alpha: 0.58),
      shape: const CircleBorder(),
      child: SizedBox(
        width: 30,
        height: 30,
        child: IconButton(
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          tooltip: label,
          icon: const Icon(Icons.info_outline_rounded, color: Colors.white, size: 18),
          onPressed: () => _showCredit(context),
        ),
      ),
    );
  }
}
