import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/supabase_data.dart';
import '../../../shared/widgets/entrance_animation.dart';
import '../../../shared/utils/buyora_text.dart';
import '../../../shared/utils/buyora_catalog_text.dart';
import 'order_repository.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  late final Stream<DataSnapshot> _orders;

  @override
  void initState() {
    super.initState();
    _orders = OrderRepository().watchMyOrders();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(buyoraText(context, 'My orders'))),
        body: StreamBuilder<DataSnapshot>(
          stream: _orders,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return const _OrdersEmpty(
                icon: Icons.cloud_off_outlined,
                title: 'Orders unavailable',
                message: 'Check your connection and Supabase permissions.',
              );
            }
            final orders = snapshot.data?.docs ?? const [];
            if (orders.isEmpty) {
              return const _OrdersEmpty(
                icon: Icons.receipt_long_outlined,
                title: 'No orders yet',
                message: 'Your orders will appear here after checkout.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final order = orders[index];
                final data = order.data();
                final status = data['status'] as String? ?? 'pending';
                final itemCount = (data['items'] as List?)?.length ?? 0;
                return EntranceAnimation(
                  delay: Duration(milliseconds: (index < 6 ? index : 6) * 42),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: CircleAvatar(
                        backgroundColor:
                            _statusColor(status).withValues(alpha: 0.13),
                        child: Icon(_statusIcon(status),
                            color: _statusColor(status)),
                      ),
                      title: Text((data['orderNumber'] as String?) ?? order.id),
                      subtitle:
                          Text('$itemCount items · ${_prettyStatus(status)}'),
                      trailing: Text(_money(_number(data['total']))),
                      onTap: () => context.push('/customer/order/${order.id}'),
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
}

class CustomerOrderDetailsScreen extends StatelessWidget {
  const CustomerOrderDetailsScreen({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(buyoraText(context, 'Order details'))),
        body: StreamBuilder<DataDocument?>(
          stream: OrderRepository().watchOrder(orderId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError ||
                !snapshot.hasData ||
                snapshot.data == null) {
              return const _OrdersEmpty(
                icon: Icons.receipt_long_outlined,
                title: 'Order unavailable',
                message: 'This order could not be loaded.',
              );
            }
            final order = snapshot.data!.data();
            final history = (order['statusHistory'] as List?) ?? const [];
            final items = (order['items'] as List?) ?? const [];
            final status = order['status'] as String? ?? 'pending';
            final address =
                order['customer'] as Map<String, dynamic>? ?? const {};
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text((order['orderNumber'] as String?) ?? snapshot.data!.id,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        )),
                const SizedBox(height: 6),
                Text('Current status: ${_prettyStatus(status)}'),
                const SizedBox(height: 18),
                _DeliveryProgress(status: status),
                const SizedBox(height: 14),
                _DetailCard(
                  title: 'Delivery',
                  children: [
                    Text(address['name'] as String? ?? ''),
                    Text(address['phone'] as String? ?? ''),
                    Text(
                        '${address['address'] ?? ''}, ${address['city'] ?? ''}'),
                  ],
                ),
                const SizedBox(height: 14),
                _DetailCard(
                  title: 'Items',
                  children: [
                    for (final item in items.whereType<Map>())
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                                child: Text(
                                    '${buyoraProductName(context, item['title'] as String? ?? 'Product')} × ${item['quantity'] ?? 0}')),
                            Text(_money(_number(item['unitPriceMinor']) *
                                _number(item['quantity']) /
                                100)),
                          ],
                        ),
                      ),
                    const Divider(),
                    _PriceRow(
                        label: 'Subtotal', value: _number(order['subtotal'])),
                    _PriceRow(
                        label: 'Discount', value: -_number(order['discount'])),
                    _PriceRow(
                        label: 'Delivery',
                        value: _number(order['deliveryFee'])),
                    _PriceRow(
                        label: 'Total',
                        value: _number(order['total']),
                        bold: true),
                  ],
                ),
                const SizedBox(height: 14),
                _DetailCard(
                  title: 'Status history',
                  children: [
                    for (final event in history.whereType<Map>())
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                            _statusIcon(
                                event['status'] as String? ?? 'pending'),
                            color: _statusColor(
                                event['status'] as String? ?? 'pending')),
                        title: Text(_prettyStatus(
                            event['status'] as String? ?? 'pending')),
                        subtitle: Text(_date(event['changedAt'])),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      );
}

