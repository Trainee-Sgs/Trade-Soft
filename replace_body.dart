import 'dart:io';

void main() {
  final file = File('c:\\Users\\lenovo\\StudioProjects\\Trade_soft\\lib\\Reports\\customer_category_wise_sales.dart');
  final content = file.readAsStringSync();
  
  final newCode = File('c:\\Users\\lenovo\\StudioProjects\\Trade_soft\\new_view_list_body.dart').readAsStringSync();

  // Find where _viewListBody starts and where build starts
  final startIndex = content.indexOf('  Widget _viewListBody() {');
  final endIndex = content.indexOf('  // ── Build ──────────────────────────────────────────────────────────────────');

  if (startIndex == -1 || endIndex == -1) {
    print('Could not find the function boundaries.');
    return;
  }

  final newContent = '${content.substring(0, startIndex)}$newCode\\n\\n${content.substring(endIndex)}';
  
  file.writeAsStringSync(newContent);
  print('Successfully replaced _viewListBody!');
}
