import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/supabase_client.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/product_model.dart';
import '../../../shared/widgets/entrance_animation.dart';
import '../../../shared/utils/buyora_text.dart';
import '../../../shared/utils/buyora_catalog_text.dart';
import '../products/product_repository.dart';
import 'profile_repository.dart';

class ProfileSectionScreen extends StatelessWidget {
  const ProfileSectionScreen({required this.section, super.key});

  final String section;

  static const _sections = <String, _ProfileSectionData>{
    'inbox': _ProfileSectionData(
      title: 'Inbox',
      icon: Icons.mail_outline_rounded,
      message: 'Messages and order updates from Buyora.',
      detail: 'Notifications created for your orders appear here.',
    ),
    'reviews': _ProfileSectionData(
      title: 'Ratings & Reviews',
      icon: Icons.rate_review_outlined,
      message: 'Rate and comment on Buyora products.',
      detail:
          'Any signed-in customer can rate and comment from a product page.',
    ),
    'vouchers': _ProfileSectionData(
      title: 'Vouchers',
      icon: Icons.confirmation_number_outlined,
      message: 'Discount codes can be entered during checkout.',
      detail: 'Available discount codes appear here.',
    ),
    'recently-viewed': _ProfileSectionData(
      title: 'Recently Viewed',
      icon: Icons.visibility_outlined,
      message: 'Pick up where you left off.',
      detail: 'Products you recently opened on this device appear here.',
    ),
    'payment-settings': _ProfileSectionData(
      title: 'Payment Settings',
      icon: Icons.payment_outlined,
      message: 'Choose your default checkout method.',
      detail:
          'Cash on delivery is available. Online payment is currently a demo option and does not charge you.',
    ),
    'address-book': _ProfileSectionData(
      title: 'Address Book',
      icon: Icons.location_on_outlined,
      message: 'Save addresses for faster checkout.',
      detail:
          'Your saved default address can be loaded automatically at checkout.',
    ),
    'account-management': _ProfileSectionData(
      title: 'Account Management',
      icon: Icons.manage_accounts_outlined,
      message: 'Manage the sign-in details for your Buyora account.',
      detail: 'Update your display name or request a password reset.',
    ),
    'close-account': _ProfileSectionData(
      title: 'Close Account',
      icon: Icons.person_off_outlined,
      message: 'Close your Buyora account.',
      detail:
          'Account closure needs a support review and is not available as an instant action yet.',
    ),
    'notifications': _ProfileSectionData(
      title: 'Notification Preferences',
      icon: Icons.notifications_none_rounded,
      message: 'Choose which order updates appear in your Buyora inbox.',
      detail: 'These preferences control in-app notifications.',
    ),
    'privacy': _ProfileSectionData(
      title: 'Privacy Policy',
      icon: Icons.privacy_tip_outlined,
      message: 'How Buyora uses account and order information.',
      detail: 'A plain-language summary of the data stored by this app.',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final data = _sections[section];
    if (data == null) {
      return Scaffold(
        body: Center(
            child: Text(
                buyoraText(context, 'This profile section is unavailable.'))),
      );
    }
    final email = SupabaseConfig.client.auth.currentUser?.email;
    return Scaffold(
      appBar: AppBar(title: Text(buyoraText(context, data.title))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            EntranceAnimation(
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.charcoal, AppTheme.charcoalSoft],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(data.icon, color: AppTheme.charcoal),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            buyoraText(context, 'BUYORA'),
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.5,
                                ),
                          ),
                          if (email != null) ...[
                            const SizedBox(height: 5),
                            Text(
                              email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: Colors.white),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            _buildSectionContent(context, data, email),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionContent(
    BuildContext context,
    _ProfileSectionData data,
    String? email,
  ) {
    switch (section) {
      case 'inbox':
        return const _InboxContent();
      case 'reviews':
        return const _ReviewsContent();
      case 'vouchers':
        return const _VouchersContent();
      case 'recently-viewed':
        return const _RecentlyViewedContent();
      case 'payment-settings':
        return const _PaymentSettingsContent();
      case 'address-book':
        return const _AddressBookContent();
      case 'account-management':
        return _AccountManagementContent(email: email);
      case 'notifications':
        return const _NotificationPreferencesContent();
      case 'privacy':
        return const _PrivacyPolicyContent();
      default:
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(buyoraText(context, data.message),
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Text(buyoraText(context, data.detail),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          height: 1.5,
                        )),
              ],
            ),
          ),
        );
    }
  }
}

