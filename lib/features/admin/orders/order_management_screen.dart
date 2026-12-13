import 'package:flutter/material.dart';

import '../../../core/services/supabase_data.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/entrance_animation.dart';
import '../../../shared/widgets/language_toggle_button.dart';
import '../../../shared/utils/buyora_text.dart';
import '../../customer/orders/order_repository.dart';

class OrderManagementScreen extends StatefulWidget {
  const OrderManagementScreen({super.key});

  @override
  State<OrderManagementScreen> createState() => _OrderManagementScreenState();
}

class _OrderManagementScreenState extends State<OrderManagementScreen> {
  final _repository = OrderRepository();
  final _search = TextEditingController();
  late final Stream<DataSnapshot> _orders;
  String _status = 'all';
  String? _busyOrder;

  static const _statuses = [
    'pending',
    'processing',
    'shipped',
    'delivered',
    'cancelled',
  ];

  @override
  void initState() {
    super.initState();
    _orders = _repository.watchAllOrders();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(buyoraText(context, 'Order management')),
            actions: const [LanguageToggleButton()]),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText:
                      buyoraText(context, 'Search order number or customer'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _search.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                children: [
                  for (final status in ['all', ..._statuses])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(status == 'all' ? 'All' : _title(status)),
                        selected: _status == status,
                        onSelected: (_) => setState(() => _status = status),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<DataSnapshot>(
                stream: _orders,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const _OrdersMessage(
                      icon: Icons.cloud_off_outlined,
                      title: 'Orders unavailable',
                      message:
                          'Check the Supabase project and administrator permissions.',
                    );
                  }
                  final query = _search.text.trim().toLowerCase();
                  final orders = (snapshot.data?.docs ?? const []).where((doc) {
                    final data = doc.data();
                    final status = data['status'] as String? ?? 'pending';
                    final customer =
                        data['customer'] as Map<String, dynamic>? ?? {};
                    final searchable = [
                      data['orderNumber'],
                      customer['name'],
                      customer['email'],
                      customer['phone'],
                      doc.id,
                    ].join(' ').toLowerCase();
                    return (_status == 'all' || status == _status) &&
                        (query.isEmpty || searchable.contains(query));
                  }).toList(growable: false);
                  if (orders.isEmpty) {
                    return const _OrdersMessage(
                      icon: Icons.receipt_long_outlined,
                      title: 'No matching orders',
                      message: 'Try a different search or status filter.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
                    itemCount: orders.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) => EntranceAnimation(
                      delay:
                          Duration(milliseconds: (index < 6 ? index : 6) * 42),
                      child: _OrderCard(
                        order: orders[index],
                        statuses: _statuses,
                        isBusy: _busyOrder == orders[index].id,
                        onChangeStatus: (status, markPaid) =>
                            _changeStatus(orders[index].id, status, markPaid),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );

  Future<void> _changeStatus(
      String orderId, String status, bool markPaid) async {
    setState(() => _busyOrder = orderId);
    try {
      await _repository.updateStatus(
        orderId: orderId,
        status: status,
        markPaid: markPaid,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(markPaid ? 'Payment recorded.' : 'Order updated.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update the order: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyOrder = null);
    }
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.statuses,
    required this.isBusy,
    required this.onChangeStatus,
  });

  final DataDocument order;
  final List<String> statuses;
  final bool isBusy;
  final Future<void> Function(String status, bool markPaid) onChangeStatus;

  @override
  Widget build(BuildContext context) {
    final data = order.data();
    final customer = data['customer'] as Map<String, dynamic>? ?? {};
    final status = data['status'] as String? ?? 'pending';
    final paymentStatus = data['paymentStatus'] as String? ?? 'unpaid';
    final itemCount = (data['items'] as List?)?.length ?? 0;
    final orderNumber = data['orderNumber'] as String? ?? order.id;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(orderNumber,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          )),
                ),
                if (isBusy)
                  const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  PopupMenuButton<String>(
                    tooltip: buyoraText(context, 'Update order status'),
                    onSelected: (next) => onChangeStatus(next, false),
                    itemBuilder: (context) => [
                      for (final next in _nextStatuses(status, statuses))
                        PopupMenuItem(
                            value: next, child: Text('Mark ${_title(next)}')),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: _statusColor(status).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(_title(status),
                          style: TextStyle(
                            color: _statusColor(status),
                            fontWeight: FontWeight.w700,
                          )),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text((customer['name'] as String?) ?? 'Customer'),
            Text('${customer['phone'] ?? ''} · ${customer['city'] ?? ''}',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                    child: Text('$itemCount items · ${_title(paymentStatus)}')),
                Text(_money(_number(data['total'])),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        )),
              ],
            ),
            if (status == 'delivered' && paymentStatus != 'paid') ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed:
                      isBusy ? null : () => onChangeStatus('delivered', true),
                  icon: const Icon(Icons.payments_outlined),
                  label: Text(buyoraText(context, 'Record payment')),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OrdersMessage extends StatelessWidget {
  const _OrdersMessage(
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
              Icon(icon, size: 40, color: AppTheme.primary),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(message, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

List<String> _nextStatuses(String current, List<String> statuses) =>
    switch (current) {
      'pending' => ['confirmed', 'processing', 'cancelled'],
      'confirmed' => ['processing', 'cancelled'],
      'processing' => ['shipped', 'cancelled'],
      'shipped' => ['delivered'],
      _ => const [],
    }
      ..where(statuses.contains).toList();

String _title(String value) => value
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

double _number(Object? value) => value is num ? value.toDouble() : 0;
String _money(double value) => '\$${value.toStringAsFixed(2)}';
