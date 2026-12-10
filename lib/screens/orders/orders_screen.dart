import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/money.dart';
import '../dashboard/wallet.dart';
import '../../utils/popUp_Menus.dart';
import '../../utils/Shared_UI_widgets.dart';
import 'trade_ticket.dart';
import 'trading_account.dart';

enum _OrderFilter {
  all('All'),
  executed('Executed'),
  pending('Pending'),
  cancelled('Cancelled');

  const _OrderFilter(this.label);

  final String label;

  bool get showsFills => this == all || this == executed;
}

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  final _search = TextEditingController();
  var _filter = _OrderFilter.all;
  var _showSearch = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(tradingProvider);
    final query = _search.text.trim().toLowerCase();
    final searchTerms = query.split(RegExp(r'\s+'));
    final grouped = <DateTime, List<TradeOrder>>{};
    if (_filter.showsFills) {
      for (final order in account.value?.orders ?? const <TradeOrder>[]) {
        final stockAndSide =
            '${order.stock.symbol} ${order.stock.company} ${order.side.label}'
                .toLowerCase();
        final orderId = order.id.toString();
        if (searchTerms.every(
          (term) =>
              stockAndSide.contains(term) ||
              term == orderId ||
              term == '#$orderId',
        )) {
          final day = DateUtils.dateOnly(order.filledAt.toLocal());
          (grouped[day] ??= []).add(order);
        }
      }
    }
    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    return CustomScrollView(
      key: const PageStorageKey('orders'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: pageGutter.add(const EdgeInsets.only(top: 16)),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageHeading(
                  'Orders',
                  action: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: _showSearch
                            ? 'Close order search'
                            : 'Search orders',
                        icon: Icon(
                          _showSearch
                              ? Icons.close_rounded
                              : Icons.search_rounded,
                        ),
                        onPressed: () => setState(() {
                          _showSearch = !_showSearch;
                          if (!_showSearch) _search.clear();
                        }),
                      ),
                      DeskOptionsMenu<String>(
                        tooltip: 'Order options',
                        onSelected: (_) => showWallet(context),
                        options: const [
                          DeskMenuOption(
                            'wallet',
                            label: 'Wallet',
                            icon: Icons.account_balance_wallet_outlined,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (_showSearch) ...[
                  const SizedBox(height: 5),
                  DeskSearchField(
                    controller: _search,
                    label: 'Search orders',
                    autofocus: true,
                    onChanged: (_) => setState(() {}),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  children: [
                    for (final filter in _OrderFilter.values)
                      DeskSelectionChip(
                        label: filter.label,
                        selected: _filter == filter,
                        onSelected: () => setState(() => _filter = filter),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (account.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (account.hasError)
                  LoadError(
                    message: 'Your order history could not be restored.',
                    retry: () => ref.invalidate(tradingProvider),
                  )
                else if (dates.isEmpty)
                  EmptyPanel(
                    icon: Icons.history_rounded,
                    title: query.isNotEmpty
                        ? 'No matching orders'
                        : _filter == _OrderFilter.all
                        ? 'No orders yet'
                        : 'No ${_filter.label.toLowerCase()} orders',
                    message: query.isNotEmpty
                        ? 'Search by stock, company, order side, or order ID.'
                        : _filter.showsFills
                        ? 'Filled buys and sells will appear here.'
                        : 'Simulated market orders fill immediately.',
                    action: query.isNotEmpty
                        ? OutlinedButton(
                            onPressed: () => setState(_search.clear),
                            child: const Text('Clear search'),
                          )
                        : null,
                  ),
              ],
            ),
          ),
        ),
        if (!account.isLoading && !account.hasError)
          for (final date in dates)
            SliverPadding(
              padding: pageGutter.add(const EdgeInsets.only(bottom: 12)),
              sliver: _OrderDay(date: date, orders: grouped[date]!),
            ),
      ],
    );
  }
}

class _OrderDay extends StatelessWidget {
  const _OrderDay({required this.date, required this.orders});

  final DateTime date;
  final List<TradeOrder> orders;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final prefix = DateUtils.isSameDay(now, date)
        ? 'Today, '
        : DateUtils.isSameDay(yesterday, date)
        ? 'Yesterday, '
        : '';
    final colors = context.deskColors;
    final label = MaterialLocalizations.of(context).formatMediumDate(date);
    return DecoratedSliver(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outline),
        borderRadius: BorderRadius.circular(14),
      ),
      sliver: SliverPadding(
        padding: const EdgeInsets.all(1),
        sliver: SliverMainAxisGroup(
          slivers: [
            SliverToBoxAdapter(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.elevated,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(13),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  child: Text(
                    '$prefix$label',
                    style: TextStyle(
                      color: colors.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            SliverList.builder(
              itemCount: orders.length,
              itemBuilder: (_, index) => _OrderRow(
                key: ValueKey(orders[index].id),
                order: orders[index],
                last: index == orders.length - 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.order, required this.last, super.key});

  final TradeOrder order;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    final buy = order.side == OrderSide.buy;
    final accent = buy ? colors.gain : colors.loss;
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(order.filledAt.toLocal()),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return Column(
      children: [
        Material(
          color: colors.surface,
          borderRadius: BorderRadius.vertical(
            bottom: last ? const Radius.circular(13) : Radius.zero,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => OrderReceipt(order: order)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              child: Row(
                spacing: 9,
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: accent.withValues(alpha: .13),
                    foregroundColor: accent,
                    child: Text(
                      buy ? 'B' : 'S',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 3,
                      children: [
                        Text(
                          order.stock.symbol,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${order.side.label} · ${order.quantity} ${order.quantity == 1 ? 'share' : 'shares'}',
                          style: TextStyle(color: colors.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 3,
                    children: [
                      Text(
                        time,
                        style: TextStyle(color: colors.muted, fontSize: 10),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.gain.withValues(alpha: .13),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Text(
                            'EXECUTED',
                            style: TextStyle(
                              color: colors.gain,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      NumberText(formatPaise(order.price), size: 13),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!last) const Divider(),
      ],
    );
  }
}
