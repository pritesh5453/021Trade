import 'dart:math' as math;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme.dart';
import '../../core/money.dart';
import '../../utils/popUp_Menus.dart';
import '../../utils/Shared_UI_widgets.dart';
import '../../utils/stock_details.dart';
import '../../utils/trend_sparkline.dart';
import '../orders/trade_ticket.dart';
import '../orders/trading_account.dart';
import 'market_data.dart';

enum _MarketFilter {
  all('All stocks'),
  gainers('Gainers'),
  losers('Losers');

  const _MarketFilter(this.label);

  final String label;
}

class MarketScreen extends ConsumerStatefulWidget {
  const MarketScreen({this.startWithSearch = false, super.key});

  final bool startWithSearch;

  @override
  ConsumerState<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends ConsumerState<MarketScreen> {
  final _search = TextEditingController();
  var _filter = _MarketFilter.all;
  late var _searchOpen = widget.startWithSearch;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searchOpen = !_searchOpen;
      if (!_searchOpen) _search.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    final visibleStocks = _filter == _MarketFilter.all
        ? Stock.values
        : ref.watch(
            stocksByDirectionProvider(_filter == _MarketFilter.gainers),
          );
    final query = _search.text.trim().toLowerCase();
    final stocks = query.isEmpty
        ? visibleStocks
        : visibleStocks.where((stock) => stock.matchesQuery(query)).toList();

    return CustomScrollView(
      key: const PageStorageKey('market'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: pageGutter,
          sliver: SliverToBoxAdapter(
            child: PageHeading(
              'Market',
              subtitle: 'NSE equities · INR',
              padding: const EdgeInsets.only(top: 18, bottom: 19),
              action: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  const _FeedRate(),
                  IconButton.outlined(
                    tooltip: 'Feed settings',
                    visualDensity: VisualDensity.compact,
                    onPressed: _showFeedSettings,
                    icon: const Icon(Icons.tune_rounded, size: 19),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: MarketSnapshot()),
        SliverPadding(
          padding: pageGutter,
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 19),
                Row(
                  spacing: 9,
                  children: [
                    Expanded(
                      child: Text(
                        'Live quotes',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    Text(
                      '${stocks.length} ${stocks.length == 1 ? 'stock' : 'stocks'}',
                      style: TextStyle(color: colors.muted, fontSize: 12),
                    ),
                    IconButton(
                      tooltip: _searchOpen ? 'Close search' : 'Search stocks',
                      onPressed: _toggleSearch,
                      icon: Icon(
                        _searchOpen
                            ? Icons.close_rounded
                            : Icons.search_rounded,
                        color: colors.blue,
                      ),
                    ),
                  ],
                ),
                if (_searchOpen) ...[
                  DeskSearchField(
                    controller: _search,
                    label: 'Search stocks',
                    autofocus: true,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 6),
                ],
                Wrap(
                  spacing: 8,
                  children: [
                    for (final filter in _MarketFilter.values)
                      DeskSelectionChip(
                        label: filter.label,
                        selected: _filter == filter,
                        onSelected: () => setState(() => _filter = filter),
                      ),
                  ],
                ),
                const SizedBox(height: 9),
                if (stocks.isEmpty)
                  EmptyPanel(
                    icon: Icons.search_off_rounded,
                    title: 'No matching stocks',
                    message: 'Try a different search or choose another filter.',
                    action: OutlinedButton(
                      onPressed: () => setState(() {
                        _search.clear();
                        _filter = _MarketFilter.all;
                      }),
                      child: const Text('Reset filters'),
                    ),
                  )
                else
                  const QuoteColumns(),
              ],
            ),
          ),
        ),
        if (stocks.isNotEmpty)
          SliverPadding(
            padding: pageGutter.add(const EdgeInsets.only(bottom: 16)),
            sliver: SliverList.separated(
              itemCount: stocks.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, index) {
                final stock = stocks[index];
                return QuoteRow(
                  key: ValueKey(stock),
                  stock: stock,
                  onTap: () => openStockDetail(context, stock),
                );
              },
            ),
          ),
      ],
    );
  }

  Future<void> _showFeedSettings() {
    final rate = ref.read(tickRateProvider);
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final colors = sheetContext.deskColors;
        final tileShape = RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(color: colors.outline),
        );
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text(
                  'Feed speed',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                for (final option in TickRate.values)
                  ListTile(
                    shape: tileShape,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    tileColor: colors.surface,
                    selectedTileColor: colors.blue.withValues(alpha: .08),
                    selected: rate == option,
                    title: DeskOptionContent(
                      label: option.label,
                      description: option.description,
                      icon: switch (option) {
                        TickRate.normal => Icons.speed_rounded,
                        TickRate.fast => Icons.bolt_rounded,
                        TickRate.extreme => Icons.flash_on_rounded,
                      },
                      selected: rate == option,
                    ),
                    onTap: () {
                      ref.read(tickRateProvider.notifier).setRate(option);
                      Navigator.pop(sheetContext);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FeedRate extends ConsumerWidget {
  const _FeedRate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rate = ref.watch(tickRateProvider);
    final colors = context.deskColors;
    return Tooltip(
      message: rate.description,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.selected,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          child: Row(
            spacing: 5,
            children: [
              Icon(Icons.circle, size: 6, color: colors.gain),
              Text(
                rate.status,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Market snapshot

class MarketSnapshot extends ConsumerWidget {
  const MarketSnapshot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(marketOverviewProvider);
    final cards = [
      _BreadthCard(
        advancing: overview.advancing,
        declining: overview.declining,
      ),
      _MoverCard(stock: overview.topGainer, gains: true),
      _MoverCard(stock: overview.topLoser, gains: false),
    ];
    final scrollBehavior = ScrollConfiguration.of(context);
    return SizedBox(
      height: 148,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth >= 540
              ? (constraints.maxWidth - pageGutter.horizontal - 24) / 3
              : 165.0;
          return ScrollConfiguration(
            behavior: scrollBehavior.copyWith(
              dragDevices: {
                ...scrollBehavior.dragDevices,
                PointerDeviceKind.mouse,
              },
            ),
            child: ListView.separated(
              key: const PageStorageKey('market-snapshot'),
              scrollDirection: Axis.horizontal,
              padding: pageGutter,
              itemCount: cards.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, index) =>
                  SizedBox(width: width, child: cards[index]),
            ),
          );
        },
      ),
    );
  }
}

class _BreadthCard extends StatelessWidget {
  const _BreadthCard({required this.advancing, required this.declining});

  final int advancing;
  final int declining;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    return _SnapshotCard(
      label: 'NSE BREADTH',
      icon: Icons.bar_chart_rounded,
      accent: colors.blue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            spacing: 10,
            children: [
              Expanded(child: _BreadthCount(advancing, 'Up', colors.gain)),
              Expanded(child: _BreadthCount(declining, 'Down', colors.loss)),
            ],
          ),
          Semantics(
            label:
                '$advancing advancing, $declining declining, '
                '${Stock.values.length - advancing - declining} flat',
            child: Row(
              spacing: 3,
              children: [
                for (var index = 0; index < Stock.values.length; index++)
                  Expanded(
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: index < advancing
                            ? colors.gain
                            : index >= Stock.values.length - declining
                            ? colors.loss
                            : colors.outline,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BreadthCount extends StatelessWidget {
  const _BreadthCount(this.count, this.label, this.color);

  final int count;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      NumberText(
        '$count',
        color: color,
        size: 23,
        alignment: Alignment.centerLeft,
      ),
      Text(
        label,
        style: TextStyle(color: context.deskColors.muted, fontSize: 12),
      ),
    ],
  );
}

class _MoverCard extends ConsumerWidget {
  const _MoverCard({required this.stock, required this.gains});

  final Stock? stock;
  final bool gains;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stock = this.stock;
    final colors = context.deskColors;
    final quote = stock == null ? null : ref.watch(quoteProvider(stock));
    final accent = gains ? colors.gain : colors.loss;
    return _SnapshotCard(
      label: gains ? 'TOP GAINER' : 'TOP LOSER',
      icon: gains ? Icons.north_east_rounded : Icons.south_east_rounded,
      accent: accent,
      onTap: stock == null ? null : () => openStockDetail(context, stock),
      child: quote == null
          ? Align(
              alignment: Alignment.centerLeft,
              child: Text(
                gains ? 'No stocks up' : 'No stocks down',
                style: TextStyle(color: colors.muted),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  quote.stock.symbol,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          NumberText(
                            formatPaise(quote.price),
                            size: 18,
                            alignment: Alignment.centerLeft,
                          ),
                          NumberText(
                            formatPercent(
                              quote.change,
                              quote.stock.previousClose,
                            ),
                            size: 12,
                            alignment: Alignment.centerLeft,
                            color: accent,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    TrendSparkline(
                      values: quote.recentPrices,
                      color: accent,
                      size: const Size(42, 27),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _SnapshotCard extends StatelessWidget {
  const _SnapshotCard({
    required this.label,
    required this.icon,
    required this.accent,
    required this.child,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    return Material(
      color: colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: BorderSide(color: colors.outline),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, size: 16, color: accent),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

// Stock details

Future<void> openStockDetail(BuildContext context, Stock stock) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => StockDetailScreen(stock: stock)),
    );

enum _PriceRange {
  fifteenMinutes('15m', Duration(minutes: 15)),
  oneHour('1h', Duration(hours: 1)),
  oneDay('1D', Duration(days: 1));

  const _PriceRange(this.label, this.duration);

  final String label;
  final Duration duration;
}

class StockDetailScreen extends ConsumerStatefulWidget {
  const StockDetailScreen({required this.stock, super.key});

  final Stock stock;

  @override
  ConsumerState<StockDetailScreen> createState() => _StockDetailScreenState();
}

class _StockDetailScreenState extends ConsumerState<StockDetailScreen> {
  var _range = _PriceRange.fifteenMinutes;

  @override
  Widget build(BuildContext context) {
    final stock = widget.stock;
    final colors = context.deskColors;
    final quote = ref.watch(quoteProvider(stock));
    final history = quote.history;
    final end = history.lastOrNull?.time ?? DateTime.now();
    final cutoff = end.subtract(_range.duration);
    final start = _firstPointAtOrAfter(history, cutoff.millisecondsSinceEpoch);
    final points = history.sublist(start);
    var low = quote.price;
    var high = quote.price;
    for (final point in points) {
      low = math.min(low, point.price);
      high = math.max(high, point.price);
    }
    final changeColor = colors.forChange(quote.change);
    return Scaffold(
      appBar: AppBar(title: Text(stock.symbol)),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ContentWidth(
          child: ListView(
            padding: pageGutter.add(const EdgeInsets.only(top: 5, bottom: 20)),
            children: [
              Row(
                children: [
                  StockMark(stock, size: 45),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stock.company,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          'NSE equity · Simulated',
                          style: TextStyle(color: colors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              NumberText(
                formatPaise(quote.price),
                size: 32,
                alignment: Alignment.centerLeft,
              ),
              const SizedBox(height: 4),
              NumberText(
                '${formatPaise(quote.change, signed: true)} '
                '(${formatPercent(quote.change, stock.previousClose)}) today',
                color: changeColor,
                alignment: Alignment.centerLeft,
              ),
              const SizedBox(height: 16),
              DeskCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Price chart',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 7,
                      children: [
                        for (final range in _PriceRange.values)
                          ChoiceChip(
                            label: Text(range.label),
                            showCheckmark: false,
                            selected: range == _range,
                            onSelected: (_) => setState(() => _range = range),
                          ),
                      ],
                    ),
                    StockPriceChart(
                      key: ValueKey(_range),
                      points: points,
                      color: changeColor,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              DeskCard(
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(child: _QuoteMetric('Range low', low)),
                    Expanded(child: _QuoteMetric('Range high', high)),
                    Expanded(
                      child: _QuoteMetric(
                        'Previous close',
                        stock.previousClose,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: ColoredBox(
        color: colors.surface,
        child: SafeArea(
          top: false,
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: contentWidth),
              child: Padding(
                padding: pageGutter.add(
                  const EdgeInsets.symmetric(vertical: 10),
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () => openTradeTicket(context, stock),
                        child: const Text('Buy'),
                      ),
                    ),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => openTradeTicket(
                          context,
                          stock,
                          side: OrderSide.sell,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.loss,
                          foregroundColor: colors.onLoss,
                        ),
                        child: const Text('Sell'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuoteMetric extends StatelessWidget {
  const _QuoteMetric(this.label, this.paisa);

  final String label;
  final int paisa;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 5,
    children: [
      Text(
        label,
        style: TextStyle(color: context.deskColors.muted, fontSize: 11),
      ),
      NumberText(formatPaise(paisa), alignment: Alignment.centerLeft),
    ],
  );
}

// Interactive price chart

int _firstPointAtOrAfter(List<PricePoint> points, int time) {
  var start = 0;
  var end = points.length;
  while (start < end) {
    final middle = (start + end) ~/ 2;
    if (points[middle].time.millisecondsSinceEpoch < time) {
      start = middle + 1;
    } else {
      end = middle;
    }
  }
  return start;
}

class StockPriceChart extends StatefulWidget {
  const StockPriceChart({required this.points, required this.color, super.key});

  final List<PricePoint> points;
  final Color color;

  @override
  State<StockPriceChart> createState() => _StockPriceChartState();
}

class _StockPriceChartState extends State<StockPriceChart> {
  static const _axisWidth = 59.0;
  int? _selected;

  void _probe(double dx, double width) {
    final points = widget.points;
    final from = points.first.time.millisecondsSinceEpoch;
    final duration = points.last.time.millisecondsSinceEpoch - from;
    final fraction = (dx / math.max(1, width - _axisWidth)).clamp(0, 1);
    final target = from + (duration * fraction).round();
    var index = math.min(
      _firstPointAtOrAfter(points, target),
      points.length - 1,
    );
    if (index > 0) {
      final earlier = points[index - 1].time.millisecondsSinceEpoch;
      final later = points[index].time.millisecondsSinceEpoch;
      if (target - earlier <= later - target) index--;
    }
    if (_selected != index) setState(() => _selected = index);
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    if (points.isEmpty) {
      return const SizedBox(
        height: 210,
        child: Center(child: Text('Waiting for prices…')),
      );
    }
    final colors = context.deskColors;
    final locales = MaterialLocalizations.of(context);
    String timeLabel(DateTime date) =>
        locales.formatTimeOfDay(TimeOfDay.fromDateTime(date.toLocal()));
    final selected = _selected == null
        ? null
        : points[math.min(_selected!, points.length - 1)];
    final startTime = points.first.time;
    final endTime = points.last.time;
    final midpoint = startTime.add(endTime.difference(startTime) ~/ 2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                selected == null
                    ? 'Tap or drag to inspect a price'
                    : '${timeLabel(selected.time)} · ${formatPaise(selected.price)}',
                style: TextStyle(color: colors.muted, fontSize: 12),
              ),
            ),
            if (selected != null)
              IconButton(
                tooltip: 'Clear chart selection',
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _selected = null),
                icon: const Icon(Icons.close_rounded, size: 16),
              )
            else
              const SizedBox(height: 40),
          ],
        ),
        LayoutBuilder(
          builder: (context, constraints) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (info) =>
                _probe(info.localPosition.dx, constraints.maxWidth),
            onHorizontalDragUpdate: (info) =>
                _probe(info.localPosition.dx, constraints.maxWidth),
            child: Semantics(
              label: 'Price chart. Latest ${formatPaise(points.last.price)}.',
              child: SizedBox(
                height: 197,
                width: double.infinity,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _ChartPainter(
                      points: points,
                      color: widget.color,
                      colors: colors,
                      selected: selected,
                      axisWidth: _axisWidth,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(right: _axisWidth),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final time in [startTime, midpoint, endTime])
                Flexible(
                  child: Text(
                    timeLabel(time),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.muted, fontSize: 10),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter({
    required this.points,
    required this.color,
    required this.colors,
    required this.axisWidth,
    this.selected,
  });

  final List<PricePoint> points;
  final Color color;
  final DeskColors colors;
  final double axisWidth;
  final PricePoint? selected;

  @override
  void paint(Canvas canvas, Size size) {
    const verticalPadding = 8.0;
    final width = math.max(1.0, size.width - axisWidth);
    final height = size.height - 2 * verticalPadding;
    var low = points.first.price;
    var high = low;
    for (final point in points) {
      low = math.min(low, point.price);
      high = math.max(high, point.price);
    }
    final padding = math.max(1, (high - low) ~/ 8);
    final lowerPrice = low - padding;
    final upperPrice = high + padding;
    final origin = points.first.time.millisecondsSinceEpoch;
    final duration = math.max(
      1,
      points.last.time.millisecondsSinceEpoch - origin,
    );
    Offset position(PricePoint point) => Offset(
      (point.time.millisecondsSinceEpoch - origin) * (width - 2) / duration + 1,
      verticalPadding +
          (upperPrice - point.price) * height / (upperPrice - lowerPrice),
    );

    final grid = Paint()..color = colors.outline;
    for (var i = 0; i <= 4; i++) {
      final y = verticalPadding + height * i / 4;
      final price = upperPrice - (upperPrice - lowerPrice) * i ~/ 4;
      canvas.drawLine(Offset(0, y), Offset(width, y), grid);
      final label = TextPainter(
        text: TextSpan(
          text: formatPaise(price, currency: false),
          style: TextStyle(
            fontSize: 10,
            color: colors.muted,
            fontFeatures: tabularFigures,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: axisWidth - 6);
      label.paint(canvas, Offset(width + 6, y - label.height / 2));
      label.dispose();
    }

    final first = position(points.first);
    final last = position(points.last);
    final line = Path()..moveTo(first.dx, first.dy);
    for (final point in points.skip(1)) {
      final offset = position(point);
      line.lineTo(offset.dx, offset.dy);
    }
    final fill = Path.from(line)
      ..lineTo(last.dx, size.height - verticalPadding)
      ..lineTo(first.dx, size.height - verticalPadding)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: .27), color.withValues(alpha: .015)],
        ).createShader(Rect.fromLTWH(0, verticalPadding, width, height)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    final point = selected;
    if (point != null) {
      final mark = position(point);
      final guide = Paint()..color = colors.muted.withValues(alpha: .6);
      canvas.drawLine(
        Offset(mark.dx, verticalPadding),
        Offset(mark.dx, size.height - verticalPadding),
        guide,
      );
      canvas.drawLine(Offset(0, mark.dy), Offset(width, mark.dy), guide);
      canvas.drawCircle(mark, 5, Paint()..color = colors.surface);
      canvas.drawCircle(mark, 3, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.color != color ||
      oldDelegate.colors != colors ||
      oldDelegate.selected != selected ||
      oldDelegate.axisWidth != axisWidth;
}
