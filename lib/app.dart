import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/ads.dart';
import 'core/licenses.dart';
import 'core/tabs.dart';
import 'core/theme.dart';
import 'core/type.dart';
import 'l10n/strings.dart';
import 'models/locomotive.dart';
import 'screens/dictionary_screen.dart';
import 'screens/language_window.dart';
import 'screens/map_screen.dart';
import 'screens/saved_screen.dart';
import 'screens/timeline_screen.dart';
import 'state/app_state.dart';
import 'widgets/atlas_icon.dart';
import 'widgets/common.dart';

class SteamAtlasApp extends StatefulWidget {
  const SteamAtlasApp({super.key, this.state, this.ads});

  /// 시험에서 미리 준비한 상태를 넣을 때.
  final AppState? state;

  /// 광고를 받아 오는 곳. 없으면 광고 자리도 없다.
  final AdSource? ads;

  @override
  State<SteamAtlasApp> createState() => _SteamAtlasAppState();
}

class _SteamAtlasAppState extends State<SteamAtlasApp> {
  late final AppState _state = widget.state ?? AppState();

  @override
  void initState() {
    super.initState();
    registerLicenses();
    _state.init();
  }

  @override
  void dispose() {
    if (widget.state == null) _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _state),
        Provider.value(value: widget.ads),
      ],
      child: Builder(
        builder: (context) => MaterialApp(
          title: 'Steam Atlas',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: context.select<AppState, ThemeMode>((a) => a.themeMode),
          locale: Locale(context.lang.name),
          supportedLocales: [for (final l in Lang.values) Locale(l.name)],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) {
            // 상태 막대의 글자색을 밝기에 맞춘다
            final dark = Theme.of(context).brightness == Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: context.colors.bg,
                systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
              ),
              child: child!,
            );
          },
          home: const AppShell(),
        ),
      ),
    );
  }
}

/// 아래 탭 넷(사전, 연표, 지도, 저장)과 첫 실행 언어 창.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppTab _tab = AppTab.dictionary;

  /// 한 번 연 탭만 만들어 둔다. 지도는 처음 열 때 만든다.
  final _opened = {AppTab.dictionary};

  void _go(AppTab tab) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _tab = tab;
      _opened.add(tab);
    });
  }

  static Widget _screen(AppTab tab) => switch (tab) {
        AppTab.dictionary => const DictionaryScreen(),
        AppTab.timeline => const TimelineScreen(),
        AppTab.map => const MapScreen(),
        AppTab.saved => const SavedScreen(),
      };

  @override
  Widget build(BuildContext context) {
    final failed = context.select<AppState, bool>((a) => a.error != null);
    final ready = context.select<AppState, bool>((a) => a.isReady);
    final chooseLanguage = context.select<AppState, bool>((a) => a.needsLanguageChoice);

    if (failed) {
      return Scaffold(
        body: SafeArea(
          child: WideBox(
            child: EmptyNote(
              context.t(Msg.loadFailed),
              action: context.t(Msg.retry),
              onAction: context.read<AppState>().init,
            ),
          ),
        ),
      );
    }
    if (!ready) return const Scaffold();

    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    // 다른 탭에서 뒤로를 누르면 사전으로 돌아오고, 사전에서 누르면 앱을 나간다
    return PopScope(
      canPop: _tab == AppTab.dictionary,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(AppTab.dictionary);
      },
      child: Stack(
        children: [
          Scaffold(
            body: IndexedStack(
              index: _tab.index,
              children: [
                for (final t in AppTab.values) _opened.contains(t) ? _screen(t) : const SizedBox.shrink(),
              ],
            ),
            bottomNavigationBar: typing ? null : AtlasNavBar(tab: _tab, onChanged: _go),
          ),
          if (chooseLanguage) const LanguageWindow(),
        ],
      ),
    );
  }
}

/// 아래 탭 막대. 넓은 화면에서는 위의 선만 끝까지 긋고 단추는 가운데에 모은다.
class AtlasNavBar extends StatelessWidget {
  const AtlasNavBar({super.key, required this.tab, required this.onChanged});
  final AppTab tab;
  final ValueChanged<AppTab> onChanged;

  static const _items = {
    AppTab.dictionary: (AtlasIcons.dictionary, Msg.tabDictionary),
    AppTab.timeline: (AtlasIcons.timeline, Msg.tabTimeline),
    AppTab.map: (AtlasIcons.map, Msg.tabMap),
    AppTab.saved: (AtlasIcons.bookmark, Msg.tabSaved),
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.bg,
      shape: Border(top: BorderSide(color: c.hairline)),
      child: SafeArea(
        top: false,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: WideBox(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 57), // 위의 선 1px 까지
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final t in AppTab.values)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: t == tab,
                          child: InkWell(
                            onTap: () => onChanged(t),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AtlasIcon(_items[t]!.$1, color: t == tab ? c.ink : c.faint),
                                const SizedBox(height: 3),
                                Text(
                                  context.t(_items[t]!.$2),
                                  style: AtlasType.text(
                                    12,
                                    16,
                                    weight: t == tab ? FontWeight.w700 : FontWeight.w400,
                                    color: t == tab ? c.ink : c.faint,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
