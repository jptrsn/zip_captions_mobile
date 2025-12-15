import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/locale_provider.dart';
import '../../providers/locale_info_provider.dart';

/// Language selection tab in settings
///
/// Allows users to:
/// - Use system language (default)
/// - Override with a specific language
///
/// Uses Provider to access and update the LocaleProvider
class LanguageSettingsTab extends StatefulWidget {
  const LanguageSettingsTab({super.key});

  @override
  State<LanguageSettingsTab> createState() => _LanguageSettingsTabState();
}

class _LanguageSettingsTabState extends State<LanguageSettingsTab> {
  String? _expandedLanguage; // Tracks which language's variants are showing

  @override
  void initState() {
    super.initState();
    // Load available locales when tab opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final localeInfo = Provider.of<LocaleInfoProvider>(
        context,
        listen: false,
      );
      localeInfo.loadLocales();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localeProvider = Provider.of<LocaleProvider>(context);
    final localeInfo = Provider.of<LocaleInfoProvider>(context);

    // Get current selections
    final currentSpeechLocale = localeProvider.speechLocaleId;
    final currentUILocale = localeProvider.locale;

    // Languages we support in the UI
    final supportedLanguages = [
      {'code': 'en', 'name': 'English'},
      {'code': 'fr', 'name': 'Français'},
      {'code': 'es', 'name': 'Español'},
    ];

    return ListView(
      children: [
        // Instruction text
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            l10n.selectLanguage,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),

        // System Default option
        ListTile(
          title: Text(l10n.systemDefault),
          trailing: currentUILocale == null && currentSpeechLocale == null
              ? const Icon(Icons.check)
              : null,
          onTap: () {
            localeProvider.setLocale(null);
            localeProvider.setSpeechLocale(null);
            setState(() {
              _expandedLanguage = null;
            });
          },
        ),

        const Divider(),

        // Language options with expandable locale variants
        ...supportedLanguages.map((lang) {
          final languageCode = lang['code']!;
          final languageName = lang['name']!;
          final isExpanded = _expandedLanguage == languageCode;
          final isSelected = currentUILocale?.languageCode == languageCode;

          // Get available locale variants for this language
          final variants = localeInfo.getLocalesForLanguage(languageCode);

          return Column(
            children: [
              ListTile(
                title: Text(languageName),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSelected) const Icon(Icons.check),
                    if (variants.isNotEmpty)
                      Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
                  ],
                ),
                onTap: () {
                  // Set UI locale
                  localeProvider.setLocale(Locale(languageCode));
                  // Clear speech locale (use default for this language)
                  localeProvider.setSpeechLocale(null);
                  // Toggle expansion
                  setState(() {
                    _expandedLanguage = isExpanded ? null : languageCode;
                  });
                },
              ),

              // Show locale variants if expanded
              if (isExpanded && variants.isNotEmpty)
                ...variants.map((variant) {
                  final isVariantSelected =
                      currentSpeechLocale == variant.localeId;

                  return Padding(
                    padding: const EdgeInsets.only(left: 32.0),
                    child: ListTile(
                      title: Text(variant.name),
                      subtitle: Text(variant.localeId),
                      trailing: isVariantSelected
                          ? const Icon(Icons.check)
                          : null,
                      onTap: () {
                        localeProvider.setSpeechLocale(variant.localeId);
                      },
                    ),
                  );
                }),
            ],
          );
        }),
      ],
    );
  }
}
