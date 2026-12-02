import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/bootstrap/presentation/bootstrap_screen.dart';
import '../../features/auth/presentation/auth_screens.dart';
import '../../features/customer/presentation/customer_screens.dart';
import '../../features/customer/cart/checkout_screens.dart';
import '../../features/admin/dashboard/admin_dashboard_screen.dart';
import '../../features/admin/orders/order_management_screen.dart';
import '../../features/admin/products/product_management_screen.dart';
import '../../features/admin/categories/category_management_screen.dart';
import '../../features/admin/customers/customer_management_screen.dart';
import '../../features/admin/inventory/inventory_screen.dart';
import '../../features/admin/presentation/admin_profile_screen.dart';
import '../../features/customer/orders/order_screens.dart';
import '../../features/customer/profile/profile_section_screen.dart';
import '../../shared/providers/auth_session_provider.dart';

abstract final class AppRoutes {
  static const bootstrap = '/';
  static const login = '/login';
  static const customer = '/customer';
  static const admin = '/admin';
}

final authSession = AuthSessionProvider();

final appRouter = GoRouter(
  initialLocation: AppRoutes.bootstrap,
  refreshListenable: authSession,
  redirect: (context, state) {
    final path = state.uri.path;
    final isBrowseRoute = path == AppRoutes.customer ||
        path == '/customer/categories' ||
        path.startsWith('/customer/categories/') ||
        path == '/customer/search' ||
        path == '/customer/profile' ||
        path.startsWith('/customer/product/');
    final isPublic = path == AppRoutes.bootstrap ||
        path == AppRoutes.login ||
        path == '/register' ||
        path == '/forgot-password' ||
        isBrowseRoute;
    if (authSession.status == SessionStatus.resolving) return null;
    if (authSession.status == SessionStatus.signedOut && !isPublic) {
      return AppRoutes.login;
    }
    if (authSession.status == SessionStatus.signedIn) {
      if (path == AppRoutes.login || path == '/register') {
        final redirectTo = state.uri.queryParameters['redirectTo'];
        if (redirectTo != null &&
            redirectTo.startsWith('/customer/checkout?directProductId=')) {
          return redirectTo;
        }
        return authSession.role == UserRole.admin
            ? AppRoutes.admin
            : AppRoutes.customer;
      }
      if (path.startsWith(AppRoutes.admin) &&
          authSession.role != UserRole.admin) {
        return AppRoutes.customer;
      }
      if (path.startsWith(AppRoutes.customer) &&
          authSession.role != UserRole.customer) {
        return AppRoutes.admin;
      }
    }
    return null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.bootstrap,
      name: 'bootstrap',
      builder: (context, state) => const BootstrapScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      name: 'login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/register',
      name: 'register',
      builder: (context, state) => const SignUpScreen(),
    ),
    GoRoute(
      path: '/forgot-password',
      name: 'forgot-password',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          CustomerShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.customer,
              name: 'customer-home',
              builder: (context, state) => const CustomerHomeScreen(),
              routes: [
                GoRoute(
                  path: 'product/:productId',
                  name: 'product-details',
                  builder: (context, state) => ProductDetailsScreen(
                    productId: state.pathParameters['productId']!,
                  ),
                ),
                GoRoute(
                  path: 'orders',
                  name: 'customer-orders',
                  builder: (context, state) => const MyOrdersScreen(),
                ),
                GoRoute(
                  path: 'order/:orderId',
                  name: 'customer-order-details',
                  builder: (context, state) => CustomerOrderDetailsScreen(
                    orderId: state.pathParameters['orderId']!,
                  ),
                ),
                GoRoute(
                  path: 'cart',
                  name: 'customer-cart',
                  builder: (context, state) => const ShoppingCartScreen(),
                ),
                GoRoute(
                  path: 'checkout',
                  name: 'customer-checkout',
                  builder: (context, state) => CheckoutScreen(
                    directProductId:
                        state.uri.queryParameters['directProductId'],
                    directQuantity: int.tryParse(
                            state.uri.queryParameters['quantity'] ?? '') ??
                        1,
                  ),
                ),
                GoRoute(
                  path: 'order-success',
                  name: 'order-success',
                  builder: (context, state) => OrderSuccessScreen(
                    orderId: state.uri.queryParameters['orderId'] ?? '',
                    orderNumber: state.uri.queryParameters['orderNumber'] ?? '',
                    total: double.tryParse(
                            state.uri.queryParameters['total'] ?? '') ??
                        0,
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/customer/categories',
              name: 'customer-categories',
              builder: (context, state) => const CategoriesScreen(),
              routes: [
                GoRoute(
                  path: ':category',
                  name: 'customer-category-products',
                  builder: (context, state) => ProductCategoryScreen(
                    category: state.pathParameters['category']!,
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/customer/search',
              name: 'customer-search',
              builder: (context, state) => ProductSearchScreen(
                initialCategory: state.uri.queryParameters['category'],
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/customer/favorites',
              name: 'customer-favorites',
              builder: (context, state) => const FavoritesScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/customer/profile',
              name: 'customer-profile',
              builder: (context, state) => const CustomerProfileScreen(),
              routes: [
                GoRoute(
                  path: ':section',
                  name: 'customer-profile-section',
                  builder: (context, state) => ProfileSectionScreen(
                    section: state.pathParameters['section']!,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: AppRoutes.admin,
      name: 'admin',
      builder: (context, state) => const AdminDashboardScreen(),
      routes: [
        GoRoute(
          path: 'products',
          name: 'admin-products',
          builder: (context, state) => const ProductManagementScreen(),
        ),
        GoRoute(
          path: 'categories',
          name: 'admin-categories',
          builder: (context, state) => const CategoryManagementScreen(),
        ),
        GoRoute(
          path: 'orders',
          name: 'admin-orders',
          builder: (context, state) => const OrderManagementScreen(),
        ),
        GoRoute(
          path: 'customers',
          name: 'admin-customers',
          builder: (context, state) => const CustomerManagementScreen(),
        ),
        GoRoute(
          path: 'inventory',
          name: 'admin-inventory',
          builder: (context, state) => const InventoryScreen(),
        ),
        GoRoute(
          path: 'profile',
          name: 'admin-profile',
          builder: (context, state) => const AdminProfileScreen(),
        ),
      ],
    ),
  ],
  errorBuilder: (context, state) =>
      const RoutePhaseScreen(title: 'Page not found'),
);

class RoutePhaseScreen extends StatelessWidget {
  const RoutePhaseScreen({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: Text('$title will be connected in its implementation phase.'),
        ),
      );
}
