import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../../../core/money.dart';
import '../../market/application/market_providers.dart';
import '../../market/domain/stock.dart';
import '../application/trading_controller.dart';
import '../domain/trading_account.dart';
import 'order_receipt.dart';

Future<void> openTradeTicket(
  BuildContext context,
  Stock stock, {
  OrderSide side = OrderSide.buy,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) => TradeTicket(stock: stock, initialSide: side),
  ),
);

class TradeTicket extends ConsumerStatefulWidget {
  const TradeTicket({
    required this.stock,
    this.initialSide = OrderSide.buy,
    super.key,
  });

  final Stock stock;
  final OrderSide initialSide;

  @override
  ConsumerState<TradeTicket> createState() => _TradeTicketState();
}

class _TradeTicketState extends ConsumerState<TradeTicket> {
  final _quantity = TextEditingController(text: '1');
  late var _side = widget.initialSide;
  var _submitting = false;
  String? _quantityError;
  String? _orderError;

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final quantity = parseOrderQuantity(_quantity.text);
    if (quantity == null) {
      setState(() {
        _quantityError = 'Enter a whole quantity between 1 and 10,00,000.';
        _orderError = null;
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _quantityError = null;
      _orderError = null;
    });
    try {
      final order = await ref
          .read(tradingProvider.notifier)
          .submit(stock: widget.stock, side: _side, quantity: quantity);
      if (!mounted) return;
      Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute(builder: (_) => OrderReceipt(order: order)),
      );
    } on TradeFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _orderError = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(tradingProvider);
    final stock = widget.stock;
    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Order ticket')),
        body: SafeArea(
          child: ContentWidth(
            child: ListView(
              padding: pageGutter.add(const EdgeInsets.only(bottom: 24)),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    children: [
                      StockMark(stock, size: 47),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stock.symbol,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(
                              stock.company,
                              style: TextStyle(color: context.deskColors.muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                _LiveQuote(stock: stock),
                const SizedBox(height: 20),
                if (account.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (account.hasError)
                  LoadError(
                    message: 'Your trading account could not be restored.',
                    retry: () => ref.invalidate(tradingProvider),
                  )
                else ...[
                  SegmentedButton<OrderSide>(
                    segments: const [
                      ButtonSegment(
                        value: OrderSide.buy,
                        label: Text('Buy'),
                        icon: Icon(Icons.add_rounded),
                      ),
                      ButtonSegment(
                        value: OrderSide.sell,
                        label: Text('Sell'),
                        icon: Icon(Icons.remove_rounded),
                      ),
                    ],
                    selected: {_side},
                    onSelectionChanged: _submitting
                        ? null
                        : (selection) {
                            setState(() {
                              _side = selection.single;
                              _orderError = null;
                            });
                          },
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _quantity,
                    enabled: !_submitting,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: 'Quantity',
                      suffixText: 'shares',
                      errorText: _quantityError,
                    ),
                    onChanged: (_) => setState(() {
                      _quantityError = null;
                      _orderError = null;
                    }),
                  ),
                  const SizedBox(height: 14),
                  _OrderEstimate(
                    stock: stock,
                    quantity: parseOrderQuantity(_quantity.text),
                    side: _side,
                    account: account.requireValue,
                  ),
                  if (_orderError != null) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _orderError!,
                        style: TextStyle(color: context.deskColors.loss),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: _submitting ? null : _submit,
                    style: _side == OrderSide.sell
                        ? FilledButton.styleFrom(
                            backgroundColor: context.deskColors.loss,
                            foregroundColor: context.deskColors.onLoss,
                          )
                        : null,
                    icon: _submitting
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            _side == OrderSide.buy
                                ? Icons.arrow_upward_rounded
                                : Icons.arrow_downward_rounded,
                          ),
                    label: Text(
                      _submitting
                          ? 'Saving order…'
                          : 'Place ${_side.label} order',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Market orders fill at the live price when submitted.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: context.deskColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveQuote extends ConsumerWidget {
  const _LiveQuote({required this.stock});

  final Stock stock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quote = ref.watch(quoteProvider(stock));
    return DeskCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'LIVE LTP',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 4),
                NumberText(
                  formatPaise(quote.price),
                  alignment: Alignment.centerLeft,
                  size: 26,
                ),
              ],
            ),
          ),
          NumberText(
            formatPercent(quote.change, stock.previousClose),
            color: context.deskColors.forChange(quote.change),
          ),
        ],
      ),
    );
  }
}

class _OrderEstimate extends ConsumerWidget {
  const _OrderEstimate({
    required this.stock,
    required this.quantity,
    required this.side,
    required this.account,
  });

  final Stock stock;
  final int? quantity;
  final OrderSide side;
  final TradingAccount account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = this.quantity;
    final price = quantity == null
        ? null
        : ref.watch(quoteProvider(stock).select((quote) => quote.price));
    return DeskCard(
      child: Column(
        children: [
          TradeDetail(
            label: 'Estimated order value',
            value: price == null || quantity == null
                ? '—'
                : formatPaise(price * quantity),
          ),
          const SizedBox(height: 10),
          TradeDetail(
            label: side == OrderSide.buy ? 'Available cash' : 'Shares held',
            value: side == OrderSide.buy
                ? formatPaise(account.cash)
                : '${account.positions[stock]?.quantity ?? 0}',
          ),
        ],
      ),
    );
  }
}
