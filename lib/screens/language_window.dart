import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/type.dart';
import '../l10n/strings.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'settings_screen.dart' show languageNames;

/// 첫 실행 언어 창. 기기 언어를 미리 골라 두고, 누르면 뒤의 화면까지 바로 그 언어로 바뀐다.
class LanguageWindow extends StatelessWidget {
  const LanguageWindow({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final c = context.colors;
    // 상태 줄만큼 아래도 비우고 10을 더 비워, 창이 화면 한가운데보다 5 위에 오게 한다(390×844 에서 윗선 262)
    final below = MediaQuery.paddingOf(context).top + 10;
    return BlockSemantics(
      child: ColoredBox(
        color: AppTheme.dialogScrim,
        child: SafeArea(
          minimum: EdgeInsets.only(bottom: below),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Material(
                  color: c.bg,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            context.t(Msg.language),
                            style: AtlasType.name(22, 30, weight: FontWeight.w700, color: c.ink),
                          ),
                        ),
                        const SizedBox(height: 16),
                        for (final (i, (lang, name)) in languageNames.indexed) ...[
                          if (i > 0) const SizedBox(height: 8),
                          _Option(name, selected: lang == app.lang, onTap: () => app.setLang(lang)),
                        ],
                        const SizedBox(height: 14),
                        KeepText(context.t(Msg.languageLater), style: AtlasType.text(13, 20, color: c.faint)),
                        const SizedBox(height: 18),
                        SolidTap(context.t(Msg.start), size: 16, onTap: app.confirmLang),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option(this.name, {required this.selected, required this.onTap});
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: selected ? c.ink : c.chipEdge, width: selected ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: AtlasType.text(
                        17,
                        24,
                        weight: selected ? FontWeight.w500 : FontWeight.w400,
                        color: c.ink,
                      ),
                    ),
                  ),
                  Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: selected ? c.ink : c.edge, width: 2),
                    ),
                    child: selected
                        ? SizedBox.square(
                            dimension: 10,
                            child:
                                DecoratedBox(decoration: BoxDecoration(color: c.ink, shape: BoxShape.circle)),
                          )
                        : null,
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
