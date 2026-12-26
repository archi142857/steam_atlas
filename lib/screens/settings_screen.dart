import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/illustrations.dart';
import '../core/licenses.dart';
import '../core/links.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../l10n/strings.dart';
import '../models/locomotive.dart';
import '../state/app_state.dart';
import '../widgets/atlas_icon.dart';
import '../widgets/common.dart';

/// 설정 — 화면(밝기, 언어), 삽화, 제원, 지도, 기록, 정보.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static Future<void> push(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
      );

  /// 앱에 실은 문헌 수. 같은 책이 여러 곳에 나오면 한 번만 센다.
  static int _works(AppState app) {
    final repo = app.repo!;
    return {
      for (final l in repo.all) ...l.furtherReading.map((r) => r.dedupeKey),
      for (final k in repo.countries) ...k.references.map((r) => r.dedupeKey),
      ...repo.generalReferences.map((r) => r.dedupeKey),
    }.length;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final stats = app.repo!.stats;
    final p = context.phrases;
    final lang = app.lang;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WideBox(child: PageHeader(title: context.t(Msg.settings))),
            Expanded(
              child: InkArea(
                child: WideList(
                  side: 20,
                  bottom: 32 + MediaQuery.paddingOf(context).bottom,
                  children: [
                    SectionTitle(context.t(Msg.display), top: 16),
                    RuledBox(
                      children: [
                        _Choice(
                          context.t(Msg.appearance),
                          Segments<ThemeMode>(
                            value: app.themeMode,
                            onChanged: app.setThemeMode,
                            items: [
                              (ThemeMode.system, context.t(Msg.followDevice)),
                              (ThemeMode.light, context.t(Msg.light)),
                              (ThemeMode.dark, context.t(Msg.dark)),
                            ],
                          ),
                        ),
                        _Choice(
                          context.t(Msg.language),
                          Segments<Lang>(value: lang, onChanged: app.setLang, items: languageNames),
                        ),
                      ],
                    ),
                    SectionTitle(context.t(Msg.illustrations)),
                    RuledBox(
                      children: [
                        _Choice(
                          context.t(Msg.defaultView),
                          help: context.t(Msg.defaultViewHelp),
                          Segments<IllustrationPhase>(
                            value: app.illustrationPhase,
                            onChanged: app.setIllustrationPhase,
                            items: [
                              for (final v in IllustrationPhase.values)
                                (v, app.illustrations.phaseLabel(v, lang)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SectionTitle(context.t(Msg.specifications)),
                    RuledBox(
                      children: [
                        _Choice(
                          context.t(Msg.units),
                          Segments<bool>(
                            value: app.showOriginalUnits,
                            onChanged: app.setShowOriginalUnits,
                            items: [
                              (false, context.t(Msg.metricOnly)),
                              (true, context.t(Msg.withOriginalUnits)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SectionTitle(context.t(Msg.tabMap)),
                    RuledBox(
                      children: [
                        _Choice(
                          context.t(Msg.onlineMap),
                          help: context.t(Msg.onlineMapHelp),
                          onTap: () => app.setOnlineTiles(!app.onlineTiles), // 줄 어디를 눌러도 바뀐다
                          reach: AtlasSwitch.reach,
                          AtlasSwitch(
                            value: app.onlineTiles,
                            onChanged: app.setOnlineTiles,
                            label: context.t(Msg.onlineMap),
                          ),
                        ),
                      ],
                    ),
                    SectionTitle(context.t(Msg.savedData)),
                    RuledBox(
                      children: [
                        _Record(
                          context.t(Msg.savedEntries),
                          count: app.favorites.length,
                          action: context.t(Msg.clearAll),
                          question: Msg.clearSavedTitle,
                          onClear: app.clearFavorites,
                        ),
                        _Record(
                          context.t(Msg.recentlyViewed),
                          count: app.recentIds.length,
                          action: context.t(Msg.clear),
                          question: Msg.clearRecentTitle,
                          onClear: app.clearRecent,
                        ),
                      ],
                    ),
                    SectionTitle(context.t(Msg.about)),
                    RuledBox(
                      children: [
                        _About(context.t(Msg.entries), p.collection(stats.total, stats.countries)),
                        _About(context.t(Msg.factChecked),
                            p.verified(stats.verified, stats.total - stats.verified)),
                        _About(context.t(Msg.references), p.works(_works(app))),
                        _About(context.t(Msg.mapData), 'Natural Earth'),
                        _About(context.t(Msg.version), appVersion),
                        for (final (label, page) in const [
                          (Msg.privacyPolicy, SitePage.privacy),
                          (Msg.contact, SitePage.support),
                        ])
                          _Open(context.t(label), link: true, onTap: () => openLink(context, page.url(lang))),
                        _Open(context.t(Msg.licenses), onTap: () => _showLicenses(context)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 언어 이름은 늘 그 언어로 적는다.
const languageNames = [(Lang.ko, '한국어'), (Lang.en, 'English')];

/// 이름과 고르는 칸 한 줄. 자리가 모자라면 고르는 칸을 아랫줄로 내린다. [help] 는 그 아래 도움말.
///
/// [reach] 는 [control] 이 보이는 모습 위아래로 더 차지하는 누르는 자리다. 둘레의 여백에서 그만큼 뺀다.
class _Choice extends StatelessWidget {
  const _Choice(this.label, this.control, {this.help, this.onTap, this.reach = Segments.reach});
  final String label;
  final Widget control;
  final String? help;
  final VoidCallback? onTap;
  final double reach;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final row = Padding(
      padding: EdgeInsets.only(top: (help == null ? 11 : 12) - reach, bottom: help == null ? 11 - reach : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8 - reach * 2, // 두 줄이 되면 이름과 칸 사이가 8 로 보인다
            children: [
              Padding(
                padding: EdgeInsets.symmetric(vertical: reach),
                child: KeepText(label, style: AtlasType.text(15, 22, color: c.ink)),
              ),
              control,
            ],
          ),
          if (help != null) ...[
            SizedBox(height: 8 - reach),
            KeepText(help!, style: AtlasType.text(12, 18, color: c.faint)),
          ],
        ],
      ),
    );
    return LineBelow(
      child: onTap == null ? row : InkWell(onTap: onTap, excludeFromSemantics: true, child: row),
    );
  }
}

/// 남아 있는 기록 한 줄 — 수와 지우기. 지우기 전에 한 번 묻는다.
class _Record extends StatelessWidget {
  const _Record(
    this.label, {
    required this.count,
    required this.action,
    required this.question,
    required this.onClear,
  });

  final String label;
  final int count;
  final String action;
  final Msg question;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LineBelow(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            Expanded(child: KeepText(label, style: AtlasType.text(15, 22, color: c.ink))),
            const SizedBox(width: 12),
            Text('$count', style: AtlasType.text(15, 22, tabular: true, color: c.sub)),
            if (count > 0) ...[
              const SizedBox(width: 4),
              TextTap(
                action,
                size: 13,
                line: 20,
                padding: const EdgeInsets.only(left: 18), // 'Clear' 도 누르는 폭이 44 를 넘는다
                onTap: () async {
                  final ok = await confirm(
                    context,
                    title: question.of(context.phrasesRead.lang),
                    action: action,
                  );
                  if (ok) onClear();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _About extends StatelessWidget {
  const _About(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LineBelow(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            SizedBox(width: 96, child: KeepText(label, style: AtlasType.text(13, 18, color: c.faint))),
            Expanded(child: KeepText(value, style: AtlasType.text(15, 22, tabular: true, color: c.ink))),
          ],
        ),
      ),
    );
  }
}

/// 글꼴, 패키지의 라이선스 전문.
void _showLicenses(BuildContext context) {
  final lang = context.phrasesRead.lang;
  final rights = [appCopyright, Msg.ownLicenses.of(lang), Msg.illustrationRights.of(lang)];
  showLicensePage(
    context: context,
    applicationName: 'Steam Atlas',
    applicationVersion: appVersion,
    applicationLegalese: rights.map(Fmt.keepAll).join('\n'),
  );
}

/// 누르면 다른 화면이나 바깥 페이지([link])를 여는 줄.
class _Open extends StatelessWidget {
  const _Open(this.label, {this.link = false, required this.onTap});
  final String label;
  final bool link;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LineBelow(
      child: Semantics(
        button: !link,
        link: link,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                Expanded(child: KeepText(label, style: AtlasType.text(15, 22, color: c.ink))),
                AtlasIcon(AtlasIcons.chevron, size: 16, color: c.faint),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
