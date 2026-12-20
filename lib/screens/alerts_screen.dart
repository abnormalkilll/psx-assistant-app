import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_dev/models/dummy_data.dart';

class PriceAlert {
  final String id;
  final String symbol;
  final double targetPrice;
  final bool isAbove;
  final double? currentPrice;

  const PriceAlert({
    required this.id,
    required this.symbol,
    required this.targetPrice,
    required this.isAbove,
    this.currentPrice,
  });

  bool get isTriggered {
    if (currentPrice == null || currentPrice! <= 0) return false;
    return isAbove ? currentPrice! >= targetPrice : currentPrice! <= targetPrice;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'symbol': symbol,
    'targetPrice': targetPrice,
    'isAbove': isAbove,
    'currentPrice': currentPrice,
  };

  factory PriceAlert.fromJson(Map<String, dynamic> json) => PriceAlert(
    id: json['id'] as String,
    symbol: json['symbol'] as String,
    targetPrice: (json['targetPrice'] as num).toDouble(),
    isAbove: json['isAbove'] as bool,
    currentPrice: (json['currentPrice'] as num?)?.toDouble(),
  );
}

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
static const String _alertsKey = 'saved_price_alerts_v1';
final TextEditingController _searchController = TextEditingController();
List<PriceAlert> _alerts = [];
String _searchQuery = '';
bool _isLoading = true;
Timer? _timer;

@override
void initState() {
super.initState();
_loadAlerts();
_timer = Timer.periodic(const Duration(seconds: 20), (_) => _checkAlerts());
}

Future<void> _loadAlerts() async {
final prefs = await SharedPreferences.getInstance();
final rawList = prefs.getStringList(_alertsKey) ?? [];

if (mounted) {
setState(() {
_alerts = rawList
.map((e) => PriceAlert.fromJson(jsonDecode(e) as Map<String, dynamic>))
.toList();
_isLoading = false;
});
}
if (_alerts.isNotEmpty) {
await _checkAlerts();
}
}

Future<void> _saveAlerts() async {
final prefs = await SharedPreferences.getInstance();
await prefs.setStringList(
_alertsKey,
_alerts.map((a) => jsonEncode(a.toJson())).toList(),
);
}

Future<void> _checkAlerts() async {
if (_alerts.isEmpty) return;

final updated = await Future.wait(
_alerts.map((alert) async {
final stock = await fetchSingleStock(alert.symbol);
return PriceAlert(
id: alert.id,
symbol: alert.symbol,
targetPrice: alert.targetPrice,
isAbove: alert.isAbove,
currentPrice: stock?.price ?? alert.currentPrice,
);
}),
);

if (mounted) {
setState(() => _alerts = updated);
await _saveAlerts();
}
}

Future<void> _showAddAlertDialog() async {
final symbolController = TextEditingController();
final priceController = TextEditingController();
bool isAbove = true;
bool isChecking = false;
String? errorText;

await showDialog(
context: context,
builder: (dialogContext) {
return StatefulBuilder(
builder: (context, setDialogState) {
return AlertDialog(
title: const Text('New Price Alert'),
content: Column(
mainAxisSize: MainAxisSize.min,
children: [
TextField(
controller: symbolController,
textCapitalization: TextCapitalization.characters,
autofocus: true,
decoration: InputDecoration(
labelText: 'PSX Symbol (e.g. MEBL)',
border: const OutlineInputBorder(),
errorText: errorText,
),
),
const SizedBox(height: 12),
SegmentedButton<bool>(
segments: const [
ButtonSegment(value: true, label: Text('Target (≥)')),
ButtonSegment(value: false, label: Text('Stop-Loss (≤)')),
],
selected: {isAbove},
onSelectionChanged: (val) {
setDialogState(() => isAbove = val.first);
},
),
const SizedBox(height: 12),
TextField(
controller: priceController,
keyboardType: const TextInputType.numberWithOptions(decimal: true),
decoration: const InputDecoration(
labelText: 'Alert Price (PKR)',
border: OutlineInputBorder(),
),
),
if (isChecking) ...[
const SizedBox(height: 16),
const LinearProgressIndicator(),
],
],
),
actions: [
TextButton(
onPressed: isChecking ? null : () => Navigator.pop(dialogContext),
child: const Text('Cancel'),
),
FilledButton(
onPressed: isChecking
? null
: () async {
final symbol = symbolController.text.trim().toUpperCase();
final target = double.tryParse(priceController.text.trim());

if (symbol.isEmpty) {
setDialogState(() => errorText = 'Enter a symbol');
return;
}
if (target == null || target <= 0) {
setDialogState(() => errorText = 'Enter a valid price');
return;
}

setDialogState(() {
isChecking = true;
errorText = null;
});

final stock = await fetchSingleStock(symbol);
if (stock == null) {
setDialogState(() {
isChecking = false;
errorText = 'Symbol "$symbol" not found on PSX';
});
return;
}

final newAlert = PriceAlert(
id: DateTime.now().millisecondsSinceEpoch.toString(),
symbol: symbol,
targetPrice: target,
isAbove: isAbove,
currentPrice: stock.price,
);

if (mounted) {
setState(() => _alerts.add(newAlert));
await _saveAlerts();
}
if (dialogContext.mounted) {
Navigator.pop(dialogContext);
}
},
child: const Text('Save Alert'),
),
],
);
},
);
},
);
}

