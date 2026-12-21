import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/stock.dart';
import '../providers/watchlist_provider.dart';

class StockCard extends StatelessWidget {
  final Stock stock;

  const StockCard({super.key, required this.stock});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isHolding = stock.isHolding;
    final primaryPercent = isHolding
        ? (stock.holdingPnlPercent ?? 0.0)
        : stock.changePercent;
    final isPositive = primaryPercent >= 0;
    final moveColor = isPositive ? Colors.green.shade600 : Colors.red.shade600;

    final breakeven = stock.trueBreakevenPrice;
    final netPnl = stock.netPnlPkr;
    final netPnlPositive = (netPnl ?? 0) >= 0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openEditSheet(context),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: Symbol / Name + Price / % badge
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              stock.symbol,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isHolding
                                    ? theme.colorScheme.primaryContainer
                                    : theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                isHolding ? 'HOLDING' : 'WATCH',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: isHolding
                                      ? theme.colorScheme.onPrimaryContainer
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (stock.name.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            stock.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        stock.currentPrice > 0
                            ? 'PKR ${stock.currentPrice.toStringAsFixed(2)}'
                            : 'PKR --',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: moveColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${isPositive ? '+' : ''}${primaryPercent.toStringAsFixed(2)}\%${isHolding ? ' P&L' : ' Day'}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: moveColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Holding details: Avg Buy, Shares, True Breakeven, Net PKR P&L
              if (isHolding) ...[
                const Divider(height: 18),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    _MiniMetric(
                      label: 'Shares',
                      value: '${stock.shares}',
                    ),
                    _MiniMetric(
                      label: 'Avg Buy',
                      value: stock.avgBuyPrice!.toStringAsFixed(2),
                    ),
                    _MiniMetric(
                      label: 'True Breakeven',
                      value: breakeven != null
                          ? 'PKR ${breakeven.toStringAsFixed(2)}'
                          : '--',
                    ),
                    _MiniMetric(
                      label: 'Net P&L (after fees)',
                      value: netPnl != null
                          ? '${netPnlPositive ? '+' : ''}PKR ${netPnl.toStringAsFixed(0)}'
                          : '--',
                      valueColor: netPnl == null
                          ? null
                          : (netPnlPositive
                          ? Colors.green.shade700
                          : Colors.red.shade700),
                    ),
                  ],
                ),
              ],

              // Target badges
              if (stock.lowerTarget != null || stock.upperTarget != null) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (stock.lowerTarget != null)
                      _TargetChip(
                        label:
                        'Low ≤ ${stock.lowerTarget!.toStringAsFixed(2)}',
                        hit: stock.lowerTargetHit,
                        color: Colors.red.shade700,
                      ),
                    if (stock.upperTarget != null)
                      _TargetChip(
                        label:
                        'High ≥ ${stock.upperTarget!.toStringAsFixed(2)}',
                        hit: stock.upperTargetHit,
                        color: Colors.green.shade700,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _openEditSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EditStockSheet(stock: stock),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _MiniMetric({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _TargetChip extends StatelessWidget {
  final String label;
  final bool hit;
  final Color color;

  const _TargetChip({
    required this.label,
    required this.hit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: hit ? color.withValues(alpha: 0.16) : Colors.transparent,
        border: Border.all(
          color: hit ? color : Theme.of(context).dividerColor,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        hit ? '$label (HIT)' : label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: hit ? color : Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: hit ? FontWeight.bold : FontWeight.w500,
        ),
      ),
    );
  }
}

class _EditStockSheet extends StatefulWidget {
  final Stock stock;

  const _EditStockSheet({required this.stock});

  @override
  State<_EditStockSheet> createState() => _EditStockSheetState();
}

class _EditStockSheetState extends State<_EditStockSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _avgBuyCtrl;
  late final TextEditingController _sharesCtrl;
  late final TextEditingController _lowerCtrl;
  late final TextEditingController _upperCtrl;
  String? _formError;

  @override
  void initState() {
    super.initState();
    _avgBuyCtrl = TextEditingController(
      text: widget.stock.avgBuyPrice != null && widget.stock.avgBuyPrice! > 0
          ? widget.stock.avgBuyPrice!.toStringAsFixed(2)
          : '',
    );
    _sharesCtrl = TextEditingController(
      text: widget.stock.shares > 0 ? widget.stock.shares.toString() : '',
    );
    _lowerCtrl = TextEditingController(
      text: widget.stock.lowerTarget != null
          ? widget.stock.lowerTarget!.toStringAsFixed(2)
          : '',
    );
    _upperCtrl = TextEditingController(
      text: widget.stock.upperTarget != null
          ? widget.stock.upperTarget!.toStringAsFixed(2)
          : '',
    );
  }

  @override
  void dispose() {
    _avgBuyCtrl.dispose();
    _sharesCtrl.dispose();
    _lowerCtrl.dispose();
    _upperCtrl.dispose();
    super.dispose();
  }

  void _save() {
    setState(() => _formError = null);
    if (!_formKey.currentState!.validate()) return;

    final avgBuy = double.tryParse(_avgBuyCtrl.text.trim());
    final shares = int.tryParse(_sharesCtrl.text.trim()) ?? 0;
    final lower = double.tryParse(_lowerCtrl.text.trim());
    final upper = double.tryParse(_upperCtrl.text.trim());

    final provider = context.read<WatchlistProvider>();
    final err = provider.updateStockDetails(
      symbol: widget.stock.symbol,
      avgBuyPrice: shares > 0 ? avgBuy : null,
      shares: shares,
      lowerTarget: lower,
      upperTarget: upper,
    );

    if (err != null) {
      setState(() => _formError = err);
      return;
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final currentPrice = widget.stock.currentPrice;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Edit ${widget.stock.symbol}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    currentPrice > 0
                        ? 'Live: PKR ${currentPrice.toStringAsFixed(2)}'
                        : 'Live: --',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _avgBuyCtrl,
                      keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Avg Buy Price (PKR)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final raw = v?.trim() ?? '';
                        final shares = int.tryParse(_sharesCtrl.text.trim()) ?? 0;
                        if (shares > 0 && raw.isEmpty) {
                          return 'Required for holding';
                        }
                        if (raw.isNotEmpty &&
                            (double.tryParse(raw) == null ||
                                double.parse(raw) <= 0)) {
                          return 'Invalid price';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _sharesCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Shares (0 = Watch)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final raw = v?.trim() ?? '';
                        if (raw.isEmpty) return null;
                        final parsed = int.tryParse(raw);
                        if (parsed == null || parsed < 0) {
                          return 'Enter 0 or more';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _lowerCtrl,
                      keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Lower Target',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final raw = v?.trim() ?? '';
                        if (raw.isEmpty) return null;
                        final val = double.tryParse(raw);
                        if (val == null || val <= 0) return 'Invalid price';
                        if (currentPrice > 0 && val >= currentPrice) {
                          return 'Must be < ${currentPrice.toStringAsFixed(2)}';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _upperCtrl,
                      keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Upper Target',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final raw = v?.trim() ?? '';
                        if (raw.isEmpty) return null;
                        final val = double.tryParse(raw);
                        if (val == null || val <= 0) return 'Invalid price';
                        if (currentPrice > 0 && val <= currentPrice) {
                          return 'Must be > ${currentPrice.toStringAsFixed(2)}';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              if (_formError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _formError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () {
                      context
                          .read<WatchlistProvider>()
                          .removeStock(widget.stock.symbol);
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Remove'),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save),
                    label: const Text('Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}