import '../../../core/services/supabase_data.dart';

class DashboardSnapshot {
  const DashboardSnapshot({
    required this.revenue,
    required this.totalOrders,
    required this.totalProducts,
    required this.totalCustomers,
    required this.pendingOrders,
    required this.lowStockProducts,
    required this.recentOrders,
    required this.dailyRevenue,
  });

  final double revenue;
  final int totalOrders;
  final int totalProducts;
  final int totalCustomers;
  final int pendingOrders;
  final int lowStockProducts;
  final List<DataDocument> recentOrders;
  final List<double> dailyRevenue;
}

class DashboardRepository {
  static const lowStockThreshold = 5;

  Future<DashboardSnapshot> getSnapshot() async {
    final results = await Future.wait([
      fetchTable('orders'),
      fetchTable('products'),
      fetchTable('profiles'),
    ]);
    final orders = results[0].docs;
    final products = results[1].docs;
    final profiles = results[2].docs;
    final recognized = orders
        .where((order) => order.data()['revenueRecognized'] == true)
        .toList();
    final now = DateTime.now();
    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 6));
    final dailyRevenue = List<double>.filled(7, 0);
    for (final order in recognized) {
      final createdAt = _date(order.data()['createdAt']);
      if (createdAt == null) continue;
      final dayIndex = DateTime(createdAt.year, createdAt.month, createdAt.day)
          .difference(weekStart)
          .inDays;
      if (dayIndex >= 0 && dayIndex < dailyRevenue.length) {
        dailyRevenue[dayIndex] += _asDouble(order.data()['total']);
      }
    }
    final recent = [...orders]..sort((a, b) =>
        '${b.data()['createdAt']}'.compareTo('${a.data()['createdAt']}'));
    return DashboardSnapshot(
      revenue: recognized.fold<double>(
          0, (sum, order) => sum + _asDouble(order.data()['total'])),
      totalOrders: orders.length,
      totalProducts: products.length,
      totalCustomers: profiles
          .where((profile) => profile.data()['role'] == 'customer')
          .length,
      pendingOrders:
          orders.where((order) => order.data()['status'] == 'pending').length,
      lowStockProducts: products
          .where((product) =>
              (product.data()['stock'] as num? ?? 0) <= lowStockThreshold)
          .length,
      recentOrders: recent.take(8).toList(growable: false),
      dailyRevenue: dailyRevenue,
    );
  }

  DateTime? _date(Object? value) =>
      value == null ? null : DateTime.tryParse('$value');
  double _asDouble(Object? value) => value is num ? value.toDouble() : 0;
}
