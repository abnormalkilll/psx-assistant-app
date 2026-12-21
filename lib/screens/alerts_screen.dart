import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/watchlist_provider.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WatchlistProvider>();
    final allAlerts = [...provider.alerts]
      ..sort((a, b) {
        final aTime = a.triggeredAt ?? a.createdAt;
        final bTime = b.triggeredAt ?? b.createdAt;
        return bTime.compareTo(aTime);
      });

    final filtered = _query.isEmpty
        ? allAlerts
        : allAlerts
        .where((a) => a.symbol.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Price Alerts'),
        actions: [
          if (provider.triggeredAlerts.isNotEmpty)
            IconButton(
              tooltip: 'Clear triggered alerts',
              onPressed: provider.clearTriggeredAlerts,
              icon: const Icon(Icons.cleaning_services_outlined),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search symbol...',
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _query = '');
                  },
                )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
              child: Text('No alerts found. Tap + to create a rule.'),
            )
                : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 88),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final alert = filtered[index];
                final isGte = alert.operator == AlertOperator.gte;
                final ruleLabel = isGte
                    ? 'Target >= PKR ${alert.targetPrice.toStringAsFixed(2)}'
                    : 'Stop-Loss <= PKR ${alert.targetPrice.toStringAsFixed(2)}';
                final time = alert.triggeredAt ?? alert.createdAt;
                final timeStr =
                    '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')} '
                    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    leading: Icon(
                      alert.isTriggered
                          ? Icons.notifications_active
                          : Icons.notifications_none,
                      color: alert.isTriggered
                          ? (isGte
                          ? Colors.green.shade700
                          : Colors.red.shade700)
                          : null,
                    ),
                    title: Text(
                      '${alert.symbol}  •  $ruleLabel',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      alert.isTriggered
                          ? 'TRIGGERED at PKR ${alert.triggeredPrice?.toStringAsFixed(2) ?? '--'}  •  $timeStr'
                          : 'ACTIVE  •  $timeStr',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => provider.deleteAlert(alert.id),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateAlertDialog(context),
        icon: const Icon(Icons.add_alert),
        label: const Text('New Alert'),
      ),
    );
  }

  void _showCreateAlertDialog(BuildContext context) {
    final symbolCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    AlertOperator op = AlertOperator.gte;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Create Alert Rule'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: symbolCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Ticker Symbol (e.g. MEBL)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<AlertOperator>(
                value: op,
                decoration: const InputDecoration(
                  labelText: 'Condition',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: AlertOperator.gte,
                    child: Text('Target >='),
                  ),
                  DropdownMenuItem(
                    value: AlertOperator.lte,
                    child: Text('Stop-Loss <='),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) setDialogState(() => op = val);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: priceCtrl,
                keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Price (PKR)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final sym = symbolCtrl.text.trim().toUpperCase();
                final price = double.tryParse(priceCtrl.text.trim());
                if (sym.isEmpty || price == null || price <= 0) return;

                context.read<WatchlistProvider>().addAlertRule(
                  symbol: sym,
                  operator: op,
                  targetPrice: price,
                );
                Navigator.of(ctx).pop();
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}