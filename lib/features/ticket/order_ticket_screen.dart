import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../application/portfolio_controller.dart';
import '../../core/app_route.dart';
import '../../core/formatters.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/change_label.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/price_flash.dart';
import '../../core/widgets/quote_builder.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/sparkline.dart';
import '../../core/widgets/symbol_avatar.dart';
import '../../data/market/market_feed.dart';
import '../../data/market/stock_catalog.dart';
import '../../domain/order.dart';
import '../../domain/order_validator.dart';
import 'order_confirmation_screen.dart';

/// Opens the Buy/Sell ticket pre-filled for [symbol]. Pass the same
/// [heroTag] as the tapped row's avatar for a shared-element transition.
Future<void> openOrderTicket(
  BuildContext context,
  String symbol, {
  OrderSide side = OrderSide.buy,
  Object? heroTag,
}) {
  return Navigator.of(context).push(riseRoute<void>(
    OrderTicketScreen(symbol: symbol, initialSide: side, heroTag: heroTag),
  ));
}

class OrderTicketScreen extends StatefulWidget {
  const OrderTicketScreen({
    super.key,
    required this.symbol,
    this.initialSide = OrderSide.buy,
    this.heroTag,
  });

  final String symbol;
  final OrderSide initialSide;
  final Object? heroTag;

  @override
  State<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

class _OrderTicketScreenState extends State<OrderTicketScreen> {
  final _quantityController = TextEditingController();
  late OrderSide _side = widget.initialSide;
  String? _submitError;

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  bool get _isBuy => _side == OrderSide.buy;
  Color get _sideColor => _isBuy ? AppColors.gain : AppColors.loss;

  void _setSide(OrderSide side) => setState(() {
        _side = side;
        _submitError = null;
      });

  void _setQuantityText(String text) {
    _quantityController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() => _submitError = null);
  }

  void _step(int delta) {
    final current = OrderValidator.parseQuantity(_quantityController.text).quantity ?? 0;
    _setQuantityText('${(current + delta).clamp(1, OrderValidator.maxQuantity)}');
  }

