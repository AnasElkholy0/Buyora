import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/language_provider.dart';

class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageProvider>();
    return IconButton(
      tooltip: language.isArabic ? 'Switch to English' : 'التبديل إلى العربية',
      onPressed: () => context.read<LanguageProvider>().toggleLanguage(),
      icon: const Icon(Icons.translate_rounded),
    );
  }
}
