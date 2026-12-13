import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/brand_mark.dart';
import '../../../shared/widgets/entrance_animation.dart';
import '../../../shared/widgets/language_toggle_button.dart';
import '../../../shared/utils/buyora_text.dart';
import 'dashboard_repository.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late Future<DashboardSnapshot> _snapshot;

  @override
  void initState() {
    super.initState();
    _snapshot = DashboardRepository().getSnapshot();
  }

  void _refreshDashboard() {
    setState(() => _snapshot = DashboardRepository().getSnapshot());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              const BrandMark(size: 36),
              const SizedBox(width: 10),
              Text(buyoraText(context, 'Buyora Studio')),
            ],
          ),
          actions: [
            const LanguageToggleButton(),
            IconButton(
              tooltip: buyoraText(context, 'Refresh dashboard'),
              onPressed: _refreshDashboard,
              icon: const Icon(Icons.refresh_rounded),
            ),
            PopupMenuButton<String>(
              tooltip: buyoraText(context, 'Admin tools'),
              onSelected: (path) => context.push(path),
              itemBuilder: (context) => [
                PopupMenuItem(
                    value: '/admin/products',
                    child: Text(buyoraText(context, 'Products'))),
                PopupMenuItem(
                    value: '/admin/categories',
                    child: Text(buyoraText(context, 'Categories'))),
                PopupMenuItem(
                    value: '/admin/orders',
                    child: Text(buyoraText(context, 'Orders'))),
                PopupMenuItem(
                    value: '/admin/customers',
                    child: Text(buyoraText(context, 'Customers'))),
                PopupMenuItem(
                    value: '/admin/inventory',
                    child: Text(buyoraText(context, 'Inventory'))),
                PopupMenuItem(
                    value: '/admin/profile',
                    child: Text(buyoraText(context, 'Profile & theme'))),
              ],
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: FutureBuilder<DashboardSnapshot>(
          future: _snapshot,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return const _DashboardEmpty(
                icon: Icons.cloud_off_outlined,
                title: 'Dashboard unavailable',
                subtitle:
                    'Check the Supabase project and administrator permissions.',
              );
            }
            final data = snapshot.data!;
            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 800;
                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const EntranceAnimation(child: _DashboardHero()),
                    const SizedBox(height: 24),
                    Text(
                      buyoraText(context, 'STORE PULSE'),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: wide ? 3 : 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: wide ? 1.9 : 1.35,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        EntranceAnimation(
                          child: _StatCard(
                            title: 'Recognized revenue',
                            value: _money(data.revenue),
                            icon: Icons.payments_outlined,
                            color: AppTheme.primary,
                          ),
                        ),
                        EntranceAnimation(
                          delay: const Duration(milliseconds: 55),
                          child: _StatCard(
                            title: 'Orders',
                            value: '${data.totalOrders}',
                            icon: Icons.receipt_long_outlined,
                            color: AppTheme.primary,
                          ),
                        ),
                        EntranceAnimation(
                          delay: const Duration(milliseconds: 110),
                          child: _StatCard(
                            title: 'Products',
                            value: '${data.totalProducts}',
                            icon: Icons.inventory_2_outlined,
                            color: AppTheme.secondary,
                          ),
                        ),
                        EntranceAnimation(
                          delay: const Duration(milliseconds: 165),
                          child: _StatCard(
                            title: 'Customers',
                            value: '${data.totalCustomers}',
                            icon: Icons.people_outline_rounded,
                            color: AppTheme.softGray,
                          ),
                        ),
                        EntranceAnimation(
                          delay: const Duration(milliseconds: 220),
                          child: _StatCard(
                            title: 'Pending orders',
                            value: '${data.pendingOrders}',
                            icon: Icons.pending_actions_rounded,
                            color: AppTheme.primaryDeep,
                          ),
                        ),
                        EntranceAnimation(
                          delay: const Duration(milliseconds: 275),
                          child: _StatCard(
                            title:
                                'Low stock · ≤ ${DashboardRepository.lowStockThreshold}',
                            value: '${data.lowStockProducts}',
                            icon: Icons.warning_amber_rounded,
                            color: const Color(0xFFD94F45),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _Panel(
                      title: 'Revenue · last 7 days',
                      child: SizedBox(
                        height: 220,
                        child: _RevenueChart(values: data.dailyRevenue),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _Panel(
                      title: 'Recent orders',
                      child: data.recentOrders.isEmpty
                          ? Padding(
                              padding: EdgeInsets.symmetric(vertical: 18),
                              child: Text(buyoraText(context,
                                  'Orders will appear here when customers place them.')),
                            )
                          : Column(
                              children: [
                                for (final order in data.recentOrders)
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const CircleAvatar(
                                      child: Icon(Icons.shopping_bag_outlined),
                                    ),
                                    title: Text(
                                      (order.data()['orderNumber']
                                              as String?) ??
                                          order.id,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      (order.data()['status'] as String? ??
                                              'pending')
                                          .toUpperCase(),
                                    ),
                                    trailing: Text(
                                      _money(_number(order.data()['total'])),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      );
}

class _DashboardHero extends StatelessWidget {
  const _DashboardHero();

  @override
  Widget build(BuildContext context) => Container(
        height: 168,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.charcoal, Color(0xFF332219)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(27),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.25),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -22,
              top: -80,
              child: Container(
                width: 230,
                height: 230,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.11),
                    width: 32,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 26,
              bottom: 25,
              child: Icon(
                Icons.insights_rounded,
                size: 80,
                color: Colors.white.withValues(alpha: 0.14),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    buyoraText(context, 'YOUR STORE, IN FOCUS'),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    buyoraText(context, 'A better view of\nyour business.'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          height: 1.06,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    buyoraText(context, 'Live insights from your Buyora store'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.76),
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _RevenueChart extends StatelessWidget {
  const _RevenueChart({required this.values});

  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final maxValue =
        values.fold<double>(0, (max, value) => value > max ? value : max);
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxValue == 0 ? 1 : maxValue * 1.2,
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              getTitlesWidget: (value, meta) => Text(
                value.toStringAsFixed(0),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final day = value.toInt();
                if (day < 0 || day > 6) return const SizedBox.shrink();
                final date = DateTime.now().subtract(Duration(days: 6 - day));
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '${date.day}/${date.month}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < values.length; i++)
                FlSpot(i.toDouble(), values[i]),
            ],
            isCurved: true,
            color: AppTheme.primary,
            barWidth: 3,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: AppTheme.primary.withValues(alpha: 0.1),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: color, size: 21),
                  ),
                  const Spacer(),
                  Icon(Icons.north_east_rounded,
                      size: 16,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurfaceVariant
                          .withValues(alpha: 0.55)),
                ],
              ),
              const Spacer(),
              Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurface,
                      )),
              const SizedBox(height: 3),
              Text(title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      )),
            ],
          ),
        ),
      );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      )),
              const SizedBox(height: 14),
              child,
            ],
          ),
        ),
      );
}

class _DashboardEmpty extends StatelessWidget {
  const _DashboardEmpty(
      {required this.icon, required this.title, required this.subtitle});

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 42),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(subtitle, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

String _money(double amount) => '\$${amount.toStringAsFixed(2)}';
double _number(Object? value) => value is num ? value.toDouble() : 0;
