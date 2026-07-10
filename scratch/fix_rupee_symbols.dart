import 'dart:io';
import 'dart:convert';

void main() {
  final dir = Directory('lib');
  if (!dir.existsSync()) {
    print('lib directory not found');
    return;
  }

  final files = dir.listSync(recursive: true);
  int modifiedCount = 0;

  final replacements = {
    'â‚¹': '\\u20B9', // ₹
    'â€¢': '•',       // •
    'â€“': '–',       // –
    'â€”': '—',       // —
    'â”€': '─',
    'â”œ': '├',
    'â”¤': '┤',
    'â”˜': '┘',
    'â”Œ': '┌',
    'â”‚': '│',
    'â””': '└',
    'â•': '═',
  };

  for (final entity in files) {
    if (entity is File && entity.path.endsWith('.dart')) {
      try {
        final bytes = entity.readAsBytesSync();
        // Decode bytes as UTF-8
        String content;
        try {
          content = utf8.decode(bytes);
        } catch (_) {
          // Fallback to Latin-1 if it has invalid UTF-8 bytes
          content = latin1.decode(bytes);
        }

        var newContent = content;
        bool changed = false;

        replacements.forEach((key, value) {
          if (newContent.contains(key)) {
            newContent = newContent.replaceAll(key, value);
            changed = true;
          }
        });

        if (changed) {
          entity.writeAsBytesSync(utf8.encode(newContent));
          print('Fixed symbols in: ${entity.path}');
          modifiedCount++;
        }
      } catch (e) {
        print('Error processing file ${entity.path}: $e');
      }
    }
  }

  print('Done. Total files modified: $modifiedCount');
}