class _ProfileSectionData {
  const _ProfileSectionData({
    required this.title,
    required this.icon,
    required this.message,
    required this.detail,
  });

  final String title;
  final IconData icon;
  final String message;
  final String detail;
}

class _InboxContent extends StatefulWidget {
  const _InboxContent();

  @override
  State<_InboxContent> createState() => _InboxContentState();
}

class _InboxContentState extends State<_InboxContent> {
  final _repository = ProfileRepository();
  late Future<List<Map<String, dynamic>>> _notifications;

  @override
  void initState() {
    super.initState();
    _notifications = _repository.getNotifications();
  }

  void _reload() =>
      setState(() => _notifications = _repository.getNotifications());

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _notifications,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) return const _ProfileError();
          final items = snapshot.data ?? const [];
          if (items.isEmpty) {
            return const _ProfileEmpty(
              icon: Icons.mark_email_read_outlined,
              title: 'Your inbox is clear',
              message:
                  'Order confirmations and delivery updates will show here.',
            );
          }
          return Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () async {
                    await _repository.markAllNotificationsRead();
                    _reload();
                  },
                  icon: const Icon(Icons.done_all_rounded),
                  label: Text(buyoraText(context, 'Mark all read')),
                ),
              ),
              for (final item in items)
                Card(
                  child: ListTile(
                    leading: Icon(
                      item['is_read'] == true
                          ? Icons.mark_email_read_outlined
                          : Icons.mark_email_unread_rounded,
                      color: item['is_read'] == true
                          ? Theme.of(context).colorScheme.onSurfaceVariant
                          : Theme.of(context).colorScheme.primary,
                    ),
                    title: Text(item['title'] as String? ?? 'Buyora update'),
                    subtitle: Text(item['body'] as String? ?? ''),
                    onTap: () async {
                      await _repository.markNotificationRead('${item['id']}');
                      _reload();
                    },
                  ),
                ),
            ],
          );
        },
      );
}

class _VouchersContent extends StatefulWidget {
  const _VouchersContent();

  @override
  State<_VouchersContent> createState() => _VouchersContentState();
}

class _VouchersContentState extends State<_VouchersContent> {
  late final Future<List<Map<String, dynamic>>> _vouchers;

  @override
  void initState() {
    super.initState();
    _vouchers = ProfileRepository().getVouchers();
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _vouchers,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) return const _ProfileError();
          final vouchers = snapshot.data ?? const [];
          if (vouchers.isEmpty) {
            return const _ProfileEmpty(
              icon: Icons.confirmation_number_outlined,
              title: 'No vouchers available',
              message:
                  'New Buyora offers will appear here when they are active.',
            );
          }
          return Column(
            children: [
              for (final voucher in vouchers)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.local_offer_rounded),
                    title: Text(voucher['code'] as String? ?? ''),
                    subtitle: Text(_voucherDescription(voucher)),
                    trailing: IconButton(
                      tooltip: buyoraText(context, 'Copy voucher code'),
                      icon: const Icon(Icons.copy_rounded),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(
                          text: voucher['code'] as String? ?? '',
                        ));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(buyoraText(
                                    context, 'Voucher code copied'))),
                          );
                        }
                      },
                    ),
                  ),
                ),
            ],
          );
        },
      );

  String _voucherDescription(Map<String, dynamic> voucher) {
    final value = (voucher['discount_value'] as num?)?.toDouble() ?? 0;
    final isPercent = voucher['discount_type'] == 'percentage';
    final minimum = (voucher['minimum_order_amount'] as num?)?.toDouble() ?? 0;
    final discount = isPercent
        ? '${value.toStringAsFixed(0)}% off'
        : '\$${value.toStringAsFixed(2)} off';
    return minimum > 0
        ? '$discount · minimum order \$${minimum.toStringAsFixed(2)}'
        : discount;
  }
}

