import 'package:flutter/material.dart';
import 'package:http/http.dart';
import 'package:provider/provider.dart';
import 'package:app_dev/models/stock.dart';
import 'package:app_dev/providers/watchlist_provider.dart';
import 'package:app_dev/widgets/stock_card.dart';

class WatchlistScreen extends StatelessWidget {
const WatchlistScreen({super.key});

Future<void> _showAddStockDialog(BuildContext context) async {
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
setDialogState(() {
isChecking = true;
errorText = null;
});

final avgBuy = double.tryParse(avgBuyController.text.trim());
final error = await context.read<WatchlistProvider>().addStock(
symbolController.text,
avgBuy: avgBuy,
);

if (error != null) {
setDialogState(() {
isChecking = false;
errorText = error;
});
return;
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

// STEP 5: Modal bottom sheet with lower < current < upper validation
void _showEditBottomSheet(BuildContext context, int index, Stock stock) {
final formKey = GlobalKey<FormState>();
final avgController = TextEditingController(
text: stock.avgBuyPrice != null ? stock.avgBuyPrice!.toStringAsFixed(2) : '',
);
final lowerController = TextEditingController(
text: stock.lowerTarget != null ? stock.lowerTarget!.toStringAsFixed(2) : '',
);
final upperController = TextEditingController(
text: stock.upperTarget != null ? stock.upperTarget!.toStringAsFixed(2) : '',
);

showModalBottomSheet(
context: context,
isScrollControlled: true,
builder: (sheetContext) {
return Padding(
padding: EdgeInsets.only(
left: 20,
right: 20,
top: 20,
bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
),
child: Form(
key: formKey,
child: Column(
mainAxisSize: MainAxisSize.min,
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
Text(
'${stock.symbol} Settings (Current: PKR ${stock.price.toStringAsFixed(2)})',
style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
),
const SizedBox(height: 14),
TextFormField(
controller: avgController,
keyboardType: const TextInputType.numberWithOptions(decimal: true),
decoration: const InputDecoration(
labelText: 'Avg Buy Price (Optional)',
border: OutlineInputBorder(),
),
),
const SizedBox(height: 12),
TextFormField(
controller: lowerController,
keyboardType: const TextInputType.numberWithOptions(decimal: true),
decoration: const InputDecoration(
labelText: 'Lower Target / Stop-Loss (Optional)',
border: OutlineInputBorder(),
),
validator: (val) {
if (val == null || val.trim().isEmpty) return null;
final parsed = double.tryParse(val.trim());
if (parsed == null || parsed <= 0) return 'Enter a valid price';
if (stock.price > 0 && parsed >= stock.price) {
return 'Lower target must be < current (${stock.price.toStringAsFixed(2)})';
}
return null;
},
),
const SizedBox(height: 12),
TextFormField(
controller: upperController,
keyboardType: const TextInputType.numberWithOptions(decimal: true),
decoration: const InputDecoration(
labelText: 'Upper Target (Optional)',
border: OutlineInputBorder(),
),
validator: (val) {
if (val == null || val.trim().isEmpty) return null;
final parsed = double.tryParse(val.trim());
if (parsed == null || parsed <= 0) return 'Enter a valid price';
if (stock.price > 0 && parsed <= stock.price) {
return 'Upper target must be > current (${stock.price.toStringAsFixed(2)})';
}
return null;
},
),
const SizedBox(height: 16),
FilledButton(
onPressed: () async {
if (!formKey.currentState!.validate()) return;
final avg = double.tryParse(avgController.text.trim());
final lower = double.tryParse(lowerController.text.trim());
final upper = double.tryParse(upperController.text.trim());

await context.read<WatchlistProvider>().updateStockSettings(
index,
avgBuy: (avg != null && avg > 0) ? avg : null,
lowerTarget: (lower != null && lower > 0) ? lower : null,
upperTarget: (upper != null && upper > 0) ? upper : null,
);
if (sheetContext.mounted) Navigator.pop(sheetContext);
},
child: const Text('Save Targets'),
),
],
),
),
);
},
);
}

@override
Widget build(BuildContext context) {
final provider = context.watch<WatchlistProvider>();
final stocks = provider.stocks;

return Scaffold(
appBar: AppBar(
title: Row(
children: [
const Text('Watchlist'),
const SizedBox(width: 8),
Container(
padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
decoration: BoxDecoration(
color: provider.isMarketOpen ? Colors.green : Colors.grey.shade700,
borderRadius: BorderRadius.circular(12),
),
child: Text(
provider.isMarketOpen ? 'OPEN' : 'CLOSED',
style: const TextStyle(
fontSize: 11,
color: Colors.white,
fontWeight: FontWeight.bold,
),
),
),
],
),
actions: [
if (stocks.isNotEmpty)
IconButton(
icon: const Icon(Icons.refresh),
onPressed: () => provider.refreshPrices(),
),
],
),
floatingActionButton: FloatingActionButton(
onPressed: () => _showAddStockDialog(context),
child: const Icon(Icons.add),
),
body: provider.isInitialLoading
? const Center(child: CircularProgressIndicator())
: stocks.isEmpty
? const Center(
child: Padding(
padding: EdgeInsets.all(24),
child: Text(
'Your watchlist is empty.\nTap the + button to add a PSX stock.',
textAlign: TextAlign.center,
style: TextStyle(fontSize: 16),
),
),
)
: RefreshIndicator(
  onRefresh: () => provider.refreshPrices(),
  child: ListView.builder(
    itemCount: stocks.length,
    itemBuilder: (context, index) {
      final stock = stocks[index];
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
          final removed = await provider.removeAt(index);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${removed.symbol} removed'),
                action: SnackBarAction(
                  label: 'Undo',
                  onPressed: () => provider.insertAt(index, removed),
                ),
              ),
            );
          }
        },
        child: InkWell(
          onTap: () => _showEditBottomSheet(context, index, stock),
          child: StockCard(stock: stock),
        ),
      );
    },
  ),
),
);
}
}