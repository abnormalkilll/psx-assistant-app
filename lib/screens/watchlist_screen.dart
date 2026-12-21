import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/watchlist_provider.dart';
import '../services/market_clock.dart';
import '../widgets/stock_card.dart';

class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WatchlistProvider>();
    final stocks = provider.stocks;
    final marketOpen = MarketClock.isMarketOpen();

    return Scaffold(
      appBar: AppBar(
        title: const Text('PSX Assistant'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Chip(
              visualDensity: VisualDensity.compact,
              label: Text(
                marketOpen ? 'OPEN' : 'CLOSED',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: marketOpen
                      ? Colors.green.shade800
                      : Colors.grey.shade700,
                ),
              ),
              backgroundColor: marketOpen
                  ? Colors.green.withValues(alpha: 0.16)
                  : Colors.grey.withValues(alpha: 0.18),
              side: BorderSide.none,
            ),
          ),
          IconButton(
            tooltip: 'Refresh live prices',
            onPressed: provider.isRefreshing ? null : provider.refreshAll,
            icon: provider.isRefreshing
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: provider.refreshAll,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 88),
          children: [
            _PortfolioSummaryCard(provider: provider),
            if (provider.lastError != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Text(
                  'Sync issue: ${provider.lastError}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ),
            if (stocks.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 48,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.candlestick_chart_outlined,
                      size: 56,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Your Watchlist & Portfolio is Empty',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tap + to add a ticker in Watch-Only mode or enter your Avg Buy Price & Shares for full P&L tracking.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...stocks.map((stock) => StockCard(stock: stock)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddStockDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Stock'),
      ),
    );
  }

  void _showAddStockDialog(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _AddStockSheet(),
    );
  }
}

class _PortfolioSummaryCard extends StatelessWidget {
  final WatchlistProvider provider;

  const _PortfolioSummaryCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final netPnl = provider.totalNetPnlPkr;
    final pnlPositive = netPnl >= 0;

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Portfolio Summary',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _editBuyingPower(context, provider),
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Buying Power'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 12,
              childAspectRatio: 2.6,
              children: [
                _SummaryStat(
                  label: 'Total Net Worth',
                  value: 'PKR ${provider.totalNetWorth.toStringAsFixed(0)}',
                ),
                _SummaryStat(
                  label: 'Holdings Value',
                  value:
                  'PKR ${provider.totalHoldingsValue.toStringAsFixed(0)}',
                ),
                _SummaryStat(
                  label: 'Cash Buying Power',
                  value: 'PKR ${provider.buyingPower.toStringAsFixed(0)}',
                ),
                _SummaryStat(
                  label: 'Net PKR P&L',
                  value:
                  '${pnlPositive ? '+' : ''}PKR ${netPnl.toStringAsFixed(0)}',
                  color: netPnl == 0
                      ? null
                      : (pnlPositive
                      ? Colors.green.shade700
                      : Colors.red.shade700),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editBuyingPower(
      BuildContext context,
      WatchlistProvider provider,
      ) async {
    final ctrl = TextEditingController(
      text: provider.buyingPower > 0
          ? provider.buyingPower.toStringAsFixed(0)
          : '',
    );

    final savedValue = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cash Buying Power (PKR)'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: const InputDecoration(
            prefixText: 'PKR ',
            hintText: 'e.g. 25000',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = double.tryParse(ctrl.text.trim()) ?? 0.0;
              Navigator.of(ctx).pop(value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    ctrl.dispose();

    if (savedValue != null) {
      await provider.setBuyingPower(savedValue);
    }
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _SummaryStat({
    required this.label,
    required this.value,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _AddStockSheet extends StatefulWidget {
  const _AddStockSheet();

  @override
  State<_AddStockSheet> createState() => _AddStockSheetState();
}

class _AddStockSheetState extends State<_AddStockSheet> {
  final _formKey = GlobalKey<FormState>();
  final _symbolCtrl = TextEditingController();
  final _avgBuyCtrl = TextEditingController();
  final _sharesCtrl = TextEditingController();
  final _lowerCtrl = TextEditingController();
  final _upperCtrl = TextEditingController();
  bool _isHoldingMode = false;

  @override
  void dispose() {
    _symbolCtrl.dispose();
    _avgBuyCtrl.dispose();
    _sharesCtrl.dispose();
    _lowerCtrl.dispose();
    _upperCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<WatchlistProvider>();
    final navigator = Navigator.of(context);

    await provider.addOrUpdateStock(
      symbol: _symbolCtrl.text.trim().toUpperCase(),
      avgBuyPrice: _isHoldingMode
          ? double.tryParse(_avgBuyCtrl.text.trim())
          : null,
      shares: _isHoldingMode
          ? (int.tryParse(_sharesCtrl.text.trim()) ?? 0)
          : 0,
      lowerTarget: double.tryParse(_lowerCtrl.text.trim()),
      upperTarget: double.tryParse(_upperCtrl.text.trim()),
    );

    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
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
              Text(
                'Add PSX Stock',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Watch Only'),
                    icon: Icon(Icons.visibility_outlined),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Holding'),
                    icon: Icon(Icons.account_balance_wallet_outlined),
                  ),
                ],
                selected: {_isHoldingMode},
                onSelectionChanged: (sel) {
                  setState(() => _isHoldingMode = sel.first);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _symbolCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Ticker Symbol (e.g. MEBL, FFC, MLCF)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Enter a symbol' : null,
              ),
              if (_isHoldingMode) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _avgBuyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Avg Buy Price',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          if (!_isHoldingMode) return null;
                          final val = double.tryParse(v?.trim() ?? '');
                          if (val == null || val <= 0) {
                            return 'Enter valid price';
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
                          labelText: 'Shares',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          if (!_isHoldingMode) return null;
                          final val = int.tryParse(v?.trim() ?? '');
                          if (val == null || val <= 0) {
                            return 'Enter shares';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _lowerCtrl,
                      keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Lower Target (opt)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _upperCtrl,
                      keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Upper Target (opt)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _submit,
                child: const Text('Add to Watchlist'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}