class _RecentlyViewedContent extends StatefulWidget {
  const _RecentlyViewedContent();

  @override
  State<_RecentlyViewedContent> createState() => _RecentlyViewedContentState();
}

class _RecentlyViewedContentState extends State<_RecentlyViewedContent> {
  late Future<List<ProductModel>> _products;

  @override
  void initState() {
    super.initState();
    _products = _load();
  }

  Future<List<ProductModel>> _load() async {
    final ids = await SharedPreferencesAsync()
            .getStringList('buyora.recent_products') ??
        const <String>[];
    final products = await Future.wait(
      ids.map((id) => ProductRepository().getProduct(id)),
    );
    return products.whereType<ProductModel>().toList(growable: false);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<ProductModel>>(
        future: _products,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) return const _ProfileError();
          final products = snapshot.data ?? const <ProductModel>[];
          if (products.isEmpty) {
            return const _ProfileEmpty(
              icon: Icons.visibility_outlined,
              title: 'Nothing viewed yet',
              message:
                  'Open a product and it will be saved here on this device.',
            );
          }
          return Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () async {
                    await SharedPreferencesAsync()
                        .setStringList('buyora.recent_products', []);
                    if (mounted) setState(() => _products = _load());
                  },
                  child: Text(buyoraText(context, 'Clear history')),
                ),
              ),
              for (final product in products)
                Card(
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 52,
                        height: 52,
                        child: CachedNetworkImage(
                          imageUrl: product.thumbnail,
                          fit: BoxFit.cover,
                          errorWidget: (context, url, error) =>
                              const Icon(Icons.shopping_bag_outlined),
                        ),
                      ),
                    ),
                    title: Text(buyoraProductName(context, product.title),
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle:
                        Text('\$${product.discountedPrice.toStringAsFixed(2)}'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        context.push('/customer/product/${product.id}'),
                  ),
                ),
            ],
          );
        },
      );
}

class _PaymentSettingsContent extends StatefulWidget {
  const _PaymentSettingsContent();

  @override
  State<_PaymentSettingsContent> createState() =>
      _PaymentSettingsContentState();
}

