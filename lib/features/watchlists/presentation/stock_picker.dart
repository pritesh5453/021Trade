import 'package:flutter/material.dart';

import '../../../core/desk_widgets.dart';
import '../../market/domain/stock.dart';

Future<Set<Stock>?> pickStocks(
  BuildContext context, {
  required Iterable<Stock> existing,
}) => showModalBottomSheet<Set<Stock>>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => FractionallySizedBox(
    heightFactor: .83,
    child: _StockPicker(existing: existing.toSet()),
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

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: pageGutter,
          child: Text(
            'Add stocks',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: Stock.values.length,
            itemBuilder: (context, index) {
              final stock = Stock.values[index];
              final exists = widget.existing.contains(stock);
              return CheckboxListTile(
                secondary: StockMark(stock),
                title: Text(stock.symbol),
                subtitle: Text(exists ? 'Already added' : stock.company),
                value: exists || _selected.contains(stock),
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
