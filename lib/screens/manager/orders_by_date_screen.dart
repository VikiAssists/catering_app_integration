import 'package:catering_app/screens/manager/order_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:catering_app/models/order.dart';
import 'package:catering_app/data/orders_repository.dart';

class OrdersByDateScreen extends StatefulWidget {
  final DateTime date;
  final List<Order> orders;

  const OrdersByDateScreen({
    super.key,
    required this.date,
    required this.orders,
  });

  @override
  State<OrdersByDateScreen> createState() => _OrdersByDateScreenState();
}

class _OrdersByDateScreenState extends State<OrdersByDateScreen> {
  Future<void> _navigateToOrderDetails(Order order) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderDetailsScreen(order: order),
      ),
    );
    // StreamBuilder will handle updates automatically
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
            'Orders - ${widget.date.day}/${widget.date.month}/${widget.date.year}'),
      ),
      body: StreamBuilder<List<Order>>(
        stream: OrdersRepository.instance.watchOrdersForDate(widget.date),
        builder: (ctx, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final orders = snapshot.data ?? [];

          if (orders.isEmpty) {
            return const Center(
              child: Text(
                'No orders for this date',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            itemCount: orders.length,
            itemBuilder: (ctx, i) {
              final o = orders[i];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  title: Text(
                    o.plateTitle,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${o.guestCount} guests Rs. ${o.totalAmount.toStringAsFixed(0)}',
                  ),
                  trailing: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: o.status == OrderStatus.accepted
                          ? Colors.green.withAlpha(50)
                          : o.status == OrderStatus.pending
                              ? Colors.amber.withAlpha(50)
                              : Colors.red.withAlpha(50),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      o.status.name.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: o.status == OrderStatus.accepted
                            ? Colors.green
                            : o.status == OrderStatus.pending
                                ? Colors.amber.shade900
                                : Colors.red,
                      ),
                    ),
                  ),
                  onTap: () => _navigateToOrderDetails(o),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
