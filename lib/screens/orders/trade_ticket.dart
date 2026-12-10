import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/money.dart';
import '../../utils/Shared_UI_widgets.dart';
import '../dashboard/market_data.dart';
import '../profile/app_preferences.dart';
import 'trading_account.dart';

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
  final _quantityField = GlobalKey();
  late var _side = widget.initialSide;
  var _submitting = false;
  String? _quantityError;
  TradeFailure? _orderError;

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
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final fieldContext = _quantityField.currentContext;
        if (fieldContext != null) {
          Scrollable.ensureVisible(
            fieldContext,
            duration: const Duration(milliseconds: 200),
            alignment: 0.5,
          );
        }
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
        _orderError = error;
      });
    }
  }

  void _adjustQuantity(int change) {
    final current = parseOrderQuantity(_quantity.text);
    final next =
        (current == null ? 1 : (current + change).clamp(1, maxOrderQuantity))
            .toString();
    setState(() {
      _quantity.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
      _quantityError = null;
      _orderError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(tradingProvider);
    final hideBalance = ref.watch(walletBalanceHiddenProvider);
    final ready = !account.isLoading && !account.hasError;
    final stock = widget.stock;
    final quantity = parseOrderQuantity(_quantity.text);
    final colors = context.deskColors;
    final sideColor = _side == OrderSide.buy ? colors.gain : colors.loss;

    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Order ticket')),
        body: SafeArea(
          child: ContentWidth(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: pageGutter.add(
                      const EdgeInsets.symmetric(vertical: 12),
                    ),
                    children: [
                      _LiveQuote(stock: stock),
                      const SizedBox(height: 18),
                      if (account.isLoading)
                        const Center(child: CircularProgressIndicator())
                      else if (account.hasError)
                        LoadError(
                          message:
                              'Your trading account could not be restored.',
                          retry: () => ref.invalidate(tradingProvider),
                        )
                      else ...[
                        SegmentedButton<OrderSide>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: OrderSide.buy,
                              label: Text('Buy'),
                              icon: Icon(Icons.arrow_upward_rounded),
                            ),
                            ButtonSegment(
                              value: OrderSide.sell,
                              label: Text('Sell'),
                              icon: Icon(Icons.arrow_downward_rounded),
                            ),
                          ],
                          selected: {_side},
                          style: ButtonStyle(
                            backgroundColor: WidgetStateProperty.resolveWith(
                              (states) => states.contains(WidgetState.selected)
                                  ? sideColor.withValues(alpha: .12)
                                  : null,
                            ),
                            foregroundColor: WidgetStateProperty.resolveWith(
                              (states) => states.contains(WidgetState.selected)
                                  ? sideColor
                                  : null,
                            ),
                          ),
                          onSelectionChanged: _submitting
                              ? null
                              : (selection) => setState(() {
                                  _side = selection.single;
                                  _orderError = null;
                                }),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 8,
                          children: [
                            IconButton.outlined(
                              tooltip: 'Decrease quantity',
                              onPressed:
                                  !_submitting &&
                                      quantity != null &&
                                      quantity > 1
                                  ? () => _adjustQuantity(-1)
                                  : null,
                              icon: const Icon(Icons.remove_rounded),
                            ),
                            Expanded(
                              child: TextField(
                                key: _quantityField,
                                controller: _quantity,
                                enabled: !_submitting,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                      signed: true,
                                    ),
                                textInputAction: TextInputAction.done,
                                decoration: InputDecoration(
                                  labelText: 'Quantity',
                                  suffixText: 'shares',
                                  errorText: _quantityError,
                                  errorMaxLines: 4,
                                  isDense: true,
                                ),
                                onChanged: (_) => setState(() {
                                  _quantityError = null;
                                  _orderError = null;
                                }),
                              ),
                            ),
                            IconButton.outlined(
                              tooltip: 'Increase quantity',
                              onPressed:
                                  !_submitting && quantity != maxOrderQuantity
                                  ? () => _adjustQuantity(1)
                                  : null,
                              icon: const Icon(Icons.add_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _OrderEstimate(
                          stock: stock,
                          quantity: quantity,
                          side: _side,
                          account: account.requireValue,
                          hideBalance: hideBalance,
                        ),
                      ],
                    ],
                  ),
                ),
                if (ready)
                  _OrderActionBar(
                    side: _side,
                    submitting: _submitting,
                    error: _orderError?.messageFor(hideBalance: hideBalance),
                    onSubmit: _submit,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderActionBar extends StatelessWidget {
  const _OrderActionBar({
    required this.side,
    required this.submitting,
    required this.error,
    required this.onSubmit,
  });

  final OrderSide side;
  final bool submitting;
  final String? error;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outline)),
      ),
      child: Padding(
        padding: pageGutter.add(const EdgeInsets.symmetric(vertical: 10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 7,
          children: [
            if (error case final message?)
              Semantics(
                liveRegion: true,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.loss.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Text(message, style: TextStyle(color: colors.loss)),
                  ),
                ),
              ),
            FilledButton.icon(
              onPressed: submitting ? null : onSubmit,
              style: side == OrderSide.sell
                  ? FilledButton.styleFrom(
                      backgroundColor: colors.loss,
                      foregroundColor: colors.onLoss,
                    )
                  : null,
              icon: submitting
                  ? const SizedBox.square(
                      dimension: 17,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      side == OrderSide.buy
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded,
                    ),
              label: Text(
                submitting ? 'Saving order…' : 'Place ${side.label} order',
              ),
            ),
            Text(
              'Market order · Fills at the live price',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.muted, fontSize: 12),
            ),
          ],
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
    final colors = context.deskColors;
    final changeColor = colors.forChange(quote.change);
    return DeskCard(
      child: Column(
        children: [
          Row(
            spacing: 10,
            children: [
              StockMark(stock, size: 40),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stock.symbol,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(stock.company, style: TextStyle(color: colors.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 9),
          Row(
            spacing: 8,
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
                      size: 25,
                    ),
                  ],
                ),
              ),
              Flexible(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: changeColor.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: NumberText(
                      formatPercent(quote.change, stock.previousClose),
                      color: changeColor,
                    ),
                  ),
                ),
              ),
            ],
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
    required this.hideBalance,
  });

  final Stock stock;
  final int? quantity;
  final OrderSide side;
  final TradingAccount account;
  final bool hideBalance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = this.quantity;
    final price = quantity == null
        ? null
        : ref.watch(quoteProvider(stock).select((quote) => quote.price));
    return DeskCard(
      child: Column(
        spacing: 8,
        children: [
          TradeDetail(
            label: side == OrderSide.buy ? 'Available cash' : 'Shares held',
            value: side == OrderSide.buy
                ? formatCashBalance(account.cash, hidden: hideBalance)
                : '${account.positions[stock]?.quantity ?? 0}',
          ),
          const Divider(),
          TradeDetail(
            label: 'Estimated order value',
            value: price == null || quantity == null
                ? '—'
                : formatPaise(price * quantity),
            emphasized: true,
          ),
        ],
      ),
    );
  }
}

