import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../l10n/app_localizations.dart';
import '../theme/app_theme_colors.dart';
import 'locale_provider.dart';

class LanguageSelectorWidget extends ConsumerWidget {
  const LanguageSelectorWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final currentLocale = ref.watch(localeProvider);

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _showLanguageSheet(context, ref, currentLocale),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.ox.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.ox.divider),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF14B8C8).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.language,
                  size: 18, color: Color(0xFF14B8C8)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.languageSelectorTitle,
                    style: TextStyle(
                      color: context.ox.textStrong,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Inter',
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    localeDisplayNames[currentLocale.languageCode] ??
                        currentLocale.languageCode,
                    style: TextStyle(
                      color: context.ox.textMuted,
                      fontSize: 12,
                      fontFamily: 'Inter',
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: context.ox.textMuted),
          ],
        ),
      ),
    );
  }

  void _showLanguageSheet(
      BuildContext context, WidgetRef ref, Locale currentLocale) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.ox.surface,
      useRootNavigator: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) =>
          _LanguageSheet(currentLocale: currentLocale, ref: ref),
    );
  }
}

class _LanguageSheet extends StatelessWidget {
  const _LanguageSheet({required this.currentLocale, required this.ref});

  final Locale currentLocale;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        MediaQuery.of(context).viewPadding.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.ox.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            t.languageSelectorTitle,
            style: TextStyle(
              color: context.ox.textStrong,
              fontWeight: FontWeight.w700,
              fontFamily: 'Inter',
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 16),
          ...supportedLocales.map((locale) {
            final isSelected =
                locale.languageCode == currentLocale.languageCode;
            return _LocaleOption(
              locale: locale,
              isSelected: isSelected,
              onTap: () {
                ref.read(localeProvider.notifier).setLocale(locale);
                Navigator.pop(context);
              },
            );
          }),
        ],
      ),
    );
  }
}

class _LocaleOption extends StatelessWidget {
  const _LocaleOption({
    required this.locale,
    required this.isSelected,
    required this.onTap,
  });

  final Locale locale;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF14B8C8).withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF14B8C8)
                : context.ox.divider,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                localeDisplayNames[locale.languageCode] ??
                    locale.languageCode,
                style: TextStyle(
                  color: isSelected
                      ? const Color(0xFF14B8C8)
                      : context.ox.textStrong,
                  fontWeight:
                      isSelected ? FontWeight.w600 : FontWeight.w400,
                  fontFamily: 'Inter',
                  fontSize: 15,
                ),
              ),
            ),
            if (isSelected)
              const Icon(Icons.check,
                  size: 18, color: Color(0xFF14B8C8)),
          ],
        ),
      ),
    );
  }
}
