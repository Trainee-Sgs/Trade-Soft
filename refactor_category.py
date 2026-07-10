import re

def main():
    file_path = "lib/Reports/customer_category_wise_sales.dart"
    
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()
        
    start_str = "  Widget _viewListBody() {"
    end_str = "  // ── Build ──────────────────────────────────────────────────────────────────"
    
    start_idx = content.find(start_str)
    end_idx = content.find(end_str)
    
    if start_idx == -1 or end_idx == -1:
        print("Could not find boundaries")
        return
        
    new_body = """  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final q  = _query.toLowerCase().trim();

    final rawList = _report?.data ?? [];
    final list    = q.isEmpty
        ? rawList
        : rawList
        .where((r) => r.pname.toLowerCase().contains(q))
        .toList();

    // Summary helper
    Widget summaryItem(String label, double val, Color color) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: sw * 0.024,
                fontWeight: FontWeight.bold,
                color: _AppColors.textMid)),
        const SizedBox(height: 2),
        Text(_fmtAmt(val),
            style: TextStyle(
                fontSize: sw * 0.028,
                fontWeight: FontWeight.w800,
                color: color)),
      ],
    );

    return Column(
      key: const ValueKey('viewList'),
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
              onChanged: (v) =>
                  setState(() { _query = v; _currentPage = 0; }),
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
                      _query       = '';
                      _currentPage = 0;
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
            Text('${list.length} record${list.length == 1 ? "" : "s"}',
                style: TextStyle(
                    fontSize: sw * 0.030,
                    color: _AppColors.textLight)),
          ]),
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        // Table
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
                        minWidth:
                        MediaQuery.of(context).size.width - 28),
                    child: Column(
                      children: [
                        Table(
                          columnWidths: const {
                            0: FixedColumnWidth(36),  // SNO
                            1: FixedColumnWidth(120), // PRODUCT NAME
                            2: FixedColumnWidth(50),  // QTY
                            3: FixedColumnWidth(65),  // PRICE
                            4: FixedColumnWidth(72),  // TAXABLE
                            5: FixedColumnWidth(60),  // CGST
                            6: FixedColumnWidth(60),  // SGST
                            7: FixedColumnWidth(60),  // IGST
                            8: FixedColumnWidth(72),  // TOTAL
                          },
                          border: TableBorder(
                            horizontalInside: BorderSide(
                                color: _AppColors.border, width: 1),
                            verticalInside: BorderSide(
                                color: _AppColors.border, width: 1),
                          ),
                          children: [
                            // ── HEADER ──────────────────────────────────
                            TableRow(
                              decoration: const BoxDecoration(
                                  color: _AppColors.primary),
                              children: [
                                _buildHeaderCell('SNO'),
                                _buildHeaderCell('PRODUCT\\nNAME'),
                                _buildHeaderCell('QTY',
                                    alignRight: true),
                                _buildHeaderCell('PRICE',
                                    alignRight: true),
                                _buildHeaderCell('TAXABLE',
                                    alignRight: true),
                                _buildHeaderCell('CGST',
                                    alignRight: true),
                                _buildHeaderCell('SGST',
                                    alignRight: true),
                                _buildHeaderCell('IGST',
                                    alignRight: true),
                                _buildHeaderCell('TOTAL',
                                    alignRight: true),
                              ],
                            ),
                          ],
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.vertical,
                            physics: const BouncingScrollPhysics(),
                            child: Table(
                              columnWidths: const {
                                0: FixedColumnWidth(36),  // SNO
                                1: FixedColumnWidth(120), // PRODUCT NAME
                                2: FixedColumnWidth(50),  // QTY
                                3: FixedColumnWidth(65),  // PRICE
                                4: FixedColumnWidth(72),  // TAXABLE
                                5: FixedColumnWidth(60),  // CGST
                                6: FixedColumnWidth(60),  // SGST
                                7: FixedColumnWidth(60),  // IGST
                                8: FixedColumnWidth(72),  // TOTAL
                              },
                              border: TableBorder(
                                horizontalInside: BorderSide(
                                    color: _AppColors.border, width: 1),
                                verticalInside: BorderSide(
                                    color: _AppColors.border, width: 1),
                              ),
                              children: [
                                // ── DATA ROWS ────────────────────────────────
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
                                      // Product name — multi-line support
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
                                          _fmtAmt(list[i].price),
                                          alignRight: true),
                                      _buildDataCell(
                                          _fmtAmt(list[i].taxable),
                                          alignRight: true,
                                          color: _AppColors.primaryLight),
                                      _buildDataCell(
                                          _fmtAmt(list[i].cgst),
                                          alignRight: true),
                                      _buildDataCell(
                                          _fmtAmt(list[i].sgst),
                                          alignRight: true),
                                      _buildDataCell(
                                          _fmtAmt(list[i].igst),
                                          alignRight: true),
                                      _buildDataCell(
                                        _fmtAmt(list[i].total),
                                        alignRight: true,
                                        isBold: true,
                                        color: _AppColors.primary,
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
        
        // ── BOTTOM SUMMARY OUTSIDE TABLE ──
        if (_report != null)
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
                    const Text('TAXABLE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _AppColors.textLight)),
                    Text(_fmtAmt(_report!.totalTaxable), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _AppColors.primaryLight)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('CGST', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _AppColors.textLight)),
                    Text(_fmtAmt(_report!.totalCgst), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _AppColors.red)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('SGST', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _AppColors.textLight)),
                    Text(_fmtAmt(_report!.totalSgst), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _AppColors.red)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('IGST', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _AppColors.textLight)),
                    Text(_fmtAmt(_report!.totalIgst), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _AppColors.green)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('TOTAL', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _AppColors.textLight)),
                    Text(_fmtAmt(_report!.total), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _AppColors.primary)),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
\n\n"""

    final result = content[:start_idx] + new_body + content[end_idx:]
    
    with open(file_path, 'w', encoding='utf-8') as f:
        f.write(result)
        
    print("Done rewriting customer_category_wise_sales.dart")

if __name__ == "__main__":
    main()
