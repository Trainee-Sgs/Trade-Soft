import 'dart:io';

void main() {
  final ext1 = File('extracted1.txt').readAsStringSync();
  final ext2 = File('extracted2.txt').readAsStringSync();

  // The view_file output looks like:
  // "The following code has been modified...
  // 1: import 'dart:convert';
  // ...
  // 800: ...
  // The above content does NOT show..."
  
  List<String> getLines(String content) {
    final rawLines = content.split('\\n');
    final Map<int, String> cleanMap = {};
    for (var line in rawLines) {
      final match = RegExp(r'^(\\d+):\\s(.*)').firstMatch(line);
      if (match != null) {
        final lineNum = int.parse(match.group(1)!);
        final lineContent = match.group(2)!;
        cleanMap[lineNum] = lineContent;
      }
    }
    return cleanMap.entries.map((e) => '\${e.key}:\${e.value}').toList();
  }
  
  final rawLines1 = ext1.split('\\n');
  final rawLines2 = ext2.split('\\n');
  
  Map<int, String> finalLines = {};
  
  void processRawLines(List<String> lines) {
    for (var line in lines) {
      final match = RegExp(r'^(\\d+): (.*)').firstMatch(line);
      if (match != null) {
        final lineNum = int.parse(match.group(1)!);
        final lineContent = match.group(2)!;
        finalLines[lineNum] = lineContent;
      } else {
        // Some empty lines might be `1:` instead of `1: `
        final match2 = RegExp(r'^(\\d+):$').firstMatch(line);
        if (match2 != null) {
            final lineNum = int.parse(match2.group(1)!);
            finalLines[lineNum] = '';
        }
      }
    }
  }

  processRawLines(rawLines1);
  processRawLines(rawLines2);
  
  // Now sort the keys and join
  final sortedKeys = finalLines.keys.toList()..sort();
  String result = '';
  for (var k in sortedKeys) {
    result += '${finalLines[k]!}\\n';
  }

  File('lib/Reports/customer_category_wise_sales.dart').writeAsStringSync(result);
  print('Reconstructed original file to lib/Reports/customer_category_wise_sales.dart! Total lines: \${sortedKeys.length}');
}
