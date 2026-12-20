import 'package:flutter/material.dart';
import '../models/stock.dart';

class StockCard extends StatelessWidget{
  final Stock stock;
  const StockCard({super.key, required this.stock});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final changeColor = stock.isUp ? Colors.green : Colors.red;

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        stock.symbol,
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold
                        )
                    ),
                    const SizedBox(height: 4),
                    Text(
                        stock.name,
                        maxLines: 1,
                        style: TextStyle(
                            fontSize: 13,
                            color: colors.onSurfaceVariant,
                        ),
                      overflow: TextOverflow.ellipsis,
                    )
                  ],
                )
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    stock.price.toStringAsFixed(2),
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600
                    )
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      stock.isUp ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                      color: changeColor,
                    ),
                    Text(
                      '${stock.changePercent.abs().toStringAsFixed(2)}%',
                      style: TextStyle(
                        color: changeColor,
                        fontWeight: FontWeight.w500
                      ),
                    )
                  ],
                )
              ],
            )
          ],
        ),
      ),
    );
  }
}