import 'dart:io';

void main() {
  final file = File('c:\\Users\\lenovo\\StudioProjects\\Trade_soft\\lib\\Reports\\customer_category_wise_sales.dart');
  var content = file.readAsStringSync();
  
  // We accidentally inserted a build method near line 244. Let's remove it.
  final badBuildStart = content.indexOf('  // ── Build ──────────────────────────────────────────────────────────────────\\n\\n  @override\\n  Widget build(BuildContext context) {\\n    return Scaffold(\\n      backgroundColor: _AppColors.bg,\\n      resizeToAvoidBottomInset: true,\\n      body: SafeArea(\\n        child: _showList ? _buildListView() : _filterFormBody(),\\n      ),\\n    );\\n  }');
  if (badBuildStart != -1) {
    final badBuildEnd = content.indexOf('  // ── Helpers', badBuildStart);
    if (badBuildEnd != -1) {
      content = content.substring(0, badBuildStart) + content.substring(badBuildEnd);
    }
  }

  // At the end of the file, we have:
  /*
        top: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: Alignment.topLeft,
            children: [
              ...previousChildren,
              if (currentChild != null) currentChild,
            ],
          ),
          child: _showList ? _viewListBody() : _filterFormBody(),
        ),
      ),
    );
  }
}
  */

  // We need to make sure the end of the file is exactly correct. Let's find ` AnimatedSwitcher(`
  final switcherStart = content.lastIndexOf('AnimatedSwitcher(');
  if (switcherStart != -1) {
    // We will replace everything from ` AnimatedSwitcher(` to the end of the file.
    final correctEnd = '''AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: Alignment.topLeft,
            children: [
              ...previousChildren,
              if (currentChild != null) currentChild,
            ],
          ),
          child: _showList ? _viewListBody() : _filterFormBody(),
        ),
      ),
    );
  }
}''';
    
    // Also we need to make sure the build method signature is there before `AnimatedSwitcher`.
    final correctBuildMethod = '''  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        top: false,
        child: $correctEnd''';

    // Remove anything from the end of `_viewListBody` to EOF
    final viewListBodyEnd = content.lastIndexOf('    );\\n  }\\n');
    if (viewListBodyEnd != -1) {
       content = '${content.substring(0, viewListBodyEnd + 10)}\\n$correctBuildMethod';
    }
  }

  file.writeAsStringSync(content);
  print('Fixed layout!');
}