class _DeliveryProgress extends StatelessWidget {
  const _DeliveryProgress({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    const steps = ['Placed', 'Preparing', 'On the way', 'Delivered'];
    final activeStep = switch (status) {
      'processing' => 1,
      'shipped' => 2,
      'delivered' => 3,
      _ => 0,
    };
    final cancelled = status == 'cancelled';
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 17, 16, 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              cancelled ? 'Order update' : 'Delivery journey',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 18),
            if (cancelled)
              Row(
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: Color(0xFFD94F45)),
                  const SizedBox(width: 9),
                  Expanded(
                      child: Text(buyoraText(
                          context, 'This order has been cancelled.'))),
                ],
              )
            else ...[
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: activeStep / (steps.length - 1)),
                duration: AppMotion.route,
                curve: AppMotion.easing,
                builder: (context, progress, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 4,
                    backgroundColor: AppTheme.softGray.withValues(alpha: 0.22),
                    color: AppTheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 13),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var index = 0; index < steps.length; index++)
                    Expanded(
                      child: Column(
                        children: [
                          AnimatedContainer(
                            duration: AppMotion.standard,
                            width: 27,
                            height: 27,
                            decoration: BoxDecoration(
                              color: index <= activeStep
                                  ? AppTheme.primary
                                  : AppTheme.softGray.withValues(alpha: 0.18),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              index <= activeStep
                                  ? Icons.check_rounded
                                  : Icons.circle,
                              size: index <= activeStep ? 16 : 7,
                              color: index <= activeStep
                                  ? Colors.white
                                  : AppTheme.softGray,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            steps[index],
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  fontSize: 9,
                                  color: index <= activeStep
                                      ? Theme.of(context).colorScheme.onSurface
                                      : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                  fontWeight: index == activeStep
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      )),
              const SizedBox(height: 10),
              ...children,
            ],
          ),
        ),
      );
}

class _PriceRow extends StatelessWidget {
  const _PriceRow(
      {required this.label, required this.value, this.bold = false});

  final String label;
  final double value;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(_money(value),
                style: TextStyle(
                    fontWeight: bold ? FontWeight.w700 : FontWeight.normal)),
          ],
        ),
      );
}

class _OrdersEmpty extends StatelessWidget {
  const _OrdersEmpty(
      {required this.icon, required this.title, required this.message});

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 42, color: AppTheme.primary),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(message, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

String _prettyStatus(String status) => status
    .split('_')
    .map((part) =>
        part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}')
    .join(' ');

Color _statusColor(String status) => switch (status) {
      'delivered' => AppTheme.primary,
      'cancelled' => const Color(0xFFD94F45),
      'shipped' => AppTheme.softGray,
      'processing' => AppTheme.primary,
      _ => AppTheme.primary,
    };

IconData _statusIcon(String status) => switch (status) {
      'delivered' => Icons.check_circle_outline,
      'cancelled' => Icons.cancel_outlined,
      'shipped' => Icons.local_shipping_outlined,
      'processing' => Icons.sync_rounded,
      _ => Icons.pending_actions_rounded,
    };

double _number(Object? value) => value is num ? value.toDouble() : 0;
String _money(double value) => '\$${value.toStringAsFixed(2)}';
String _date(Object? value) {
  final date = value is DateTime ? value : DateTime.tryParse('$value');
  if (date == null) return 'Just now';
  return '${date.day}/${date.month}/${date.year} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}
