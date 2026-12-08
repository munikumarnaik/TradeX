import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../application/watchlist_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/screen_header.dart';
import '../../domain/watchlist.dart';
import '../ticket/order_ticket_screen.dart';
import 'widgets/name_dialog.dart';
import 'widgets/stock_picker_sheet.dart';
import 'widgets/watchlist_row.dart';

enum _MenuAction { rename, delete }

class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<WatchlistController>();
    final selected = controller.selected;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Stack(
      children: [
        Column(
          children: [
            ScreenHeader(
              title: 'TradeX',
              subtitle: Text(
                '${controller.watchlists.length} '
                '${controller.watchlists.length == 1 ? 'watchlist' : 'watchlists'} · live prices',
                style: AppText.caption.copyWith(fontSize: 13),
              ),
              actions: [
                GlassIconButton(
                  icon: Icons.playlist_add_rounded,
                  tooltip: 'New watchlist',
                  onPressed: () => _createWatchlist(context),
                ),
                if (selected != null) _OptionsMenu(watchlist: selected),
              ],
            ),
            if (selected == null)
              Expanded(
                child: EmptyState(
                  icon: Icons.bookmark_border_rounded,
                  title: 'No watchlists yet',
                  message: 'Create a watchlist to track the stocks you care about.',
                  actionLabel: 'Create watchlist',
                  onAction: () => _createWatchlist(context),
                ),
              )
            else ...[
              _WatchlistTabs(
                watchlists: controller.watchlists,
                selectedId: selected.id,
                onSelected: controller.select,
              ),
              Expanded(child: _WatchlistBody(watchlist: selected)),
            ],
          ],
        ),
        if (selected != null)
          Positioned(
            right: 20,
            bottom: bottomInset + 8,
            child: _AddStocksButton(
              onTap: () => showStockPicker(context, watchlistId: selected.id),
            ),
          ),
      ],
    );
  }

  static void _createWatchlist(BuildContext context) {
    final controller = context.read<WatchlistController>();
    showWatchlistNameDialog(
      context,
      title: 'New watchlist',
      confirmLabel: 'Create',
      submit: controller.create,
    );
  }
}

class _OptionsMenu extends StatelessWidget {
  const _OptionsMenu({required this.watchlist});

  final Watchlist watchlist;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_MenuAction>(
      tooltip: 'Watchlist options',
      offset: const Offset(0, 52),
      onSelected: (action) => switch (action) {
        _MenuAction.rename => _rename(context),
        _MenuAction.delete => _confirmDelete(context),
      },
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: _MenuAction.rename,
          child: ListTile(
            leading: Icon(Icons.edit_rounded),
            title: Text('Rename'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: _MenuAction.delete,
          child: ListTile(
            leading: Icon(Icons.delete_outline_rounded, color: AppColors.loss),
            title: Text('Delete', style: TextStyle(color: AppColors.loss)),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.07),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: const Icon(Icons.more_horiz_rounded, size: 22),
      ),
    );
  }

  void _rename(BuildContext context) {
    final controller = context.read<WatchlistController>();
    showWatchlistNameDialog(
      context,
      title: 'Rename watchlist',
      confirmLabel: 'Save',
      initialName: watchlist.name,
      submit: (name) => controller.rename(watchlist.id, name),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final controller = context.read<WatchlistController>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete "${watchlist.name}"?'),
        content: const Text('This removes the watchlist and its stock list. '
            'Your holdings are not affected.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.loss,
              minimumSize: const Size(96, 44),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) controller.delete(watchlist.id);
  }
}

class _AddStocksButton extends StatelessWidget {
  const _AddStocksButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.94,
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: AppColors.brandGradient,
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.5),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, color: Colors.white),
            SizedBox(width: 6),
            Text(
              'Add stocks',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.6, curve: Curves.easeOutBack);
  }
}

class _WatchlistTabs extends StatelessWidget {
  const _WatchlistTabs({
    required this.watchlists,
    required this.selectedId,
    required this.onSelected,
  });

  final List<Watchlist> watchlists;
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        itemCount: watchlists.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final watchlist = watchlists[index];
          final selected = watchlist.id == selectedId;
          return Pressable(
            onTap: () => onSelected(watchlist.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: selected ? AppColors.brandGradient : null,
                color: selected ? null : Colors.white.withValues(alpha: 0.06),
                border: Border.all(
                  color: selected ? Colors.transparent : Colors.white.withValues(alpha: 0.09),
                ),
              ),
              child: Text(
                '${watchlist.name} · ${watchlist.symbols.length}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WatchlistBody extends StatelessWidget {
  const _WatchlistBody({required this.watchlist});

  final Watchlist watchlist;

  @override
  Widget build(BuildContext context) {
    final controller = context.read<WatchlistController>();
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    if (watchlist.symbols.isEmpty) {
      return EmptyState(
        icon: Icons.show_chart_rounded,
        title: '"${watchlist.name}" is empty',
        message: 'Add stocks to watch their live prices here.',
        actionLabel: 'Add stocks',
        onAction: () => showStockPicker(context, watchlistId: watchlist.id),
      );
    }

    return ReorderableListView.builder(
      key: PageStorageKey('watchlist-${watchlist.id}'),
      padding: EdgeInsets.fromLTRB(16, 4, 16, bottomInset + 84),
      buildDefaultDragHandles: false,
      itemCount: watchlist.symbols.length,
      onReorder: (oldIndex, newIndex) =>
          controller.reorder(watchlist.id, oldIndex, newIndex),
      proxyDecorator: (child, index, animation) => AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Transform.scale(
          scale: 1 + 0.03 * Curves.easeOut.transform(animation.value),
          child: Material(
            color: Colors.transparent,
            elevation: 0,
            shadowColor: Colors.transparent,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.35 * animation.value),
                    blurRadius: 28,
                  ),
                ],
              ),
              child: child,
            ),
          ),
        ),
        child: child,
      ),
      itemBuilder: (context, index) {
        final symbol = watchlist.symbols[index];
        final heroTag = 'wl-${watchlist.id}-$symbol';
        return Padding(
          // Keyed by watchlist + symbol: identity follows the stock, not the
          // position, so reordering never rebinds a row to another price.
          key: ValueKey('${watchlist.id}/$symbol'),
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Dismissible(
            key: ValueKey('dismiss/${watchlist.id}/$symbol'),
            direction: DismissDirection.endToStart,
            background: Container(
              decoration: BoxDecoration(
                color: AppColors.loss.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(22),
              ),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 26),
              child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
            ),
            onDismissed: (_) => _remove(context, watchlist, symbol),
            child: WatchlistRow(
              symbol: symbol,
              heroTag: heroTag,
              onTap: () => openOrderTicket(context, symbol, heroTag: heroTag),
              dragHandle: ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(10),
                  child: Icon(Icons.drag_indicator_rounded, color: AppColors.textSecondary),
                ),
              ),
            ),
          ),
        )
            .animate(key: ValueKey('enter/${watchlist.id}/$symbol'))
            .fadeIn(delay: (45 * index.clamp(0, 8)).ms, duration: 380.ms)
            .slideY(begin: 0.12, curve: Curves.easeOutCubic);
      },
    );
  }

  void _remove(BuildContext context, Watchlist watchlist, String symbol) {
    final controller = context.read<WatchlistController>();
    final index = controller.removeSymbol(watchlist.id, symbol);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('$symbol removed from ${watchlist.name}'),
        action: index == null
            ? null
            : SnackBarAction(
                label: 'Undo',
                onPressed: () => controller.insertSymbol(watchlist.id, symbol, index),
              ),
      ));
  }
}
