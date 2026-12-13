import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/supabase_data.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/product_model.dart';
import '../../../shared/widgets/entrance_animation.dart';
import '../../../shared/utils/buyora_text.dart';
import '../../../shared/utils/buyora_catalog_text.dart';
import '../checkout/checkout_repository.dart';
import '../profile/profile_repository.dart';
import '../products/product_repository.dart';
import 'cart_repository.dart';

class ShoppingCartScreen extends StatefulWidget {
  const ShoppingCartScreen({super.key});

  @override
  State<ShoppingCartScreen> createState() => _ShoppingCartScreenState();
}

class _ShoppingCartScreenState extends State<ShoppingCartScreen> {
  final _repository = CartRepository();
  late final Stream<DataSnapshot> _cartStream;

  @override
  void initState() {
    super.initState();
    _cartStream = _repository.watchCart();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(buyoraText(context, 'Your cart'))),
        body: StreamBuilder<DataSnapshot>(
          stream: _cartStream,
          builder: (context, cartSnapshot) {
            if (cartSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (cartSnapshot.hasError) return const _CartProblem();
            final cartLines = cartSnapshot.data?.docs ?? const [];
            if (cartLines.isEmpty) {
              return const _CartEmpty();
            }
            return FutureBuilder<List<ProductModel>>(
              future: _repository.getProducts(cartLines.map((line) => line.id)),
              builder: (context, productSnapshot) {
                if (productSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (productSnapshot.hasError) return const _CartProblem();
                final products = {
                  for (final product
                      in productSnapshot.data ?? <ProductModel>[])
                    product.id: product,
                };
                final subtotal =
                    cartLines.fold<double>(0, (runningTotal, line) {
                  final product = products[line.id];
                  final quantity =
                      (line.data()['quantity'] as num?)?.toInt() ?? 0;
                  return runningTotal +
                      (product?.discountedPrice ?? 0) * quantity;
                });
                return Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: cartLines.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final line = cartLines[index];
                          final product = products[line.id];
                          if (product == null) {
                            return Card(
                              child: ListTile(
                                title: Text(
                                    buyoraText(context, 'Product unavailable')),
                                trailing: IconButton(
                                  tooltip: buyoraText(context, 'Remove item'),
                                  onPressed: () =>
                                      _repository.removeByProductId(line.id),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ),
                            );
                          }
                          final quantity =
                              (line.data()['quantity'] as num?)?.toInt() ?? 1;
                          return EntranceAnimation(
                            delay: Duration(
                                milliseconds: (index < 6 ? index : 6) * 42),
                            child: _CartLineTile(
                              product: product,
                              quantity: quantity,
                              onQuantityChanged: (value) =>
                                  _updateQuantity(context, product, value),
                              onRemove: () =>
                                  _repository.removeByProductId(line.id),
                            ),
                          );
                        },
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(20, 17, 20, 18),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surface
                              .withValues(alpha: 0.9),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(28),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.charcoal.withValues(alpha: 0.07),
                              blurRadius: 24,
                              offset: const Offset(0, -7),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 38,
                              height: 4,
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: BoxDecoration(
                                color: AppTheme.primary.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(buyoraText(context, 'Subtotal'),
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelLarge
                                              ?.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              )),
                                      const SizedBox(height: 3),
                                      AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 240),
                                        transitionBuilder: (child, animation) =>
                                            FadeTransition(
                                          opacity: animation,
                                          child: SlideTransition(
                                            position: Tween<Offset>(
                                              begin: const Offset(0, 0.18),
                                              end: Offset.zero,
                                            ).animate(animation),
                                            child: child,
                                          ),
                                        ),
                                        child: Text(
                                          _money(subtotal),
                                          key: ValueKey(subtotal),
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineSmall
                                              ?.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface,
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.softAccent(context),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.local_shipping_outlined,
                                          size: 17,
                                          color: AppTheme.softAccentForeground(
                                              context)),
                                      SizedBox(width: 6),
                                      Text(
                                          buyoraText(
                                              context, 'Delivery at checkout'),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color:
                                                AppTheme.softAccentForeground(
                                                    context),
                                            fontWeight: FontWeight.w600,
                                          )),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 15),
                            SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: FilledButton.icon(
                                onPressed: subtotal <= 0
                                    ? null
                                    : () => context.push('/customer/checkout'),
                                icon: const Icon(Icons.arrow_forward_rounded),
                                label: Text(buyoraText(
                                    context, 'Continue to checkout')),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      );

  Future<void> _updateQuantity(
    BuildContext context,
    ProductModel product,
    int quantity,
  ) async {
    try {
      await _repository.setQuantity(product, quantity);
    } on StateError catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    }
  }
}

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({
    this.directProductId,
    this.directQuantity = 1,
    super.key,
  });

  final String? directProductId;
  final int directQuantity;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _coupon = TextEditingController();
  final _requestId = CheckoutRepository.createRequestId();
  String _paymentMethod = 'cash_on_delivery';
  bool _isSubmitting = false;
  bool _saveAddress = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSavedCheckoutDetails();
  }

