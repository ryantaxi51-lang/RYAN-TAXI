import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLanguage {
  static const supported = <String>['en', 'so', 'ar'];
  static String? current;
  static final ValueNotifier<String> locale = ValueNotifier<String>('so');

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('ryan_app_language');
    current = supported.contains(saved) ? saved : null;
    locale.value = current ?? 'so';
  }

  static Future<void> set(String language) async {
    if (!supported.contains(language)) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ryan_app_language', language);
    current = language;
    locale.value = language;
  }

  static String text({required String en, required String so, required String ar}) {
    switch (locale.value) {
      case 'en': return en;
      case 'ar': return ar;
      default: return so;
    }
  }

  static bool get isArabic => locale.value == 'ar';
}

class LanguageSelectionScreen extends StatelessWidget {
  const LanguageSelectionScreen({super.key});

  Future<void> _choose(BuildContext context, String code) async {
    await AppLanguage.set(code);
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF191919),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.language_rounded, color: Color(0xFF43A653), size: 66),
                  const SizedBox(height: 22),
                  const Text('Choose your language',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  const Text('Dooro luuqaddaada • اختر لغتك',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 16)),
                  const SizedBox(height: 30),
                  _LanguageOption(
                    title: 'English',
                    subtitle: 'Continue in English',
                    code: 'en',
                    onTap: () => _choose(context, 'en'),
                  ),
                  const SizedBox(height: 12),
                  _LanguageOption(
                    title: 'Soomaali',
                    subtitle: 'Ku sii wad Af-Soomaali',
                    code: 'so',
                    onTap: () => _choose(context, 'so'),
                  ),
                  const SizedBox(height: 12),
                  _LanguageOption(
                    title: 'العربية',
                    subtitle: 'المتابعة باللغة العربية',
                    code: 'ar',
                    onTap: () => _choose(context, 'ar'),
                    rtl: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.title,
    required this.subtitle,
    required this.code,
    required this.onTap,
    this.rtl = false,
  });

  final String title;
  final String subtitle;
  final String code;
  final VoidCallback onTap;
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF263238),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Row(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            children: [
              const Icon(Icons.check_circle_outline, color: Color(0xFF43A653), size: 25),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: rtl ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 3),
                    Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white54),
            ],
          ),
        ),
      ),
    );
  }
}

class LanguagePickerButton extends StatelessWidget {
  const LanguagePickerButton({super.key});

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LanguageSelectionScreen()),
      ),
      icon: const Icon(Icons.language, size: 18),
      label: const Text('Language / Luuqad / اللغة'),
    );
  }
}
