import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_dev/models/dummy_data.dart';
import 'package:app_dev/models/stock.dart';
import 'package:app_dev/widgets/stock_card.dart';

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
static const String _storageKey = 'saved_watchlist_v2';
List<Stock> _stocks = [];
bool _isInitialLoading = true;
Timer? _timer;

@override
void initState() {
super.initState();
_loadSavedWatchlist();
_timer = Timer.periodic(const Duration(seconds: 15), (_) => _refreshPrices());
}

Future<void> _loadSavedWatchlist() async {
final prefs = await SharedPreferences.getInstance();
final savedJsonList = prefs.getStringList(_storageKey) ?? [];

if (mounted) {
setState(() {
_stocks = savedJsonList
.map((item) => Stock.fromJson(jsonDecode(item) as Map<String, dynamic>))
.toList();
_isInitialLoading = false;
});
}

if (_stocks.isNotEmpty) {
await _refreshPrices();
}
}

Future<void> _saveWatchlist() async {
final prefs = await SharedPreferences.getInstance();
await prefs.setStringList(
_storageKey,
_stocks.map((s) => jsonEncode(s.toJson())).toList(),
);
}

Future<void> _refreshPrices() async {
if (_stocks.isEmpty) return;
final liveStocks = await fetchLiveStocks(_stocks);
if (mounted) {
setState(() {
_stocks = liveStocks;
});
await _saveWatchlist();
}
}

Future<void> _showAddStockDialog() async {
final symbolController = TextEditingController();
final avgBuyController = TextEditingController();
bool isChecking = false;
String? errorText;

await showDialog(
context: context,
builder: (dialogContext) {
return StatefulBuilder(
builder: (context, setDialogState) {
return AlertDialog(
title: const Text('Add PSX Stock'),
content: Column(
mainAxisSize: MainAxisSize.min,
children: [
TextField(
controller: symbolController,
textCapitalization: TextCapitalization.characters,
autofocus: true,
decoration: InputDecoration(
labelText: 'Stock Symbol (e.g. MEBL, OGDC)',
border: const OutlineInputBorder(),
errorText: errorText,
),
),
const SizedBox(height: 12),
TextField(
controller: avgBuyController,
keyboardType: const TextInputType.numberWithOptions(decimal: true),
decoration: const InputDecoration(
labelText: 'Avg Buy Price (Optional)',
hintText: 'Leave empty to track daily % change',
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
final avgBuy = double.tryParse(avgBuyController.text.trim());

if (symbol.isEmpty) {
setDialogState(() => errorText = 'Enter a symbol');
return;
}
if (_stocks.any((s) => s.symbol == symbol)) {
setDialogState(() => errorText = '$symbol is already in your watchlist');
return;
}

setDialogState(() {
isChecking = true;
errorText = null;
});

final fetchedStock = await fetchSingleStock(
symbol,
avgBuyPrice: (avgBuy != null && avgBuy > 0) ? avgBuy : null,
);

if (fetchedStock == null) {
setDialogState(() {
isChecking = false;
errorText = 'Symbol "$symbol" not found on PSX';
});
return;
}

if (mounted) {
setState(() {
_stocks.add(fetchedStock);
});
await _saveWatchlist();
}
if (dialogContext.mounted) {
Navigator.pop(dialogContext);
}
},
child: const Text('Add'),
),
],
);
},
);
},
);
}

Future<void> _showEditAvgBuyDialog(int index) async {
final stock = _stocks[index];
final controller = TextEditingController(
text: stock.avgBuyPrice != null ? stock.avgBuyPrice!.toStringAsFixed(2) : '',
);

await showDialog(
context: context,
builder: (dialogContext) {
return AlertDialog(
title: Text('${stock.symbol} Avg Buy Price'),
content: TextField(
controller: controller,
keyboardType: const TextInputType.numberWithOptions(decimal: true),
autofocus: true,
decoration: const InputDecoration(
labelText: 'Average Buy Price (PKR)',
hintText: 'Clear to switch back to daily % change',
border: OutlineInputBorder(),
),
),
actions: [
TextButton(
onPressed: () => Navigator.pop(dialogContext),
child: const Text('Cancel'),
),
FilledButton(
onPressed: () async {
final parsed = double.tryParse(controller.text.trim());
setState(() {
_stocks[index] = Stock(
symbol: stock.symbol,
name: stock.name,
price: stock.price,
dailyChangePercent: stock.dailyChangePercent,
avgBuyPrice: (parsed != null && parsed > 0) ? parsed : null,
);
});
await _saveWatchlist();
if (dialogContext.mounted) {
Navigator.pop(dialogContext);
}
},
child: const Text('Save'),
),
],
);
},
);
}

Widget _buildBody() {
if (_isInitialLoading) {
return const Center(child: CircularProgressIndicator());
}

if (_stocks.isEmpty) {
return const Center(
child: Padding(
padding: EdgeInsets.all(24),
child: Text(
'Your watchlist is empty.\nTap the + button to add a PSX stock.',
textAlign: TextAlign.center,
style: TextStyle(fontSize: 16),
),
),
);
}

return RefreshIndicator(
onRefresh: _refreshPrices,
child: ListView.builder(
itemCount: _stocks.length,
itemBuilder: (context, index) {
final stock = _stocks[index];
return Dismissible(
key: ValueKey(stock.symbol),
direction: DismissDirection.endToStart,
background: Container(
color: Colors.red,
alignment: Alignment.centerRight,
padding: const EdgeInsets.only(right: 24),
child: const Icon(Icons.delete, color: Colors.white),
),
onDismissed: (_) async {
final removedStock = stock;
final removedIndex = index;
setState(() {
_stocks.removeAt(index);
});
await _saveWatchlist();

if (mounted) {
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
content: Text('${removedStock.symbol} removed'),
action: SnackBarAction(
label: 'Undo',
onPressed: () async {
setState(() {
_stocks.insert(removedIndex, removedStock);
});
await _saveWatchlist();
},
),
),
);
}
},
child: InkWell(
onTap: () => _showEditAvgBuyDialog(index),
child: StockCard(stock: stock),
),
);
},
),
);
}

@override
void dispose() {
_timer?.cancel();
super.dispose();
}

@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(
title: const Text('Watchlist'),
actions: [
if (_stocks.isNotEmpty)
IconButton(
icon: const Icon(Icons.refresh),
onPressed: _refreshPrices,
),
],
),
  floatingActionButton: FloatingActionButton(
    onPressed: _showAddStockDialog,
    child: const Icon(Icons.add),
  ),
  body: _buildBody(),
);
}
}