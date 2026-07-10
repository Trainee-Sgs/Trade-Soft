import 'dart:io';

void main() {
  final file = File('c:\\Users\\lenovo\\StudioProjects\\Trade_soft\\lib\\Reports\\margin_report.dart');
  var content = file.readAsStringSync();
  content = content.replaceAll('\r\n', '\n'); // Normalize

  final startSearch = '                                // ── TOTAL ROW ──\n                                TableRow(';
  final endSearch = '                              ],\n                            ),\n                          ),\n                        ),\n                      ],';

  final startIdx = content.indexOf(startSearch);
  final endIdx = content.indexOf(endSearch, startIdx);

  if (startIdx != -1 && endIdx != -1) {
    // Extract the TOTAL ROW TableRow
    final totalRowStr = content.substring(startIdx, endIdx);

    final replacement = '''                              ],
                            ),
                          ),
                        ),
                        // ── TOTAL ROW TABLE ──
                        Table(
                          columnWidths: columnWidths,
                          border: TableBorder(
                            horizontalInside: BorderSide(
                                color: _AppColors.border, width: 1),
                            verticalInside: BorderSide(
                                color: _AppColors.border, width: 1),
                          ),
                          children: [
                            TableRow(${totalRowStr.replaceAll(startSearch, '')}                          ],
                        ),
                      ],''';

    content = content.replaceRange(startIdx, endIdx + endSearch.length, replacement);
    file.writeAsStringSync(content);
    print('margin_report.dart updated successfully!');
  } else {
    print('Could not find margin_report.dart total row boundaries. startIdx: \$startIdx, endIdx: \$endIdx');
  }
}
