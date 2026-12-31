import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/providers.dart';
import '../../../shared/widgets/app_backdrop.dart';

enum LegalDocument { privacy, terms }

enum LegalLanguage { en, hi }

/// In-app viewer for Privacy Policy / Terms (EN + HI) so users can read
/// offline and Play reviewers can verify disclosure without leaving the app.
class LegalDocumentScreen extends ConsumerStatefulWidget {
  const LegalDocumentScreen({
    super.key,
    required this.document,
    this.initialLanguage,
  });

  final LegalDocument document;
  final LegalLanguage? initialLanguage;

  @override
  ConsumerState<LegalDocumentScreen> createState() => _LegalDocumentScreenState();
}

class _LegalDocumentScreenState extends ConsumerState<LegalDocumentScreen> {
  late LegalLanguage _language;
  late Future<String> _loadFuture;

  @override
  void initState() {
    super.initState();
    final AppLanguage appLang = ref.read(appLanguageControllerProvider);
    _language = widget.initialLanguage ??
        (appLang == AppLanguage.hi ? LegalLanguage.hi : LegalLanguage.en);
    _loadFuture = _load();
  }

  String get _assetPath {
    switch (widget.document) {
      case LegalDocument.privacy:
        return _language == LegalLanguage.hi
            ? AppConstants.privacyPolicyAssetHi
            : AppConstants.privacyPolicyAssetEn;
      case LegalDocument.terms:
        return _language == LegalLanguage.hi
            ? AppConstants.termsOfServiceAssetHi
            : AppConstants.termsOfServiceAssetEn;
    }
  }

  String get _title {
    final bool hi = _language == LegalLanguage.hi;
    switch (widget.document) {
      case LegalDocument.privacy:
        return hi ? 'गोपनीयता नीति' : 'Privacy policy';
      case LegalDocument.terms:
        return hi ? 'नियम और शर्तें' : 'Terms & Conditions';
    }
  }

  Future<String> _load() => rootBundle.loadString(_assetPath);

  void _setLanguage(LegalLanguage language) {
    if (language == _language) return;
    setState(() {
      _language = language;
      _loadFuture = _load();
    });
  }

  void _handleLink(String text, String? href, String title) {
    final String h = (href ?? '').toLowerCase();
    final String t = text.toLowerCase();
    if (h.contains('hi') || t.contains('हिंदी') || t.contains('hindi')) {
      _setLanguage(LegalLanguage.hi);
    } else if (h.contains('en') || t.contains('english')) {
      _setLanguage(LegalLanguage.en);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SegmentedButton<LegalLanguage>(
              segments: const <ButtonSegment<LegalLanguage>>[
                ButtonSegment<LegalLanguage>(
                  value: LegalLanguage.en,
                  label: Text('EN'),
                ),
                ButtonSegment<LegalLanguage>(
                  value: LegalLanguage.hi,
                  label: Text('हिं'),
                ),
              ],
              selected: <LegalLanguage>{_language},
              onSelectionChanged: (Set<LegalLanguage> next) {
                _setLanguage(next.first);
              },
            ),
          ),
        ],
      ),
      body: AppBackdrop(
        child: FutureBuilder<String>(
          future: _loadFuture,
          builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError || snapshot.data == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _language == LegalLanguage.hi
                        ? 'दस्तावेज़ लोड नहीं हो सका।\n${snapshot.error ?? ''}'
                        : 'Could not load document.\n${snapshot.error ?? ''}',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            return Markdown(
              data: snapshot.data!,
              selectable: true,
              onTapLink: _handleLink,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                p: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45),
                h1: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                h2: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                h3: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                a: TextStyle(
                  color: colors.primary,
                  decoration: TextDecoration.underline,
                ),
                tableBody: Theme.of(context).textTheme.bodySmall,
                tableHead: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            );
          },
        ),
      ),
    );
  }
}