String orderTime(BuildContext context, DateTime timestamp) {
  final localizations = MaterialLocalizations.of(context);
  final local = timestamp.toLocal();
  final time = localizations.formatTimeOfDay(
    TimeOfDay.fromDateTime(local),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return '${localizations.formatShortDate(local)} · $time';
}

class OrderReceipt extends StatelessWidget {
  const OrderReceipt({required this.order, super.key});

  final TradeOrder order;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Order receipt')),
    body: SafeArea(
      child: ContentWidth(
        child: ListView(
          padding: pageGutter.add(const EdgeInsets.symmetric(vertical: 24)),
          children: [
            Icon(
              Icons.check_circle_rounded,
              size: 58,
              color: context.deskColors.gain,
            ),
            const SizedBox(height: 16),
            Text(
              'Order filled',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 7),
            Text(
              '${order.side.label} · ${order.stock.symbol} · Market',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.deskColors.muted),
            ),
            const SizedBox(height: 24),
            DeskCard(
              child: Column(
                spacing: 13,
                children: [
                  TradeDetail(label: 'Order', value: '#${order.id}'),
                  TradeDetail(
                    label: 'Filled at',
                    value: orderTime(context, order.filledAt),
                  ),
                  TradeDetail(label: 'Quantity', value: '${order.quantity}'),
                  TradeDetail(
                    label: 'Fill price',
                    value: formatPaise(order.price),
                  ),
                  const Divider(),
                  TradeDetail(
                    label: 'Order value',
                    value: formatPaise(order.value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    ),
  );
}

class TradeDetail extends StatelessWidget {
  const TradeDetail({
    required this.label,
    required this.value,
    this.emphasized = false,
    super.key,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(
            color: emphasized
                ? context.deskColors.text
                : context.deskColors.muted,
            fontWeight: emphasized ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(child: NumberText(value, size: emphasized ? 17 : 14)),
    ],
  );
}
