import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/type.dart';
import '../l10n/strings.dart';
import '../models/locomotive.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/loco_row.dart';
import 'compare_screen.dart';
import 'detail_screen.dart';

/// 저장 탭 — 비교에 넣은 두 량, 저장한 항목, 최근 본 항목.
class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final lang = app.lang;
    final compared = app.compareLocos;
    final saved = app.favoriteLocos;
    final recent = app.recentLocos;
    final canEdit = compared.isNotEmpty || saved.isNotEmpty;
    if (!canEdit) _editing = false; // 다 뺐으면 편집도 끝난다
    final editing = _editing;
    final c = context.colors;

    Widget row(Locomotive l, {VoidCallback? onRemove}) => LineBelow(
          child: LocoRow.compact(
            loco: l,
            onTap: () => DetailScreen.push(context, l.id),
            onRemove: onRemove,
          ),
        );
    const note = EdgeInsets.symmetric(vertical: 12);

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TabHeader(
            title: context.t(Msg.tabSaved),
            trailing: [
              if (canEdit)
                TextTap(
                  context.t(editing ? Msg.done : Msg.edit),
                  strong: editing,
                  onTap: () => setState(() => _editing = !editing),
                ),
            ],
          ),
          Expanded(
            child: InkArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                children: [
                  SectionTitle(context.t(Msg.compare), top: 8, side: '${compared.length} / 2'),
                  RuledBox(
                    children: [
                      if (compared.isEmpty) EmptyNote(context.t(Msg.noCompare), padding: note),
                      if (editing)
                        for (final l in compared) row(l, onRemove: () => app.toggleCompare(l.id))
                      else if (compared.isNotEmpty)
                        LineBelow(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      KeepText(
                                        compared.map((l) => l.nameOf(lang)).join(', '),
                                        style: AtlasType.name(16, 22, color: c.ink),
                                      ),
                                      if (compared.length == 1)
                                        KeepText(
                                          context.t(Msg.oneMore),
                                          style: AtlasType.text(13, 20, color: c.faint),
                                        ),
                                    ],
                                  ),
                                ),
                                if (compared.length == 2) ...[
                                  const SizedBox(width: 12),
                                  OutlineTap(context.t(Msg.sideBySide),
                                      onTap: () => CompareScreen.push(context)),
                                ],
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  SectionTitle(context.t(Msg.savedEntries), side: '${saved.length}'),
                  RuledBox(
                    children: [
                      if (saved.isEmpty) EmptyNote(context.t(Msg.noSaved), padding: note),
                      for (final l in saved)
                        row(l, onRemove: editing ? () => app.toggleFavorite(l.id) : null),
                    ],
                  ),
                  SectionTitle(
                    context.t(Msg.recentlyViewed),
                    side: recent.isEmpty ? null : context.t(Msg.clear),
                    onSide: () async {
                      final ok = await confirm(
                        context,
                        title: Msg.clearRecentTitle.of(lang),
                        action: Msg.clear.of(lang),
                      );
                      if (ok) app.clearRecent();
                    },
                  ),
                  RuledBox(
                    children: [
                      if (recent.isEmpty) EmptyNote(context.t(Msg.noRecent), padding: note),
                      for (final l in recent) row(l),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