@override
void dispose() {
_timer?.cancel();
_searchController.dispose();
super.dispose();
}

@override
Widget build(BuildContext context) {
final filteredAlerts = _alerts.where((a) {
final q = _searchQuery.toLowerCase();
final status = a.isTriggered ? 'triggered' : 'active';
return a.symbol.toLowerCase().contains(q) || status.contains(q);
}).toList();

return Scaffold(
appBar: AppBar(
title: const Text('Alerts'),
actions: [
if (_alerts.isNotEmpty)
IconButton(
icon: const Icon(Icons.refresh),
onPressed: _checkAlerts,
),
],
),
floatingActionButton: FloatingActionButton(
onPressed: _showAddAlertDialog,
child: const Icon(Icons.add_alert),
),
body: _isLoading
? const Center(child: CircularProgressIndicator())
: _alerts.isEmpty
? const Center(
child: Padding(
padding: EdgeInsets.all(24),
child: Text(
'No price alerts set.\nTap the bell button to add a target or stop-loss alert.',
textAlign: TextAlign.center,
style: TextStyle(fontSize: 16),
),
),
)
: Column(
children: [
Padding(
padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
child: TextField(
controller: _searchController,
decoration: InputDecoration(
hintText: 'Search by symbol or status (active/triggered)...',
prefixIcon: const Icon(Icons.search),
suffixIcon: _searchQuery.isNotEmpty
? IconButton(
icon: const Icon(Icons.clear),
onPressed: () {
_searchController.clear();
setState(() => _searchQuery = '');
},
)
: null,
border: const OutlineInputBorder(),
isDense: true,
),
  onChanged: (val) => setState(() => _searchQuery = val),
),
),
  Expanded(
    child: RefreshIndicator(
      onRefresh: _checkAlerts,
      child: filteredAlerts.isEmpty
          ? ListView(
        children: const [
          SizedBox(height: 120),
          Center(child: Text('No matching alerts found.')),
        ],
      )
          : ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: filteredAlerts.length,
        itemBuilder: (context, index) {
          final alert = filteredAlerts[index];
          final triggered = alert.isTriggered;
          final badgeColor = triggered
              ? (alert.isAbove ? Colors.green : Colors.red)
              : Colors.grey;
          return Dismissible(
            key: ValueKey(alert.id),
            direction: DismissDirection.endToStart,
            background: Container(
              color: Colors.red,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 24),
              child: const Icon(Icons.delete, color: Colors.white),
            ),
            onDismissed: (_) async {
              setState(() {
                _alerts.removeWhere((item) => item.id == alert.id);
              });
              await _saveAlerts();
            },
            child: Card(
              child: ListTile(
                leading: Icon(
                  triggered
                      ? Icons.notifications_active
                      : Icons.notifications_none,
                  color: badgeColor,
                ),
                title: Text(
                  '${alert.symbol}  ${alert.isAbove ? '≥' : '≤'}  PKR ${alert.targetPrice.toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  alert.currentPrice != null
                      ? 'Current: PKR ${alert.currentPrice!.toStringAsFixed(2)}'
                      : 'Checking live price...',
                ),
                trailing: Chip(
                  label: Text(
                    triggered ? 'TRIGGERED' : 'ACTIVE',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                  backgroundColor: badgeColor,
                ),
              ),
            ),
          );
        },
      ),
    ),
  ),
],
),
);
}
}