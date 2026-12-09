import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../../market/presentation/quote_row.dart';
import '../../trading/presentation/trade_ticket.dart';
import '../application/watchlists_controller.dart';
import '../domain/watchlist.dart';
import 'stock_picker.dart';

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
  var _removing = false;

  WatchlistsController get _controller => ref.read(watchlistsProvider.notifier);

  void _select(int id) {
    setState(() => _removing = false);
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

    return CustomScrollView(
      key: const PageStorageKey('watchlists'),
      slivers: [
        SliverPadding(
          padding: pageGutter,
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageHeading(
                  'Watchlists',
                  'Your saved stock lists',
                  action: IconButton.filledTonal(
                    tooltip: 'New watchlist',
                    onPressed: () => _nameList(),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ),
                if (watchlists.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (watchlists.hasError)
                  LoadError(
                    message: 'Your watchlists could not be restored.',
                    retry: () => ref.invalidate(watchlistsProvider),
                  )
                else if (selected == null)
                  EmptyPanel(
                    icon: Icons.bookmark_add_outlined,
                    title: 'No watchlists yet',
                    message: 'Create a watchlist to save stocks you follow.',
                    action: FilledButton(
                      onPressed: () => _nameList(),
                      child: const Text('Create watchlist'),
                    ),
                  )
                else ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      spacing: 8,
                      children: [
                        for (final list in lists)
                          ChoiceChip(
                            label: Text(list.name),
                            selected: list.id == selected.id,
                            onSelected: (_) => _select(list.id),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${selected.stocks.length} '
                          '${selected.stocks.length == 1 ? 'stock' : 'stocks'}',
                          style: TextStyle(color: context.deskColors.muted),
                        ),
                      ),
                      if (_removing)
                        TextButton(
                          onPressed: () => setState(() => _removing = false),
                          child: const Text('Done'),
                        )
                      else
                        FilledButton.tonalIcon(
                          onPressed: () => _addStocks(selected),
                          icon: const Icon(Icons.add_rounded, size: 19),
                          label: const Text('Add stocks'),
                        ),
                      PopupMenuButton<_ListAction>(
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
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: _ListAction.rename,
                            child: Text('Rename'),
                          ),
                          PopupMenuItem(
                            value: _ListAction.removeStocks,
                            enabled: selected.stocks.isNotEmpty,
                            child: const Text('Remove stocks'),
                          ),
                          const PopupMenuItem(
                            value: _ListAction.delete,
                            child: Text('Delete watchlist'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (selected.stocks.isEmpty)
                    const EmptyPanel(
                      icon: Icons.playlist_add_rounded,
                      title: 'This watchlist is empty',
                      message: 'Use Add stocks to build your list.',
                    )
                  else
                    const QuoteColumns(trailingWidth: 34),
                ],
              ],
            ),
          ),
        ),
        if (selected != null && selected.stocks.isNotEmpty)
          SliverPadding(
            padding: pageGutter.add(const EdgeInsets.only(bottom: 16)),
            sliver: SliverReorderableList(
              key: ValueKey(selected.id),
              itemCount: selected.stocks.length,
              itemBuilder: (context, index) {
                final stock = selected.stocks[index];
                return Column(
                  key: ValueKey(stock),
                  children: [
                    QuoteRow(
                      stock: stock,
                      onTap: () => openTradeTicket(context, stock),
                      trailing: SizedBox(
                        width: 34,
                        height: 38,
                        child: _removing
                            ? IconButton(
                                tooltip: 'Remove ${stock.symbol}',
                                padding: EdgeInsets.zero,
                                onPressed: () => _edit(
                                  () => _controller.removeStock(
                                    selected.id,
                                    stock,
                                  ),
                                ),
                                icon: Icon(
                                  Icons.remove_circle_outline,
                                  color: context.deskColors.loss,
                                  size: 19,
                                ),
                              )
                            : ReorderableDragStartListener(
                                index: index,
                                child: Tooltip(
                                  message: 'Drag to reorder ${stock.symbol}',
                                  child: MouseRegion(
                                    cursor: SystemMouseCursors.grab,
                                    child: Icon(
                                      Icons.drag_indicator_rounded,
                                      color: context.deskColors.muted,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ),
                    if (index < selected.stocks.length - 1) const Divider(),
                  ],
                );
              },
              onReorderItem: (oldIndex, newIndex) => _edit(
                () => _controller.reorder(selected.id, oldIndex, newIndex),
              ),
            ),
          ),
      ],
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
