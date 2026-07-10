import re

with open('c:\\Users\\lenovo\\StudioProjects\\Trade_soft\\lib\\Reports\\margin_report.dart', 'r', encoding='utf-8') as f:
    content = f.read()

# We need to find the start of _viewListBody
start_idx = content.find('  Widget _viewListBody() {')

# The end of _viewListBody is just before '// ── Build ──'
end_idx = content.find('  // ── Build ──────────────────────────────────────────────────────────────────')

if start_idx != -1 and end_idx != -1:
    new_body = """  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final q  = _query.toLowerCase().trim();

    final rawList = _report?.data ?? [];
    final list = q.isEmpty
        ? rawList
        : rawList
        .where((r) => r.pname.toLowerCase().contains(q))
        .toList();

    // ── TOTAL ROW values ──
    final double totSales  = _report?.totalSales  ?? 0;
    final double totPur    = _report?.totalPur    ?? 0;
    final double totMargin = _report?.totalMargin ?? 0;

    final columnWidths = const <int, TableColumnWidth>{
      0: FixedColumnWidth(38),  // SNO
      1: FixedColumnWidth(130), // NAME
      2: FixedColumnWidth(55),  // SALES QTY
      3: FixedColumnWidth(65),  // SALES PRICE
      4: FixedColumnWidth(72),  // SALES AMT
      5: FixedColumnWidth(72),  // PUR PRICE
      6: FixedColumnWidth(72),  // PUR AMT
      7: FixedColumnWidth(72),  // MARGIN
    };

    return Column(
      children: [
        // Back bar
        _backBar(),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        // Search bar
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(
              sw * 0.035, sh * 0.012, sw * 0.035, sh * 0.012),
          child: Container(
            height: sh * 0.045,
            decoration: BoxDecoration(
              color: _AppColors.bg,
              borderRadius: BorderRadius.circular(sw * 0.022),
              border: Border.all(color: _AppColors.border),
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() { _query = v; }),
              style: TextStyle(
                  fontSize: sw * 0.033, color: _AppColors.textDark),
              decoration: InputDecoration(
                hintText: 'Search product name...',
                hintStyle: TextStyle(
                    color: _AppColors.textLight, fontSize: sw * 0.030),
                prefixIcon: Icon(Icons.search_rounded,
                    size: sw * 0.042, color: _AppColors.textLight),
                suffixIcon: _query.isNotEmpty
                    ? GestureDetector(
                    onTap: () => setState(() {
                      _searchCtrl.clear();
                      _query = '';
                    }),
                    child: Icon(Icons.close_rounded,
                        size: sw * 0.038,
                        color: _AppColors.textLight))
                    : null,
                border: InputBorder.none,
                contentPadding:
                const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),

        // Record count
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(
              sw * 0.040, 0, sw * 0.040, sh * 0.010),
          child: Row(children: [
            Text('${list.length} record${list.length == 1 ? '' : 's'}',
                style: TextStyle(
                    fontSize: sw * 0.030,
                    color: _AppColors.textLight)),
          ]),
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        // Table Area
        Expanded(
          child: list.isEmpty
              ? Center(
            child: Text('No records found',
                style: TextStyle(
                    fontSize: sw * 0.034,
                    color: _AppColors.textLight)),
          )
              : Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _AppColors.border),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2))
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
                        // ── HEADER TABLE ──
                        Table(
                          columnWidths: columnWidths,
                          border: TableBorder(
                            horizontalInside: BorderSide(
                                color: _AppColors.border, width: 1),
                            verticalInside: BorderSide(
                                color: _AppColors.border, width: 1),
                          ),
                          children: [
                            TableRow(
                              decoration: const BoxDecoration(
                                  color: _AppColors.primary),
                              children: [
                                _buildHeaderCell('SNO'),
                                _buildHeaderCell('NAME'),
                                _buildHeaderCell('SALES\\nQTY',
                                    alignRight: true),
                                _buildHeaderCell('SALES\\nPRICE',
                                    alignRight: true),
                                _buildHeaderCell('SALES\\nAMT',
                                    alignRight: true),
                                _buildHeaderCell('PURCHASE\\nPRICE',
                                    alignRight: true),
                                _buildHeaderCell('PURCHASE\\nAMT',
                                    alignRight: true),
                                _buildHeaderCell('MARGIN',
                                    alignRight: true),
                              ],
                            ),
                          ],
                        ),
                        // ── DATA & TOTAL TABLE ──
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.vertical,
                            physics: const BouncingScrollPhysics(),
                            child: Table(
                              columnWidths: columnWidths,
                              border: TableBorder(
                                horizontalInside: BorderSide(
                                    color: _AppColors.border, width: 1),
                                verticalInside: BorderSide(
                                    color: _AppColors.border, width: 1),
                              ),
                              children: [
                                for (int i = 0; i < list.length; i++)
                                  TableRow(
                                    decoration: BoxDecoration(
                                      color: i % 2 == 0
                                          ? Colors.white
                                          : const Color(0xFFF8FAFC),
                                    ),
                                    children: [
                                      _buildDataCell(
                                          list[i].sno.toString()),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 9, horizontal: 4),
                                        child: Text(
                                          list[i].pname,
                                          style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: _AppColors.textDark),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      _buildDataCell(
                                        list[i].qty.toStringAsFixed(
                                            list[i].qty % 1 == 0 ? 0 : 2),
                                        alignRight: true,
                                      ),
                                      _buildDataCell(
                                          _fmtAmt(list[i].sprice),
                                          alignRight: true),
                                      _buildDataCell(
                                          _fmtAmt(list[i].sum),
                                          alignRight: true,
                                          color: _AppColors.primaryLight),
                                      _buildDataCell(
                                          _fmtAmt(list[i].pprice),
                                          alignRight: true),
                                      _buildDataCell(
                                          _fmtAmt(list[i].psum),
                                          alignRight: true,
                                          color: _AppColors.red),
                                      _buildDataCell(
                                        _fmtAmt(list[i].margin),
                                        alignRight: true,
                                        isBold: true,
                                        color: list[i].margin >= 0
                                            ? _AppColors.green
                                            : _AppColors.red,
                                      ),
                                    ],
                                  ),
                                // ── TOTAL ROW ──
                                TableRow(
                                  decoration: const BoxDecoration(
                                      color: Color(0xFFDDE3EE)),
                                  children: [
                                    const SizedBox(),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 9, horizontal: 4),
                                      child: const Text(
                                        'TOTAL',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: _AppColors.primary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(),
                                    const SizedBox(),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 9, horizontal: 4),
                                      child: Text(
                                        _fmtAmt(totSales),
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: _AppColors.primaryLight,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 9, horizontal: 4),
                                      child: Text(
                                        _fmtAmt(totPur),
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: _AppColors.red,
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 9, horizontal: 4),
                                      child: Text(
                                        _fmtAmt(totMargin),
                                        textAlign: TextAlign.right,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: totMargin >= 0
                                              ? _AppColors.green
                                              : _AppColors.red,
                                        ),
                                      ),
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
      ],
    );
  }

"""
    new_content = content[:start_idx] + new_body + content[end_idx:]
    with open('c:\\Users\\lenovo\\StudioProjects\\Trade_soft\\lib\\Reports\\margin_report.dart', 'w', encoding='utf-8') as f:
        f.write(new_content)
    print("Successfully updated margin_report.dart")
else:
    print("Could not find start/end indices")
