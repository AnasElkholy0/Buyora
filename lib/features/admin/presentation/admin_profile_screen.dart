import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/services/supabase_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/entrance_animation.dart';
import '../../../shared/providers/theme_provider.dart';
import '../../../shared/widgets/language_toggle_button.dart';
import '../../../shared/utils/buyora_text.dart';

class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = SupabaseConfig.client.auth.currentUser;
    final themeMode = context.watch<ThemeProvider>().themeMode;
    return Scaffold(
      appBar: AppBar(
        title: Text(buyoraText(context, 'Admin profile')),
        actions: const [LanguageToggleButton()],
      ),
      body: ListView(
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
                borderRadius: BorderRadius.circular(27),
              ),
              child: Row(
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      borderRadius: BorderRadius.circular(21),
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: AppTheme.charcoal,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (user?.userMetadata?['name'] as String?) ??
                              'Buyora administrator',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user?.email ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.76),
                                  ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            buyoraText(context, 'STORE ADMIN'),
                            style: TextStyle(
                              color: AppTheme.primary,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 26),
          Text(buyoraText(context, 'Appearance'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          EntranceAnimation(
            delay: const Duration(milliseconds: 90),
            child: Card(
              child: RadioGroup<ThemeMode>(
                groupValue: themeMode,
                onChanged: (mode) {
                  if (mode != null) {
                    context.read<ThemeProvider>().setThemeMode(mode);
                  }
                },
                child: Column(
                  children: [
                    RadioListTile<ThemeMode>(
                        value: ThemeMode.system,
                        title: Text(buyoraText(context, 'System'))),
                    Divider(height: 1),
                    RadioListTile<ThemeMode>(
                        value: ThemeMode.light,
                        title: Text(buyoraText(context, 'Light'))),
                    Divider(height: 1),
                    RadioListTile<ThemeMode>(
                        value: ThemeMode.dark,
                        title: Text(buyoraText(context, 'Dark'))),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          EntranceAnimation(
            delay: const Duration(milliseconds: 150),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.logout_rounded),
                title: Text(buyoraText(context, 'Sign out')),
                onTap: () async {
                  await SupabaseConfig.client.auth.signOut();
                  if (context.mounted) context.go('/login');
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