  Future<void> _loadSavedCheckoutDetails() async {
    try {
      final repository = ProfileRepository();
      final address = await repository.getDefaultAddress();
      final preferences = await repository.getPreferences();
      if (!mounted) return;
      setState(() {
        if (address != null) {
          _name.text = address.recipientName;
          _phone.text = address.phone;
          _address.text = address.address;
          _city.text = address.city;
        }
        _paymentMethod =
            preferences['payment_method'] as String? ?? 'cash_on_delivery';
      });
    } catch (_) {
      // Checkout remains usable when there is no saved profile data.
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _city.dispose();
    _coupon.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(buyoraText(context, 'Checkout'))),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(buyoraText(context, 'Delivery details'),
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  )),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                            labelText: buyoraText(context, 'Customer name')),
                        validator: (value) =>
                            value == null || value.trim().length < 2
                                ? 'Enter your name.'
                                : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                            labelText: buyoraText(context, 'Phone number')),
                        validator: (value) =>
                            (value?.replaceAll(RegExp(r'\D'), '').length ?? 0) <
                                    7
                                ? 'Enter a valid phone number.'
                                : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _address,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                            labelText: buyoraText(context, 'Delivery address')),
                        validator: (value) =>
                            value == null || value.trim().length < 5
                                ? 'Enter a complete delivery address.'
                                : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _city,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                            labelText: buyoraText(context, 'City')),
                        validator: (value) =>
                            value == null || value.trim().length < 2
                                ? 'Enter your city.'
                                : null,
                      ),
                      const SizedBox(height: 4),
                      CheckboxListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        value: _saveAddress,
                        title: Text(buyoraText(
                            context, 'Save this address to my address book')),
                        controlAffinity: ListTileControlAffinity.leading,
                        onChanged: (value) =>
                            setState(() => _saveAddress = value ?? false),
                      ),
                      const SizedBox(height: 24),
                      _CheckoutSummary(
                        directProductId: widget.directProductId,
                        directQuantity: widget.directQuantity,
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _coupon,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          labelText: buyoraText(context, 'Coupon code'),
                          prefixIcon: Icon(Icons.local_offer_outlined),
                          helperText:
                              'The server validates and applies your coupon.',
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(buyoraText(context, 'Payment method'),
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  )),
                      const SizedBox(height: 8),
                      RadioGroup<String>(
                        groupValue: _paymentMethod,
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _paymentMethod = value);
                          }
                        },
                        child: Card(
                          child: Column(
                            children: [
                              RadioListTile<String>(
                                value: 'cash_on_delivery',
                                title: Text(
                                    buyoraText(context, 'Cash on delivery')),
                                secondary: const Icon(Icons.payments_outlined),
                              ),
                              const Divider(height: 1),
                              RadioListTile<String>(
                                value: 'demo_online',
                                title: Text(buyoraText(
                                    context, 'Simulated online payment')),
                                subtitle: Text(buyoraText(context,
                                    'Demo only · no real payment is charged')),
                                secondary:
                                    const Icon(Icons.credit_card_outlined),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (_error != null) ...[
                        _CheckoutError(message: _error!),
                        const SizedBox(height: 12),
                      ],
                      SizedBox(
                        height: 54,
                        child: FilledButton(
                          onPressed: _isSubmitting ? null : _submit,
                          child: _isSubmitting
                              ? const SizedBox.square(
                                  dimension: 22,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(buyoraText(context, 'Place order')),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      final order = await CheckoutRepository().placeOrder(
        requestId: _requestId,
        customer: {
          'name': _name.text.trim(),
          'phone': _phone.text.trim(),
          'address': _address.text.trim(),
          'city': _city.text.trim(),
        },
        paymentMethod: _paymentMethod,
        couponCode: _coupon.text.trim(),
        directProductId: widget.directProductId,
        directQuantity: widget.directQuantity,
      );
      if (_saveAddress) {
        try {
          await ProfileRepository().saveAddress(
            label: 'Home',
            recipientName: _name.text.trim(),
            phone: _phone.text.trim(),
            address: _address.text.trim(),
            city: _city.text.trim(),
            makeDefault: true,
          );
        } catch (_) {
          // Keep a successful order even if address saving fails.
        }
      }
      if (!mounted) return;
      context.go(
        '/customer/order-success?orderId=${Uri.encodeComponent(order.orderId)}'
        '&orderNumber=${Uri.encodeComponent(order.orderNumber)}&total=${order.total}',
      );
    } on PostgrestException catch (error) {
      setState(() => _error = error.message);
    } on StateError catch (error) {
      setState(() => _error = error.message);
    } catch (_) {
      setState(() => _error =
          'Checkout is unavailable. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}

class _CheckoutSummary extends StatefulWidget {
  const _CheckoutSummary({this.directProductId, this.directQuantity = 1});

  final String? directProductId;
  final int directQuantity;

  @override
  State<_CheckoutSummary> createState() => _CheckoutSummaryState();
}

class _CheckoutSummaryState extends State<_CheckoutSummary> {
  final _repository = CartRepository();
  late final Stream<DataSnapshot>? _cartStream;
  late final Future<double> _deliveryFee;
  late final Future<ProductModel?>? _directProduct;

  @override
  void initState() {
    super.initState();
    if (widget.directProductId == null) {
      _cartStream = _repository.watchCart();
      _directProduct = null;
    } else {
      _cartStream = null;
      _directProduct = ProductRepository().getProduct(widget.directProductId!);
    }
    _deliveryFee = CheckoutRepository().getDeliveryFee();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.directProductId != null) {
      return FutureBuilder<ProductModel?>(
        future: _directProduct,
        builder: (context, productSnapshot) {
          if (productSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (productSnapshot.hasError || productSnapshot.data == null) {
            return Text(
                buyoraText(context, 'Could not load the selected product.'));
          }
          final subtotal =
              productSnapshot.data!.discountedPrice * widget.directQuantity;
          return _buildSummaryCard(
            itemCount: widget.directQuantity,
            subtotal: subtotal,
          );
        },
      );
    }
    return StreamBuilder<DataSnapshot>(
      stream: _cartStream,
      builder: (context, cartSnapshot) {
        if (cartSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (cartSnapshot.hasError) {
          return Text(buyoraText(context, 'Could not load the order summary.'));
        }
        final lines = cartSnapshot.data?.docs ?? const [];
        return FutureBuilder<List<ProductModel>>(
          future: _repository.getProducts(lines.map((line) => line.id)),
          builder: (context, productsSnapshot) {
            if (productsSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (productsSnapshot.hasError) {
              return Text(
                  buyoraText(context, 'Could not load the order summary.'));
            }
            final products = {
              for (final product in productsSnapshot.data ?? <ProductModel>[])
                product.id: product,
            };
            final subtotal = lines.fold<double>(0, (runningTotal, line) {
              final quantity = (line.data()['quantity'] as num?)?.toInt() ?? 0;
              return runningTotal +
                  (products[line.id]?.discountedPrice ?? 0) * quantity;
            });
            return _buildSummaryCard(
              itemCount: lines.length,
              subtotal: subtotal,
            );
          },
        );
      },
    );
  }

  Widget _buildSummaryCard(
          {required int itemCount, required double subtotal}) =>
      FutureBuilder<double>(
        future: _deliveryFee,
        builder: (context, feeSnapshot) {
          if (feeSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (feeSnapshot.hasError) {
            return Text(
                buyoraText(context, 'Could not load checkout pricing.'));
          }
          final fee = feeSnapshot.data ?? 0;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: Text(buyoraText(context, 'Order summary'))),
                      Text(itemCount == 1 ? '1 item' : '$itemCount items'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: Text(buyoraText(context, 'Subtotal'))),
                      Text(_money(subtotal)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(child: Text(buyoraText(context, 'Delivery'))),
                      Text(_money(fee)),
                    ],
                  ),
                  const Divider(height: 22),
                  Row(
                    children: [
                      Expanded(
                          child: Text(buyoraText(
                              context, 'Estimated total before coupon'))),
                      Text(_money(subtotal + fee),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
}

class OrderSuccessScreen extends StatelessWidget {
  const OrderSuccessScreen({
    required this.orderId,
    required this.orderNumber,
    required this.total,
    super.key,
  });

  final String orderId;
  final String orderNumber;
  final double total;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check_rounded,
                        color: AppTheme.primary, size: 50),
                  ),
                  const SizedBox(height: 22),
                  Text(buyoraText(context, 'Order placed'),
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              )),
                  const SizedBox(height: 8),
                  Text(
                      buyoraText(context,
                          'Your order is confirmed and ready to be processed.'),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          _SummaryLine(
                              label: 'Order number', value: orderNumber),
                          const SizedBox(height: 10),
                          _SummaryLine(label: 'Total', value: _money(total)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => context.go('/customer/orders'),
                      child: Text(buyoraText(context, 'Track order')),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/customer'),
                    child: Text(buyoraText(context, 'Continue shopping')),
                  ),
                  const SizedBox(height: 8),
                  Text('Reference: $orderId',
                      style: Theme.of(context).textTheme.labelSmall),
                ],
              ),
            ),
          ),
        ),
      );
}

class _CartLineTile extends StatelessWidget {
  const _CartLineTile({
    required this.product,
    required this.quantity,
    required this.onQuantityChanged,
    required this.onRemove,
  });

  final ProductModel product;
  final int quantity;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: CachedNetworkImage(
                    imageUrl: product.thumbnail,
                    fit: BoxFit.contain,
                    errorWidget: (context, url, error) =>
                        const _ItemImageFallback(),
                    placeholder: (context, url) => const _ItemImageFallback(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(buyoraProductName(context, product.title),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            )),
                    const SizedBox(height: 5),
                    Text(_money(product.discountedPrice),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            )),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _QuantityControl(
                          icon: Icons.remove,
                          onPressed: () => onQuantityChanged(quantity - 1),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text('$quantity'),
                        ),
                        _QuantityControl(
                          icon: Icons.add,
                          onPressed: () => onQuantityChanged(quantity + 1),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: buyoraText(context, 'Remove item'),
                          visualDensity: VisualDensity.compact,
                          onPressed: onRemove,
                          icon: const Icon(Icons.delete_outline_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _QuantityControl extends StatelessWidget {
  const _QuantityControl({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 30,
        height: 30,
        child: IconButton.filledTonal(
          padding: EdgeInsets.zero,
          onPressed: onPressed,
          icon: Icon(icon, size: 16),
        ),
      );
}

class _CartEmpty extends StatelessWidget {
  const _CartEmpty();

  @override
  Widget build(BuildContext context) => const _EmptyCartMessage(
        icon: Icons.shopping_cart_outlined,
        title: 'Your cart is waiting',
        subtitle: 'Add a few products to get your order started.',
      );
}

class _CartProblem extends StatelessWidget {
  const _CartProblem();

  @override
  Widget build(BuildContext context) => const _EmptyCartMessage(
        icon: Icons.cloud_off_outlined,
        title: 'Cart unavailable',
        subtitle: 'Check the Supabase project and your network connection.',
      );
}

class _EmptyCartMessage extends StatelessWidget {
  const _EmptyCartMessage(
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
              Icon(icon, size: 44, color: AppTheme.primary),
              const SizedBox(height: 14),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(subtitle, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: () => context.go('/customer'),
                child: Text(buyoraText(context, 'Browse products')),
              ),
            ],
          ),
        ),
      );
}

class _CheckoutError extends StatelessWidget {
  const _CheckoutError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(message),
      );
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      );
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

String _money(double amount) => '\$${amount.toStringAsFixed(2)}';

class _ItemImageFallback extends StatelessWidget {
  const _ItemImageFallback();

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.image_outlined),
      );
}