class _PaymentSettingsContentState extends State<_PaymentSettingsContent> {
  final _repository = ProfileRepository();
  String _method = 'cash_on_delivery';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final preferences = await _repository.getPreferences();
      if (mounted) {
        setState(() {
          _method =
              preferences['payment_method'] as String? ?? 'cash_on_delivery';
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Card(
      child: RadioGroup<String>(
        groupValue: _method,
        onChanged: (value) async {
          if (value == null) return;
          setState(() => _method = value);
          try {
            await _repository.updatePreferences(paymentMethod: value);
          } catch (_) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text(buyoraText(
                      context, 'Could not save payment preference'))),
            );
          }
        },
        child: Column(
          children: [
            RadioListTile<String>(
              value: 'cash_on_delivery',
              title: Text(buyoraText(context, 'Cash on delivery')),
              subtitle:
                  Text(buyoraText(context, 'Pay when your order arrives')),
            ),
            Divider(height: 1),
            RadioListTile<String>(
              value: 'demo_online',
              title: Text(buyoraText(context, 'Online payment')),
              subtitle: Text(buyoraText(
                  context, 'Demo only · no real payment is charged')),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressBookContent extends StatefulWidget {
  const _AddressBookContent();

  @override
  State<_AddressBookContent> createState() => _AddressBookContentState();
}

class _AddressBookContentState extends State<_AddressBookContent> {
  final _repository = ProfileRepository();
  late Future<List<SavedAddress>> _addresses;

  @override
  void initState() {
    super.initState();
    _addresses = _repository.getAddresses();
  }

  void _reload() => setState(() => _addresses = _repository.getAddresses());

  Future<void> _addAddress() async {
    final result = await showDialog<_AddressDraft>(
      context: context,
      builder: (context) => const _AddressFormDialog(),
    );
    if (result == null) return;
    try {
      await _repository.saveAddress(
        label: result.label,
        recipientName: result.name,
        phone: result.phone,
        address: result.address,
        city: result.city,
        makeDefault: result.makeDefault,
      );
      _reload();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save address: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<SavedAddress>>(
        future: _addresses,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) return const _ProfileError();
          final addresses = snapshot.data ?? const <SavedAddress>[];
          return Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _addAddress,
                  icon: const Icon(Icons.add_location_alt_outlined),
                  label: Text(buyoraText(context, 'Add address')),
                ),
              ),
              const SizedBox(height: 12),
              if (addresses.isEmpty)
                const _ProfileEmpty(
                  icon: Icons.location_on_outlined,
                  title: 'No saved addresses',
                  message:
                      'Add a delivery address to use it faster at checkout.',
                ),
              for (final address in addresses)
                Card(
                  child: ListTile(
                    leading: Icon(address.isDefault
                        ? Icons.home_rounded
                        : Icons.location_on_outlined),
                    title: Text(
                        '${address.label}${address.isDefault ? ' · Default' : ''}'),
                    subtitle: Text(
                      '${address.recipientName} · ${address.phone}\n${address.address}, ${address.city}',
                    ),
                    isThreeLine: true,
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) async {
                        try {
                          if (action == 'default') {
                            await _repository.setDefaultAddress(address.id);
                          } else {
                            await _repository.deleteAddress(address.id);
                          }
                          _reload();
                        } catch (_) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(buyoraText(
                                    context, 'Could not update address'))),
                          );
                        }
                      },
                      itemBuilder: (context) => [
                        if (!address.isDefault)
                          PopupMenuItem(
                            value: 'default',
                            child: Text(buyoraText(context, 'Make default')),
                          ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(buyoraText(context, 'Delete address')),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      );
}

class _AddressDraft {
  const _AddressDraft({
    required this.label,
    required this.name,
    required this.phone,
    required this.address,
    required this.city,
    required this.makeDefault,
  });

  final String label;
  final String name;
  final String phone;
  final String address;
  final String city;
  final bool makeDefault;
}

class _AddressFormDialog extends StatefulWidget {
  const _AddressFormDialog();

  @override
  State<_AddressFormDialog> createState() => _AddressFormDialogState();
}

class _AddressFormDialogState extends State<_AddressFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _label = TextEditingController(text: 'Home');
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  bool _makeDefault = true;

  @override
  void dispose() {
    _label.dispose();
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(buyoraText(context, 'Add delivery address')),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _addressField(_label, 'Label'),
                _addressField(_name, 'Recipient name'),
                _addressField(_phone, 'Phone number',
                    keyboard: TextInputType.phone),
                _addressField(_address, 'Street address'),
                _addressField(_city, 'City'),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _makeDefault,
                  title: Text(buyoraText(context, 'Make default address')),
                  onChanged: (value) =>
                      setState(() => _makeDefault = value ?? false),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(buyoraText(context, 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              Navigator.pop(
                context,
                _AddressDraft(
                  label: _label.text,
                  name: _name.text,
                  phone: _phone.text,
                  address: _address.text,
                  city: _city.text,
                  makeDefault: _makeDefault,
                ),
              );
            },
            child: Text(buyoraText(context, 'Save')),
          ),
        ],
      );

  Widget _addressField(TextEditingController controller, String label,
          {TextInputType keyboard = TextInputType.streetAddress}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          controller: controller,
          keyboardType: keyboard,
          decoration: InputDecoration(labelText: label),
          validator: (value) =>
              value == null || value.trim().length < 2 ? 'Enter $label.' : null,
        ),
      );
}

class _NotificationPreferencesContent extends StatefulWidget {
  const _NotificationPreferencesContent();

  @override
  State<_NotificationPreferencesContent> createState() =>
      _NotificationPreferencesContentState();
}

class _NotificationPreferencesContentState
    extends State<_NotificationPreferencesContent> {
  bool _enabled = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    ProfileRepository().getPreferences().then((values) {
      if (mounted) {
        setState(() {
          _enabled = values['order_updates_enabled'] as bool? ?? true;
          _loading = false;
        });
      }
    }).catchError((_) {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Card(
      child: SwitchListTile.adaptive(
        value: _enabled,
        secondary: const Icon(Icons.local_shipping_outlined),
        title: Text(buyoraText(context, 'Order updates')),
        subtitle: Text(buyoraText(
            context, 'Show order confirmations and status changes in Inbox')),
        onChanged: (enabled) async {
          setState(() => _enabled = enabled);
          try {
            await ProfileRepository().updatePreferences(
              orderUpdatesEnabled: enabled,
            );
          } catch (_) {
            if (mounted) setState(() => _enabled = !enabled);
          }
        },
      ),
    );
  }
}

class _AccountManagementContent extends StatefulWidget {
  const _AccountManagementContent({required this.email});

  final String? email;

  @override
  State<_AccountManagementContent> createState() =>
      _AccountManagementContentState();
}

class _AccountManagementContentState extends State<_AccountManagementContent> {
  final _name = TextEditingController();
  bool _saving = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    final user = SupabaseConfig.client.auth.currentUser;
    _name.text = (user?.userMetadata?['name'] as String?) ??
        (user?.userMetadata?['full_name'] as String?) ??
        '';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(buyoraText(context, 'Account details'),
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Text('Email: ${widget.email ?? 'Not available'}'),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _name,
                    decoration: InputDecoration(
                        labelText: buyoraText(context, 'Display name')),
                  ),
                  const SizedBox(height: 12),
                  if (_message != null) Text(_message!),
                  FilledButton(
                    onPressed: _saving ? null : _saveName,
                    child: _saving
                        ? const CircularProgressIndicator()
                        : Text(buyoraText(context, 'Save name')),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_reset_rounded),
              title: Text(buyoraText(context, 'Change password')),
              subtitle: Text(buyoraText(
                  context, 'Send a password reset link to your email')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/forgot-password'),
            ),
          ),
        ],
      );

