import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/dummy_data.dart';
import '../providers/watchlist_provider.dart';
import '../services/psx_calculator.dart';

class ToolsJournalScreen extends StatefulWidget {
  const ToolsJournalScreen({super.key});

  @override
  State<ToolsJournalScreen> createState() => _ToolsJournalScreenState();
}

class _ToolsJournalScreenState extends State<ToolsJournalScreen> {
  final _buyingPowerCtrl = TextEditingController();
  final _tickerCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  bool _fetchingPrice = false;
  String? _fetchError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final bp = context.read<WatchlistProvider>().buyingPower;
      if (bp > 0 && _buyingPowerCtrl.text.isEmpty) {
        _buyingPowerCtrl.text = bp.toStringAsFixed(0);
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _buyingPowerCtrl.dispose();
    _tickerCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchLivePrice() async {
    final symbol = _tickerCtrl.text.trim().toUpperCase();
    if (symbol.isEmpty) {
      setState(() => _fetchError = 'Enter a ticker symbol first.');
      return;
    }

    setState(() {
      _fetchingPrice = true;
      _fetchError = null;
    });

    try {
      final stock = await fetchSingleStock(symbol);
      if (stock!.currentPrice > 0) {
        _priceCtrl.text = stock!.currentPrice.toStringAsFixed(2);
      } else {
        _fetchError = 'Could not read price for $symbol.';
      }
    } catch (e) {
      _fetchError = 'Fetch failed: $e';
    } finally {
      if (mounted) {
        setState(() => _fetchingPrice = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<WatchlistProvider>();

    final buyingPower = double.tryParse(_buyingPowerCtrl.text.trim()) ?? 0.0;
    final price = double.tryParse(_priceCtrl.text.trim()) ?? 0.0;
    final maxShares = PsxCalculator.maxAffordableShares(buyingPower, price);
    final breakeven =
    maxShares > 0 ? PsxCalculator.trueBreakeven(price, maxShares) : 0.0;
    final estFees = maxShares > 0
        ? PsxCalculator.roundTripFees(price, breakeven, maxShares)
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tools & Trade Journal'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 88),
        children: [
          // Position Sizer Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'PSX Position Sizer',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _buyingPowerCtrl,
                    keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Buying Power (PKR)',
                      prefixText: 'PKR ',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _tickerCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Ticker (optional)',
                            hintText: 'e.g. MEBL',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonalIcon(
                        onPressed: _fetchingPrice ? null : _fetchLivePrice,
                        icon: _fetchingPrice
                            ? const SizedBox(
                          width: 16,
                          height: 16,
                          child:
                          CircularProgressIndicator(strokeWidth: 2),
                        )
                            : const Icon(Icons.cloud_download_outlined),
                        label: const Text('Fetch'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _priceCtrl,
                    keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Stock Price (PKR)',
                      prefixText: 'PKR ',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (_fetchError != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _fetchError!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                  const Divider(height: 22),
                  _ResultRow(
                    label: 'Max Affordable Shares',
                    value: '$maxShares',
                    bold: true,
                  ),
                  const SizedBox(height: 6),
                  _ResultRow(
                    label: 'True Breakeven Price',
                    value: maxShares > 0
                        ? 'PKR ${breakeven.toStringAsFixed(2)}'
                        : '--',
                  ),
                  const SizedBox(height: 6),
                  _ResultRow(
                    label: 'Est. Round-Trip Fees',
                    value: maxShares > 0
                        ? 'PKR ${estFees.toStringAsFixed(2)}'
                        : '--',
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Trade Journal Header
          Row(
            children: [
              Expanded(
                child: Text(
                  'Trade Journal',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _showAddJournalSheet(context),
                icon: const Icon(Icons.add),
                label: const Text('Log Trade'),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Cumulative Journal Net P&L
          Card(
            color: theme.colorScheme.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Cumulative Journal Net P&L',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    '${provider.cumulativeJournalNetPnl >= 0 ? '+' : ''}PKR ${provider.cumulativeJournalNetPnl.toStringAsFixed(2)}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: provider.cumulativeJournalNetPnl >= 0
                          ? Colors.green.shade700
                          : Colors.red.shade700,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 8),

          if (provider.journal.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text('No completed trades logged yet.'),
              ),
            )
          else
            ...provider.journal.map((entry) {
              final positive = entry.netPnlPkr >= 0;
              final dateStr =
                  '${entry.date.year}-${entry.date.month.toString().padLeft(2, '0')}-${entry.date.day.toString().padLeft(2, '0')}';

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  title: Text(
                    '${entry.symbol}  •  ${entry.shares} sh',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '$dateStr  |  Buy ${entry.buyPrice.toStringAsFixed(2)} → Sell ${entry.sellPrice.toStringAsFixed(2)}'
                        '${entry.reason.isNotEmpty ? '\n${entry.reason}' : ''}',
                  ),
                  isThreeLine: entry.reason.isNotEmpty,
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${positive ? '+' : ''}${entry.netPnlPkr.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: positive
                              ? Colors.green.shade700
                              : Colors.red.shade700,
                        ),
                      ),
                      const Text('PKR net', style: TextStyle(fontSize: 10)),
                    ],
                  ),
                  onLongPress: () => provider.deleteJournalEntry(entry.id),
                ),
              );
            }),
        ],
      ),
    );
  }

  void _showAddJournalSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _AddJournalSheet(),
    );
  }
}

class _ResultRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _ResultRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.bold : FontWeight.w600,
            fontSize: bold ? 16 : 14,
          ),
        ),
      ],
    );
  }
}

class _AddJournalSheet extends StatefulWidget {
  const _AddJournalSheet();

  @override
  State<_AddJournalSheet> createState() => _AddJournalSheetState();
}

class _AddJournalSheetState extends State<_AddJournalSheet> {
  final _formKey = GlobalKey<FormState>();
  final _symbolCtrl = TextEditingController();
  final _buyCtrl = TextEditingController();
  final _sellCtrl = TextEditingController();
  final _sharesCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  @override
  void dispose() {
    _symbolCtrl.dispose();
    _buyCtrl.dispose();
    _sellCtrl.dispose();
    _sharesCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final buy = double.parse(_buyCtrl.text.trim());
    final sell = double.parse(_sellCtrl.text.trim());
    final shares = int.parse(_sharesCtrl.text.trim());
    final netPnl = PsxCalculator.netPnl(buy, sell, shares);

    final entry = TradeJournalEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      date: _selectedDate,
      symbol: _symbolCtrl.text.trim().toUpperCase(),
      buyPrice: buy,
      sellPrice: sell,
      shares: shares,
      netPnlPkr: netPnl,
      reason: _reasonCtrl.text.trim(),
    );

    await context.read<WatchlistProvider>().addJournalEntry(entry);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final dateStr =
        '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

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
                'Log Completed Trade',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _symbolCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Ticker',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Required'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(dateStr),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _buyCtrl,
                      keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Buy Price',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final val = double.tryParse(v?.trim() ?? '');
                        return (val == null || val <= 0) ? 'Invalid' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _sellCtrl,
                      keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Sell Price',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final val = double.tryParse(v?.trim() ?? '');
                        return (val == null || val <= 0) ? 'Invalid' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _sharesCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Shares',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final val = int.tryParse(v?.trim() ?? '');
                        return (val == null || val <= 0) ? 'Invalid' : null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _reasonCtrl,
                decoration: const InputDecoration(
                  labelText: 'Reason / Setup Notes',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _save,
                child: const Text('Save Trade'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}