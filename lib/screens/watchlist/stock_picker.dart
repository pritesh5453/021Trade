import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../utils/Shared_UI_widgets.dart';
import '../dashboard/market_data.dart';

Future<Set<Stock>?> pickStocks(
  BuildContext context, {
  required Iterable<Stock> existing,
}) => showModalBottomSheet<Set<Stock>>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: FractionallySizedBox(
      heightFactor: .87,
      child: _StockPicker(existing: existing.toSet()),
    ),
  ),
);

class _StockPicker extends StatefulWidget {
  const _StockPicker({required this.existing});

  final Set<Stock> existing;

  @override
  State<_StockPicker> createState() => _StockPickerState();
}

class _StockPickerState extends State<_StockPicker> {
  final _selected = <Stock>{};
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    final query = _search.text.trim().toLowerCase();
    final stocks = Stock.values
        .where((stock) => stock.matchesQuery(query))
        .toList();
    return SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: pageGutter,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Add stocks',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Close stock picker',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: pageGutter.add(const EdgeInsets.only(top: 4, bottom: 10)),
            child: DeskSearchField(
              controller: _search,
              label: 'Search symbol or company',
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: stocks.isEmpty
                ? const SingleChildScrollView(
                    padding: pageGutter,
                    child: EmptyPanel(
                      icon: Icons.search_off_rounded,
                      title: 'No matching stocks',
                      message: 'Try another symbol or company name.',
                    ),
                  )
                : ListView.separated(
                    padding: pageGutter,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: stocks.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 3),
                    itemBuilder: (context, index) {
                      final stock = stocks[index];
                      final exists = widget.existing.contains(stock);
                      final selected = _selected.contains(stock);
                      return CheckboxListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        selected: selected,
                        selectedTileColor: colors.blue.withValues(alpha: .09),
                        activeColor: colors.blue,
                        secondary: StockMark(stock),
                        title: Text(
                          stock.symbol,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          exists
                              ? 'Already added · ${stock.company}'
                              : stock.company,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        value: exists || selected,
                        onChanged: exists
                            ? null
                            : (checked) {
                                setState(() {
                                  if (checked == true) {
                                    _selected.add(stock);
                                  } else {
                                    _selected.remove(stock);
                                  }
                                });
                              },
                      );
                    },
                  ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
            child: FilledButton(
              onPressed: _selected.isEmpty
                  ? null
                  : () {
                      Navigator.pop(context, _selected);
                    },
              child: Text(
                _selected.isEmpty
                    ? 'Select stocks'
                    : 'Add selected (${_selected.length})',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