  Future<void> _saveName() async {
    if (_name.text.trim().length < 2) {
      setState(() => _message = 'Enter at least 2 characters.');
      return;
    }
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      await ProfileRepository().updateName(_name.text);
      if (mounted) setState(() => _message = 'Your name was updated.');
    } catch (_) {
      if (mounted) setState(() => _message = 'Could not update your name.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _ReviewsContent extends StatefulWidget {
  const _ReviewsContent();

  @override
  State<_ReviewsContent> createState() => _ReviewsContentState();
}

class _ReviewsContentState extends State<_ReviewsContent> {
  final _repository = ProfileRepository();
  late Future<List<Map<String, dynamic>>> _eligible;
  late Future<List<Map<String, dynamic>>> _reviews;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _eligible = _repository.getReviewableItems();
    _reviews = _repository.getMyReviews();
  }

  Future<void> _writeReview(Map<String, dynamic> item) async {
    final draft = await showDialog<_ReviewDraft>(
      context: context,
      builder: (context) =>
          _ReviewDialog(productTitle: item['title'] as String? ?? 'Product'),
    );
    if (draft == null) return;
    try {
      await _repository.submitReview(
        orderItemId: '${item['order_item_id']}',
        rating: draft.rating,
        title: draft.title,
        body: draft.body,
      );
      if (mounted) {
        setState(_reload);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(buyoraText(context, 'Thanks for your review'))),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not submit review: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.rate_review_outlined),
              title: Text(buyoraText(context, 'Review any product')),
              subtitle: Text(
                buyoraText(context,
                    'You can rate and comment without waiting for delivery.'),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/customer/search'),
            ),
          ),
          const SizedBox(height: 16),
          Text(buyoraText(context, 'Ready to review'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _eligible,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LinearProgressIndicator();
              }
              if (snapshot.hasError) return const _ProfileError();
              final items = snapshot.data ?? const [];
              if (items.isEmpty) {
                return const _ProfileEmpty(
                  icon: Icons.rate_review_outlined,
                  title: 'No products to review',
                  message: 'Delivered order items will appear here.',
                );
              }
              return Column(
                children: [
                  for (final item in items)
                    Card(
                      child: ListTile(
                        title: Text(item['title'] as String? ?? 'Product'),
                        subtitle: Text('Order ${item['order_number'] ?? ''}'),
                        trailing: TextButton(
                          onPressed: () => _writeReview(item),
                          child: Text(buyoraText(context, 'Review')),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          Text(buyoraText(context, 'Your reviews'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _reviews,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LinearProgressIndicator();
              }
              if (snapshot.hasError) return const _ProfileError();
              final reviews = snapshot.data ?? const [];
              if (reviews.isEmpty) {
                return const _ProfileEmpty(
                  icon: Icons.star_border_rounded,
                  title: 'No reviews yet',
                  message: 'Your submitted ratings will be saved here.',
                );
              }
              return Column(
                children: [
                  for (final review in reviews)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.star_rounded,
                            color: AppTheme.secondary),
                        title:
                            Text(review['title'] as String? ?? 'Your review'),
                        subtitle: Text(
                            '${review['rating']}/5 · ${review['body'] ?? ''}'),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      );
}

class _ReviewDraft {
  const _ReviewDraft(this.rating, this.title, this.body);
  final int rating;
  final String title;
  final String body;
}

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog({required this.productTitle});
  final String productTitle;

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  int _rating = 5;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Review ${widget.productTitle}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(buyoraText(context, 'Tap a star to rate this product')),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var value = 1; value <= 5; value++)
                    IconButton(
                      tooltip: '$value ${value == 1 ? 'star' : 'stars'}',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() => _rating = value),
                      icon: AnimatedScale(
                        scale: _rating == value ? 1.18 : 1,
                        duration: AppMotion.quick,
                        curve: AppMotion.easing,
                        child: Icon(
                          value <= _rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: AppTheme.secondary,
                          size: 32,
                        ),
                      ),
                    ),
                ],
              ),
              Text('$_rating / 5'),
              TextField(
                controller: _body,
                maxLines: 4,
                decoration: InputDecoration(
                    labelText: buyoraText(context, 'Add comment')),
              ),
              TextField(
                controller: _title,
                decoration: InputDecoration(
                    labelText: buyoraText(context, 'Review title (optional)')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(buyoraText(context, 'Cancel'))),
          FilledButton(
            onPressed: () {
              if (_body.text.trim().length < 2) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content:
                          Text(buyoraText(context, 'Add a short comment.'))),
                );
                return;
              }
              Navigator.pop(
                context,
                _ReviewDraft(_rating, _title.text.trim(), _body.text.trim()),
              );
            },
            child: Text(buyoraText(context, 'Submit review')),
          ),
        ],
      );
}