  void _submit(int quantity) {
    FocusScope.of(context).unfocus();
    final result = context.read<PortfolioController>().placeOrder(
          symbol: widget.symbol,
          side: _side,
          quantity: quantity,
        );
    if (!result.isSuccess) {
      HapticFeedback.heavyImpact();
      setState(() => _submitError = result.error);
      return;
    }
    HapticFeedback.mediumImpact();
    Navigator.of(context).pushReplacement(
      riseRoute<void>(OrderConfirmationScreen(order: result.order!)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final portfolio = context.watch<PortfolioController>();
    final feed = context.read<MarketFeed>();
    final stock = StockCatalog.bySymbol(widget.symbol);

    return AppScaffold(
      body: QuoteBuilder(
        symbol: widget.symbol,
        builder: (context, quote, _) {
          final input = OrderValidator.parseQuantity(_quantityController.text);
          final quantity = input.quantity;
          final error = _submitError ??
              input.error ??
              (quantity == null
                  ? null
                  : OrderValidator.checkCapacity(
                      side: _side,
                      symbol: widget.symbol,
                      quantity: quantity,
                      price: quote.price,
                      balance: portfolio.balance,
                      heldQuantity: portfolio.heldQuantity(widget.symbol),
                    ));
          final canSubmit = quantity != null && error == null;
          final held = portfolio.holdingOf(widget.symbol);
          final orderValue = quantity == null ? null : quote.price.times(quantity);
          final trend = quote.change.isZero
              ? AppColors.accentAlt
              : AppColors.forSign(quote.change.sign);

          return Column(
            children: [
              _TopBar(onBack: () => Navigator.of(context).maybePop()),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    GlassCard(
                      radius: 26,
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              SymbolAvatar(
                                symbol: stock.symbol,
                                size: 50,
                                heroTag: widget.heroTag,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      stock.symbol,
                                      style: const TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      stock.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.caption.copyWith(fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  PriceFlash(
                                    price: quote.price,
                                    child: Text(
                                      quote.price.format(),
                                      style: AppText.price.copyWith(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  ChangeLabel(
                                    change: quote.change,
                                    percent: quote.changePercent,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          SizedBox(
                            height: 96,
                            child: Sparkline(
                              data: feed.historyOf(widget.symbol),
                              color: trend,
                              version: quote.price.paise,
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.06),
                    const SizedBox(height: 18),
                    _SideToggle(side: _side, onChanged: _setSide)
                        .animate()
                        .fadeIn(delay: 80.ms, duration: 400.ms)
                        .slideY(begin: 0.08),
                    const SizedBox(height: 22),
                    _QuantitySection(
                      controller: _quantityController,
                      errorText: error,
                      accent: _sideColor,
                      onChanged: (_) => setState(() => _submitError = null),
                      onMinus: () => _step(-1),
                      onPlus: () => _step(1),
                      onQuick: (q) => _setQuantityText('$q'),
                      onMax: () {
                        final max = _isBuy
                            ? portfolio.balance
                                .unitsAffordableAt(quote.price)
                                .clamp(0, OrderValidator.maxQuantity)
                            : portfolio.heldQuantity(widget.symbol);
                        if (max > 0) _setQuantityText('$max');
                      },
                    ).animate().fadeIn(delay: 160.ms, duration: 400.ms).slideY(begin: 0.08),
                    const SizedBox(height: 22),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                      child: Column(
                        children: [
                          const _SummaryRow('Order type', Text('Market')),
                          _SummaryRow('Price (LTP)', Text(quote.price.format())),
                          _SummaryRow(
                            'Order value',
                            Text(
                              orderValue?.format() ?? '—',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: orderValue == null ? null : _sideColor,
                              ),
                            ),
                          ),
                          if (_isBuy)
                            _SummaryRow(
                              'Available balance',
                              Text(portfolio.balance.format()),
                              last: true,
                            )
                          else ...[
                            _SummaryRow(
                              'Shares held',
                              Text(held == null ? '0' : formatQuantity(held.quantity)),
                              last: held == null,
                            ),
                            if (held != null)
                              _SummaryRow(
                                'Average cost',
                                Text(held.averageCost.format()),
                                last: true,
                              ),
                          ],
                        ],
                      ),
                    ).animate().fadeIn(delay: 240.ms, duration: 400.ms).slideY(begin: 0.08),
                    const SizedBox(height: 14),
                    const Row(
                      children: [
                        Icon(Icons.bolt_rounded, size: 16, color: AppColors.textSecondary),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Executes at the last traded price the moment you tap.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: GradientButton(
                    gradient: AppColors.sideGradient(_isBuy),
                    onPressed: canSubmit ? () => _submit(quantity) : null,
                    label: canSubmit
                        ? '${_side.label} $quantity ${widget.symbol} · ${orderValue!.format()}'
                        : '${_side.label} ${widget.symbol}',
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 8, 16, 12),
      child: Row(
        children: [
          GlassIconButton(
            icon: Icons.arrow_back_ios_new_rounded,
            tooltip: 'Back',
            onPressed: onBack,
          ),
          const SizedBox(width: 14),
          const Text(
            'Order ticket',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.3),
          ),
        ],
      ),
    );
  }
}

class _SideToggle extends StatelessWidget {
  const _SideToggle({required this.side, required this.onChanged});

  final OrderSide side;
  final ValueChanged<OrderSide> onChanged;

  @override
  Widget build(BuildContext context) {
    final isBuy = side == OrderSide.buy;
    return Container(
      height: 56,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutBack,
            alignment: isBuy ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: AppColors.sideGradient(isBuy),
                  boxShadow: [
                    BoxShadow(
                      color: (isBuy ? AppColors.gain : AppColors.loss).withValues(alpha: 0.35),
                      blurRadius: 16,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final option in OrderSide.values)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (option != side) HapticFeedback.selectionClick();
                      onChanged(option);
                    },
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 250),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                          fontSize: 14,
                          color: side == option ? Colors.white : AppColors.textSecondary,
                        ),
                        child: Text(option.label.toUpperCase()),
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

class _QuantitySection extends StatelessWidget {
  const _QuantitySection({
    required this.controller,
    required this.errorText,
    required this.accent,
    required this.onChanged,
    required this.onMinus,
    required this.onPlus,
    required this.onQuick,
    required this.onMax,
  });

  final TextEditingController controller;
  final String? errorText;
  final Color accent;
  final ValueChanged<String> onChanged;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final ValueChanged<int> onQuick;
  final VoidCallback onMax;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Quantity', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          onChanged: onChanged,
          textAlign: TextAlign.center,
          keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]')),
            LengthLimitingTextInputFormatter(9),
          ],
          cursorColor: accent,
          style: const TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            fontFeatures: AppText.tabular,
          ),
          decoration: InputDecoration(
            hintText: '0',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.2)),
            errorText: errorText,
            errorMaxLines: 2,
            contentPadding: const EdgeInsets.symmetric(vertical: 20),
            prefixIcon: _StepButton(
              icon: Icons.remove_rounded,
              tooltip: 'Decrease quantity',
              onTap: onMinus,
            ),
            suffixIcon: _StepButton(
              icon: Icons.add_rounded,
              tooltip: 'Increase quantity',
              onTap: onPlus,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final q in const [1, 5, 10, 25]) ...[
              Expanded(child: _QuickChip(label: '$q', onTap: () => onQuick(q))),
              const SizedBox(width: 8),
            ],
            Expanded(child: _QuickChip(label: 'Max', color: accent, onTap: onMax)),
          ],
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Pressable(
        onTap: onTap,
        scale: 0.85,
        child: Container(
          margin: const EdgeInsets.all(10),
          width: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.08),
          ),
          child: Icon(icon, size: 22),
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.onTap, this.color});

  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.92,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: (color ?? Colors.white).withValues(alpha: color == null ? 0.06 : 0.14),
          border: Border.all(
            color: (color ?? Colors.white).withValues(alpha: color == null ? 0.09 : 0.4),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(fontWeight: FontWeight.w800, color: color),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value, {this.last = false});

  final String label;
  final Widget value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.07))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          DefaultTextStyle.merge(
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              fontFeatures: AppText.tabular,
            ),
            child: value,
          ),
        ],
      ),
    );
  }
}
