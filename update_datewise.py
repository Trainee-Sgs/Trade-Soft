import re

with open('c:\\Users\\lenovo\\StudioProjects\\Trade_soft\\lib\\Reports\\datewise_sales.dart', 'r', encoding='utf-8') as f:
    content = f.read()

# Replace variables
content = content.replace("  int _currentPage = 0;\n  static const int _pageSize = 10;", "")
content = content.replace("            _currentPage = 0;\n", "")

# We need to find the start of _buildPaginationRow and _viewListBody
start_idx = content.find('  Widget _buildPaginationRow(int totalItems) {')
end_idx = content.find('  @override\n  Widget build(BuildContext context) {')

if start_idx != -1 and end_idx != -1:
    new_body = """  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final q = _query.toLowerCase().trim();

    Widget summaryItem(String label, double val, Color color) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: sw * 0.024,
              fontWeight: FontWeight.bold,
              color: _AppColors.textMid,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _fmtAmt(val),
            style: TextStyle(
              fontSize: sw * 0.028,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      );
    }

    final rawList = _report?.data ?? [];
    final list = q.isEmpty
        ? rawList
        : rawList
            .where((r) => r.date.toLowerCase().contains(q))
            .toList();

    final columnWidths = const <int, TableColumnWidth>{
      0: FixedColumnWidth(35), // S.No
      1: FixedColumnWidth(75), // Date
      2: FixedColumnWidth(65), // Taxable
      3: FixedColumnWidth(55), // CGST
      4: FixedColumnWidth(55), // SGST
      5: FixedColumnWidth(55), // IGST
      6: FixedColumnWidth(75), // Total
    };

    return Column(
      children: [
        _backBar(),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        // Search bar
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.035, sh * 0.012, sw * 0.035, sh * 0.012),
          child: Container(
            height: sh * 0.045,
            decoration: BoxDecoration(
              color: _AppColors.bg,
              borderRadius: BorderRadius.circular(sw * 0.022),
              border: Border.all(color: _AppColors.border),
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() {
                _query = v;
              }),
              style: TextStyle(
                fontSize: sw * 0.033,
                color: _AppColors.textDark,
              ),
              decoration: InputDecoration(
                hintText: 'Search date...',
                hintStyle: TextStyle(
                  color: _AppColors.textLight,
                  fontSize: sw * 0.030,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: sw * 0.042,
                  color: _AppColors.textLight,
                ),
                suffixIcon: _query.isNotEmpty
                    ? GestureDetector(
                        onTap: () => setState(() {
                          _searchCtrl.clear();
                          _query = '';
                        }),
                        child: Icon(
                          Icons.close_rounded,
                          size: sw * 0.038,
                          color: _AppColors.textLight,
                        ),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.010),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${list.length} record${list.length == 1 ? '' : 's'}',
                style: TextStyle(fontSize: sw * 0.030, color: _AppColors.textLight),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        if (_report != null)
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.016),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                summaryItem('TAXABLE', _report!.totalTaxable, _AppColors.primaryLight),
                summaryItem('CGST', _report!.totalCgst, _AppColors.red),
                summaryItem('SGST', _report!.totalSgst, _AppColors.red),
                summaryItem('IGST', _report!.totalIgst, _AppColors.green),
                summaryItem('TOTAL', _report!.total, _AppColors.primary),
              ],
            ),
          ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        Expanded(
          child: list.isEmpty
              ? Center(
                  child: Text(
                    'No records found',
                    style: TextStyle(
                      fontSize: sw * 0.034,
                      color: _AppColors.textLight,
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                              minWidth: MediaQuery.of(context).size.width - 28),
                          child: Column(
                            children: [
                              Table(
                                columnWidths: columnWidths,
                                border: TableBorder(
                                  horizontalInside: BorderSide(color: _AppColors.border, width: 1),
                                  verticalInside: BorderSide(color: _AppColors.border, width: 1),
                                ),
                                children: [
                                  TableRow(
                                    decoration: const BoxDecoration(
                                      color: _AppColors.primary,
                                    ),
                                    children: [
                                      _buildHeaderCell('S.No'),
                                      _buildHeaderCell('Date'),
                                      _buildHeaderCell('Taxable', alignRight: true),
                                      _buildHeaderCell('CGST', alignRight: true),
                                      _buildHeaderCell('SGST', alignRight: true),
                                      _buildHeaderCell('IGST', alignRight: true),
                                      _buildHeaderCell('Total', alignRight: true),
                                    ],
                                  ),
                                ],
                              ),
                              Expanded(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.vertical,
                                  physics: const BouncingScrollPhysics(),
                                  child: Table(
                                    columnWidths: columnWidths,
                                    border: TableBorder(
                                      horizontalInside: BorderSide(color: _AppColors.border, width: 1),
                                      verticalInside: BorderSide(color: _AppColors.border, width: 1),
                                    ),
                                    children: [
                                      for (int i = 0; i < list.length; i++)
                                        TableRow(
                                          decoration: BoxDecoration(
                                            color: i % 2 == 0 ? Colors.white : const Color(0xFFF8FAFC),
                                          ),
                                          children: [
                                            _buildDataCell(list[i].sno.toString()),
                                            _buildDataCell(list[i].date, isBold: true),
                                            _buildDataCell(_fmtAmt(list[i].taxable), alignRight: true),
                                            _buildDataCell(_fmtAmt(list[i].cgst), alignRight: true),
                                            _buildDataCell(_fmtAmt(list[i].sgst), alignRight: true),
                                            _buildDataCell(_fmtAmt(list[i].igst), alignRight: true),
                                            _buildDataCell(
                                              _fmtAmt(list[i].total),
                                              alignRight: true,
                                              color: _AppColors.primary,
                                              isBold: true,
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
        _buildTotalRow(),
      ],
    );
  }

"""
    new_content = content[:start_idx] + new_body + content[end_idx:]
    with open('c:\\Users\\lenovo\\StudioProjects\\Trade_soft\\lib\\Reports\\datewise_sales.dart', 'w', encoding='utf-8') as f:
        f.write(new_content)
    print("Successfully updated datewise_sales.dart")
else:
    print("Could not find start/end indices")
