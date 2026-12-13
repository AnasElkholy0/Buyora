import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/services/supabase_data.dart';
import '../../../shared/widgets/entrance_animation.dart';
import '../../../shared/widgets/language_toggle_button.dart';
import '../../../shared/utils/buyora_text.dart';

class CustomerManagementScreen extends StatefulWidget {
  const CustomerManagementScreen({super.key});

  @override
  State<CustomerManagementScreen> createState() =>
      _CustomerManagementScreenState();
}

class _CustomerManagementScreenState extends State<CustomerManagementScreen> {
  final _search = TextEditingController();
  final _customers = watchTable('profiles',
      orderBy: 'createdAt', descending: true, limit: 100);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(buyoraText(context, 'Customers')),
            actions: const [LanguageToggleButton()]),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: buyoraText(context, 'Search name or email'),
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<DataSnapshot>(
                stream: _customers,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const _CustomerMessage(
                      title: 'Customers unavailable',
                      subtitle:
                          'Check the Supabase project and administrator permissions.',
                    );
                  }
                  final query = _search.text.trim().toLowerCase();
                  final customers =
                      (snapshot.data?.docs ?? const []).where((doc) {
                    final data = doc.data();
                    return data['role'] == 'customer' &&
                        (query.isEmpty ||
                            '${data['name'] ?? ''} ${data['email'] ?? ''}'
                                .toLowerCase()
                                .contains(query));
                  }).toList(growable: false);
                  if (customers.isEmpty) {
                    return const _CustomerMessage(
                      title: 'No customers found',
                      subtitle:
                          'Customer accounts will appear here after registration.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: customers.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final doc = customers[index];
                      final data = doc.data();
                      final name = data['name'] as String? ?? 'Customer';
                      final count = (data['totalOrders'] as num?)?.toInt() ?? 0;
                      final spending =
                          (data['totalSpending'] as num?)?.toDouble() ?? 0;
                      return EntranceAnimation(
                        delay: Duration(
                            milliseconds: (index < 6 ? index : 6) * 42),
                        child: Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  AppTheme.primary.withValues(alpha: 0.12),
                              child: Text(
                                  name.isEmpty ? 'C' : name[0].toUpperCase()),
                            ),
                            title: Text(name),
                            subtitle: Text(
                              '${data['email'] ?? ''}\n$count orders · ${_money(spending)} completed spend',
                            ),
                            isThreeLine: true,
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () =>
                                _showCustomer(context, doc.id, name, data),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      );

  Future<void> _showCustomer(
    BuildContext context,
    String uid,
    String name,
    Map<String, dynamic> profile,
  ) async {
    final orders =
        watchTable('orders', orderBy: 'createdAt', descending: true, limit: 50);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.8,
        child: Column(
          children: [
            ListTile(
              title: Text(name, style: Theme.of(context).textTheme.titleLarge),
              subtitle: Text(profile['email'] as String? ?? ''),
            ),
            ListTile(
              title: Text(buyoraText(context, 'Completed spend')),
              trailing: Text(
                  _money((profile['totalSpending'] as num?)?.toDouble() ?? 0)),
            ),
            const Divider(),
            Expanded(
              child: StreamBuilder<DataSnapshot>(
                stream: orders,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                        child: Text(buyoraText(
                            context, 'Could not load order history.')));
                  }
                  final docs = snapshot.data?.docs
                          .where((doc) => doc.data()['userId'] == uid)
                          .toList() ??
                      const [];
                  if (docs.isEmpty) {
                    return Center(
                        child: Text(buyoraText(context, 'No orders yet.')));
                  }
                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data = doc.data();
                      return ListTile(
                        title: Text(data['orderNumber'] as String? ?? doc.id),
                        subtitle: Text(
                            _title(data['status'] as String? ?? 'pending')),
                        trailing: Text(
                            _money((data['total'] as num?)?.toDouble() ?? 0)),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomerMessage extends StatelessWidget {
  const _CustomerMessage({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.people_outline_rounded,
                  size: 42, color: AppTheme.primary),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(subtitle, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

String _title(String value) =>
    value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';
String _money(double value) => '\$${value.toStringAsFixed(2)}';
