import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../utils/popUp_Menus.dart';
import '../../utils/Shared_UI_widgets.dart';
import '../../utils/stock_details.dart';
import '../dashboard/market_data.dart';
import '../orders/trade_ticket.dart';
import 'stock_picker.dart';
import 'watchlist.dart';
import 'watchlists_controller.dart';

enum _ListAction { rename, removeStocks, delete }

class WatchlistsScreen extends ConsumerStatefulWidget {
  const WatchlistsScreen({
    required this.selectedId,
    required this.onSelect,
    super.key,
  });

  final int? selectedId;
  final ValueChanged<int> onSelect;

  @override
  ConsumerState<WatchlistsScreen> createState() => _WatchlistsScreenState();
}

class _WatchlistsScreenState extends ConsumerState<WatchlistsScreen> {
  final _search = TextEditingController();
  var _removing = false;
  var _showSearch = false;

  WatchlistsController get _controller => ref.read(watchlistsProvider.notifier);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _select(int id) {
    setState(() {
      _removing = false;
      _search.clear();
    });
    widget.onSelect(id);
  }

  Future<void> _edit(Future<void> Function() action) async {
    try {
      await action();
    } on WatchlistFailure catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _nameList([Watchlist? list]) async {
    final id = await showDialog<int>(
      context: context,
      builder: (_) => _WatchlistNameDialog(list: list),
    );
    if (mounted && id != null) _select(id);
  }

  Future<void> _addStocks(Watchlist list) async {
    final stocks = await pickStocks(context, existing: list.stocks);
    if (mounted && stocks != null) {
      await _edit(() => _controller.addStocks(list.id, stocks));
    }
  }

  Future<void> _delete(Watchlist list) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete watchlist?'),
        content: Text('“${list.name}” and its saved stocks will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.deskColors.loss,
              foregroundColor: context.deskColors.onLoss,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) {
      setState(() => _removing = false);
      await _edit(() => _controller.delete(list.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final watchlists = ref.watch(watchlistsProvider);
    final lists = watchlists.value ?? [];
    final selected =
        lists.where((list) => list.id == widget.selectedId).firstOrNull ??
        lists.firstOrNull;
    final colors = context.deskColors;
    final query = _search.text.trim().toLowerCase();
    final stocks =
        selected?.stocks.where((stock) => stock.matchesQuery(query)).toList() ??
        [];
    final ready = !watchlists.isLoading && !watchlists.hasError;

    return CustomScrollView(
      key: const PageStorageKey('watchlists'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: pageGutter.add(const EdgeInsets.only(top: 17, bottom: 14)),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _toolbar(selected),
                if (watchlists.isLoading) ...[
                  const SizedBox(height: 24),
                  const Center(child: CircularProgressIndicator()),
                ] else if (watchlists.hasError)
                  LoadError(
                    message: 'Your watchlists could not be restored.',
                    retry: () => ref.invalidate(watchlistsProvider),
                  )
                else if (selected == null) ...[
                  const SizedBox(height: 15),
                  EmptyPanel(
                    icon: Icons.bookmark_add_outlined,
                    title: 'No watchlists yet',
                    message: 'Create a watchlist to save stocks you follow.',
                    action: FilledButton(
                      onPressed: () => _nameList(),
                      child: const Text('Create watchlist'),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 9),
                  _watchlistTabs(lists, selected),
                  if (_showSearch) ...[
                    const SizedBox(height: 10),
                    DeskSearchField(
                      controller: _search,
                      label: 'Search this watchlist',
                      autofocus: true,
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
        if (ready && selected != null) ...[
          SliverPadding(
            padding: pageGutter,
            sliver: _listCard(
              selected,
              stocks,
              lists: lists,
              filtered: query.isNotEmpty,
            ),
          ),
          SliverPadding(
            padding: pageGutter.add(const EdgeInsets.only(top: 16, bottom: 20)),
            sliver: SliverToBoxAdapter(
              child: OutlinedButton.icon(
                onPressed: () => _addStocks(selected),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Add stocks'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.blue,
                  side: BorderSide(color: colors.blue.withValues(alpha: .65)),
                  minimumSize: const Size(0, 46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _toolbar(Watchlist? selected) => PageHeading(
    'Watchlists',
    action: selected == null
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: _showSearch ? 'Close search' : 'Search watchlist',
                onPressed: () => setState(() {
                  _showSearch = !_showSearch;
                  if (!_showSearch) _search.clear();
                }),
                icon: Icon(
                  _showSearch ? Icons.close_rounded : Icons.search_rounded,
                ),
              ),
              DeskOptionsMenu<_ListAction>(
                tooltip: 'Manage watchlist',
                onSelected: (action) {
                  switch (action) {
                    case _ListAction.rename:
                      _nameList(selected);
                    case _ListAction.removeStocks:
                      setState(() => _removing = true);
                    case _ListAction.delete:
                      _delete(selected);
                  }
                },
                options: [
                  const DeskMenuOption(
                    _ListAction.rename,
                    label: 'Rename',
                    icon: Icons.edit_outlined,
                  ),
                  DeskMenuOption(
                    _ListAction.removeStocks,
                    label: 'Remove stocks',
                    icon: Icons.remove_circle_outline_rounded,
                    enabled: selected.stocks.isNotEmpty,
                  ),
                  const DeskMenuOption(
                    _ListAction.delete,
                    label: 'Delete watchlist',
                    icon: Icons.delete_outline_rounded,
                    destructive: true,
                  ),
                ],
              ),
            ],
          ),
  );

  Widget _watchlistTabs(List<Watchlist> lists, Watchlist selected) {
    return Row(
      spacing: 10,
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                for (final list in lists)
                  DeskSelectionChip(
                    label: list.name,
                    selected: list.id == selected.id,
                    onSelected: () => _select(list.id),
                  ),
              ],
            ),
          ),
        ),
        IconButton.outlined(
          tooltip: 'New watchlist',
          onPressed: () => _nameList(),
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }

  Widget _listCard(
    Watchlist list,
    List<Stock> stocks, {
    required List<Watchlist> lists,
    required bool filtered,
  }) {
    final colors = context.deskColors;
    return DecoratedSliver(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outline),
        borderRadius: BorderRadius.circular(17),
      ),
      sliver: SliverPadding(
        padding: const EdgeInsets.all(1),
        sliver: SliverMainAxisGroup(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(13, 9, 8, 9),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 3,
                            children: [
                              DeskOptionsMenu<int>(
                                tooltip: 'Switch watchlist',
                                selectedValue: list.id,
                                onSelected: _select,
                                options: [
                                  for (final saved in lists)
                                    DeskMenuOption(
                                      saved.id,
                                      label: saved.name,
                                      icon: Icons.bookmark_border_rounded,
                                    ),
                                ],
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        list.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleLarge,
                                      ),
                                    ),
                                    const Icon(
                                      Icons.expand_more_rounded,
                                      size: 19,
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                filtered
                                    ? '${stocks.length} of ${list.stocks.length} stocks'
                                    : '${list.stocks.length} '
                                          '${list.stocks.length == 1 ? 'stock' : 'stocks'}',
                                style: TextStyle(
                                  color: colors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_removing)
                          TextButton(
                            onPressed: () => setState(() => _removing = false),
                            child: const Text('Done'),
                          )
                        else ...[
                          IconButton(
                            tooltip: 'Rename watchlist',
                            onPressed: () => _nameList(list),
                            icon: const Icon(Icons.edit_outlined, size: 19),
                          ),
                          IconButton(
                            tooltip: 'Delete watchlist',
                            onPressed: () => _delete(list),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Divider(),
                ],
              ),
            ),
            if (stocks.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    spacing: 8,
                    children: [
                      Icon(
                        filtered
                            ? Icons.search_off_rounded
                            : Icons.playlist_add_rounded,
                        color: colors.blue,
                      ),
                      Text(
                        filtered
                            ? 'No matching stocks'
                            : 'This watchlist is empty',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverReorderableList(
                key: ValueKey(list.id),
                itemCount: stocks.length,
                itemBuilder: (context, index) {
                  final stock = stocks[index];
                  final last = index == stocks.length - 1;
                  final row = QuoteRow(
                    stock: stock,
                    onTap: () => openTradeTicket(context, stock),
                    leading: _rowControl(list, stock, index, filtered),
                  );
                  return Column(
                    key: ValueKey(stock),
                    children: [
                      if (last)
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(16),
                          ),
                          child: row,
                        )
                      else ...[
                        row,
                        const Divider(),
                      ],
                    ],
                  );
                },
                onReorderItem: (oldIndex, newIndex) => _edit(
                  () => _controller.reorder(list.id, oldIndex, newIndex),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget? _rowControl(Watchlist list, Stock stock, int index, bool filtered) {
    final colors = context.deskColors;
    if (_removing) {
      return IconButton(
        tooltip: 'Remove ${stock.symbol}',
        onPressed: () => _edit(() => _controller.removeStock(list.id, stock)),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 28, height: 38),
        icon: Icon(Icons.remove_circle_outline, color: colors.loss, size: 19),
      );
    }
    if (filtered) return null;
    return ReorderableDragStartListener(
      index: index,
      child: Tooltip(
        message: 'Drag to reorder ${stock.symbol}',
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: SizedBox(
            width: 27,
            height: 38,
            child: Icon(
              Icons.drag_indicator_rounded,
              color: colors.muted,
              size: 19,
            ),
          ),
        ),
      ),
    );
  }
}

class _WatchlistNameDialog extends ConsumerStatefulWidget {
  const _WatchlistNameDialog({required this.list});

  final Watchlist? list;

  @override
  ConsumerState<_WatchlistNameDialog> createState() =>
      _WatchlistNameDialogState();
}

class _WatchlistNameDialogState extends ConsumerState<_WatchlistNameDialog> {
  late final _name = TextEditingController(text: widget.list?.name);
  String? _error;
  var _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final controller = ref.read(watchlistsProvider.notifier);
    try {
      final int id;
      if (widget.list case final list?) {
        await controller.rename(list.id, _name.text);
        id = list.id;
      } else {
        id = await controller.create(_name.text);
      }
      if (mounted) Navigator.pop(context, id);
    } on WatchlistFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: Text(widget.list == null ? 'New watchlist' : 'Rename watchlist'),
      content: TextField(
        controller: _name,
        autofocus: true,
        enabled: !_saving,
        maxLength: WatchlistsController.maxNameLength,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: 'Watchlist name',
          errorText: _error,
          errorMaxLines: 2,
        ),
        onSubmitted: (_) => _save(),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving…' : 'Save'),
        ),
      ],
    ),
  );
}
