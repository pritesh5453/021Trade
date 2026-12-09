import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../../trading/presentation/trade_ticket.dart';
import '../application/market_providers.dart';
import '../domain/stock.dart';
import 'quote_row.dart';

class MarketScreen extends ConsumerWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => CustomScrollView(
    key: const PageStorageKey('market'),
    slivers: [
      SliverPadding(
        padding: pageGutter,
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeading(
                'Market',
                '10 NSE equities · INR',
                action: IconButton.outlined(
                  tooltip: 'Feed settings',
                  onPressed: () => _showFeedSettings(context, ref),
                  icon: const Icon(Icons.tune_rounded),
                ),
              ),
              const _MarketBreadth(),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Live quotes',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const _FeedRate(),
                ],
              ),
              const SizedBox(height: 8),
              const QuoteColumns(),
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: pageGutter.add(const EdgeInsets.only(bottom: 16)),
        sliver: SliverList.separated(
          itemCount: Stock.values.length,
          separatorBuilder: (context, index) => const Divider(),
          itemBuilder: (context, index) {
            final stock = Stock.values[index];
            return QuoteRow(
              key: ValueKey(stock),
              stock: stock,
              onTap: () => openTradeTicket(context, stock),
            );
          },
        ),
      ),
    ],
  );

  Future<void> _showFeedSettings(BuildContext context, WidgetRef ref) {
    final current = ref.read(tickRateProvider);
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Text(
                  'Feed speed',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              for (final rate in TickRate.values)
                ListTile(
                  title: Text(rate.label),
                  subtitle: Text(rate.description),
                  trailing: current == rate
                      ? const Icon(Icons.check_circle, color: DeskColors.gain)
                      : const Icon(Icons.radio_button_unchecked),
                  onTap: () {
                    ref.read(tickRateProvider.notifier).setRate(rate);
                    Navigator.pop(sheetContext);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedRate extends ConsumerWidget {
  const _FeedRate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rate = ref.watch(tickRateProvider);
    return Row(
      children: [
        const Icon(Icons.circle, size: 7, color: DeskColors.gain),
        const SizedBox(width: 6),
        Text(
          rate.status,
          style: const TextStyle(color: DeskColors.muted, fontSize: 12),
        ),
      ],
    );
  }
}

class _MarketBreadth extends ConsumerWidget {
  const _MarketBreadth();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (up, down) = ref.watch(
      marketProvider.select((quotes) {
        var up = 0;
        var down = 0;
        for (final quote in quotes.values) {
          if (quote.change > 0) up++;
          if (quote.change < 0) down++;
        }
        return (up, down);
      }),
    );
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFF315260)),
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF17352F), Color(0xFF182942), DeskColors.surface],
        ),
      ),
      padding: const EdgeInsets.all(17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SESSION BREADTH',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _BreadthStat(
                  '$up',
                  'Advancing',
                  Icons.north_east_rounded,
                  DeskColors.gain,
                ),
              ),
              Expanded(
                child: _BreadthStat(
                  '$down',
                  'Declining',
                  Icons.south_east_rounded,
                  DeskColors.loss,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            spacing: 4,
            children: [
              for (var i = 0; i < Stock.values.length; i++)
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: i < up
                          ? DeskColors.gain
                          : i >= Stock.values.length - down
                          ? DeskColors.loss
                          : DeskColors.outline,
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

class _BreadthStat extends StatelessWidget {
  const _BreadthStat(this.value, this.label, this.icon, this.color);

  final String value;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: color, size: 19),
      const SizedBox(width: 6),
      Text(
        value,
        style: TextStyle(
          color: color,
          fontSize: 23,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Text(label, style: const TextStyle(color: DeskColors.muted)),
      ),
    ],
  );
}