class _PrivacyPolicyContent extends StatelessWidget {
  const _PrivacyPolicyContent();

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _policySection(context, 'Account information',
                  'Buyora stores your email address and display name to manage your account.'),
              _policySection(context, 'Orders and delivery',
                  'Order records include products, payment choice, recipient name, phone number, city, and delivery address so orders can be fulfilled and tracked.'),
              _policySection(context, 'Shopping preferences',
                  'Your cart, saved products, saved addresses, and notification preferences are associated with your account. Recently viewed products are stored locally on this device.'),
              _policySection(context, 'Payments',
                  'The current online payment choice is a demo and does not collect card numbers or charge money.'),
              _policySection(context, 'Storage and control',
                  'Buyora uses Supabase to store account and shopping data. You can remove saved addresses and favorites in the app. Order records may be retained to operate the store.'),
              Text(
                buyoraText(context,
                    'This in-app summary should be reviewed and completed with Buyora support contact details before public release.'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      );

  Widget _policySection(BuildContext context, String title, String body) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(buyoraText(context, title),
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Text(body, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      );
}

class _ProfileEmpty extends StatelessWidget {
  const _ProfileEmpty(
      {required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(icon,
                  size: 34, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 10),
              Text(buyoraText(context, title),
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(buyoraText(context, message), textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

class _ProfileError extends StatelessWidget {
  const _ProfileError();

  @override
  Widget build(BuildContext context) => const _ProfileEmpty(
        icon: Icons.cloud_off_outlined,
        title: 'Could not load this section',
        message: 'Check your connection and try again.',
      );
}
