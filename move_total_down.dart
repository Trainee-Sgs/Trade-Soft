import 'dart:io';

void main() {
  final file = File('c:\\Users\\lenovo\\StudioProjects\\Trade_soft\\lib\\Reports\\margin_report.dart');
  var content = file.readAsStringSync().replaceAll('\\r\\n', '\\n');

  // Find the exact Table block for the total row
  final startStr = '                        // ── TOTAL ROW TABLE ──';
  
  final startIndex = content.indexOf(startStr);
  if (startIndex == -1) {
    print('Start string not found.');
    return;
  }
  
  int searchIndex = startIndex;
  for (int i = 0; i < 5; i++) {
    // Find the 5th occurrence of '],' after startStr which closes the table children
    searchIndex = content.indexOf('],', searchIndex + 1);
  }
  
  // The table block ends with:
  //                           ],
  //                         ),
  final blockEndStr = '                        ),\\n';
  int tableEndIndex = content.indexOf(blockEndStr, searchIndex) + blockEndStr.length;
  
  if (tableEndIndex < startIndex) {
     print('Could not find table end');
     return;
  }

  // Remove the table
  content = content.replaceRange(startIndex, tableEndIndex, '');
  
  // Now find the end of the viewListBody column
  final colEndStr = '              ),\\n            ),\\n          ),\\n        ),\\n      ],\\n    );\\n  }';
  final colEndIdx = content.indexOf(colEndStr);
  
  if (colEndIdx == -1) {
    print('Could not find column end');
    return;
  }
  
  final newSummary = '''              ),
            ),
          ),
        ),
        // ── BOTTOM SUMMARY OUTSIDE TABLE ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Color(0x0D000000),
                blurRadius: 4,
                offset: Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('SALES', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _AppColors.textLight)),
                  Text(_fmtAmt(totSales), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _AppColors.primaryLight)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('PURCHASE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _AppColors.textLight)),
                  Text(_fmtAmt(totPur), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _AppColors.red)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('MARGIN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _AppColors.textLight)),
                  Text(_fmtAmt(totMargin), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: totMargin >= 0 ? _AppColors.green : _AppColors.red)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }''';

  content = content.replaceFirst(colEndStr, newSummary);

  file.writeAsStringSync(content);
  print('Done!');
}
