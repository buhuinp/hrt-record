import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

import 'l10n.dart';
import 'pages/account.dart';
import 'pages/add_dose.dart';
import 'pages/history.dart';
import 'pages/labs.dart';
import 'pages/onboarding.dart';
import 'pages/overview.dart';
import 'store.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HrtStore.instance.load();
  runApp(const HrtApp());
}

ColorScheme _pureScheme(ColorScheme base, Brightness brightness, bool pureBlack) {
  if (brightness == Brightness.light) {
    return base.copyWith(
      surface: const Color(0xFFFFFFFF),
      surfaceBright: const Color(0xFFFFFFFF),
      surfaceContainerLowest: const Color(0xFFFFFFFF),
      surfaceContainerLow: const Color(0xFFFFFFFF),
      surfaceContainer: const Color(0xFFFFFFFF),
      surfaceContainerHigh: const Color(0xFFF4F4F4),
      surfaceContainerHighest: const Color(0xFFEDEDED),
    );
  }
  if (pureBlack) {
    return base.copyWith(
      surface: const Color(0xFF000000),
      surfaceBright: const Color(0xFF000000),
      surfaceContainerLowest: const Color(0xFF000000),
      surfaceContainerLow: const Color(0xFF080808),
      surfaceContainer: const Color(0xFF000000),
      surfaceContainerHigh: const Color(0xFF141414),
      surfaceContainerHighest: const Color(0xFF1E1E1E),
    );
  }
  return base.copyWith(
    surface: const Color(0xFF121212),
    surfaceBright: const Color(0xFF1C1C1E),
    surfaceContainerLowest: const Color(0xFF0A0A0A),
    surfaceContainerLow: const Color(0xFF161616),
    surfaceContainer: const Color(0xFF121212),
    surfaceContainerHigh: const Color(0xFF242424),
    surfaceContainerHighest: const Color(0xFF2E2E2E),
  );
}

class HrtApp extends StatelessWidget {
  const HrtApp({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final t = store.theme;
        final themeMode = t.themeMode == 'dark'
            ? ThemeMode.dark
            : t.themeMode == 'light'
                ? ThemeMode.light
                : ThemeMode.system;
        final lightScheme = _pureScheme(
          ColorScheme.fromSeed(
            seedColor: Color(t.seedColor),
            brightness: Brightness.light,
            style: t.style,
          ),
          Brightness.light,
          t.pureBlack,
        );
        final darkScheme = _pureScheme(
          ColorScheme.fromSeed(
            seedColor: Color(t.seedColor),
            brightness: Brightness.dark,
            style: t.style,
          ),
          Brightness.dark,
          t.pureBlack,
        );
        return PrismApp(
          title: 'HRT 血药',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: lightScheme,
            scaffoldBackgroundColor: const Color(0xFFFFFFFF),
            fontFamily: t.fontFamily.isEmpty ? null : t.fontFamily,
          ),
          darkTheme: ThemeData(
            colorScheme: darkScheme,
            scaffoldBackgroundColor:
                t.pureBlack ? const Color(0xFF000000) : const Color(0xFF121212),
            fontFamily: t.fontFamily.isEmpty ? null : t.fontFamily,
          ),
          themeMode: themeMode,
          textScale: t.textScaleMode == 'custom' ? t.textScale : null,
          liquidGlass: t.glassMode == 'none'
              ? null
              : (t.glassMode == 'ultra'
                  ? LiquidGlassQuality.ultra
                  : LiquidGlassQuality.standard),
          locale: const Locale('zh', 'CN'),
          supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
          localizationsDelegates: const [
            DefaultWidgetsLocalizations.delegate,
            AppUiDelegate(),
          ],
          builder: (context, child) {
            final size = MediaQuery.sizeOf(context);
            return ViewScope(
              size: size,
              isMobile: size.width < 600,
              child: child!,
            );
          },
          home: const RootGate(),
        );
      },
    );
  }
}

class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        if (!store.onboarded && store.doses.isEmpty) {
          return const OnboardingPage();
        }
        return const HomeShell();
      },
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = ['概览', '用药记录', '化验结果', '账户与设置'];
  static const _pages = [OverviewPage(), HistoryPage(), LabsPage(), AccountPage()];

  @override
  Widget build(BuildContext context) {
    final t = HrtStore.instance.theme;
    final fixedNav = t.navStyle == 'fixed';
    final body = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (child, anim) {
        if (t.tabAnimation == 'fade') {
          return FadeTransition(opacity: anim, child: child);
        }
        final offset = Tween<Offset>(
          begin: const Offset(0.06, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut));
        return SlideTransition(position: offset, child: child);
      },
      child: KeyedSubtree(key: ValueKey(_index), child: _pages[_index]),
    );
    return HrtPage(
      title: _titles[_index],
      actions: [
        if (_index == 0)
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: RoundActionButton(
              glyph: Glyphs.check,
              tooltip: '记录用药',
              onPressed: () => showAddDose(context),
            ),
          ),
      ],
      foot: fixedNav
          ? _FixedNav(selectedIndex: _index, onSelected: (i) => setState(() => _index = i))
          : NavigationDock(
              destinations: const [
                NavigationDestination(glyph: Glyphs.pin, label: '概览'),
                NavigationDestination(glyph: Glyphs.dragHandle, label: '记录'),
                NavigationDestination(glyph: Glyphs.eye, label: '化验'),
                NavigationDestination(glyph: Glyphs.more, label: '账户'),
              ],
              selectedIndex: _index,
              onSelected: (i) => setState(() => _index = i),
            ),
      footInset: fixedNav ? 62 : null,
      body: body,
    );
  }
}

class _FixedNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _FixedNav({required this.selectedIndex, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    const items = [
      (Glyphs.pin, '概览'),
      (Glyphs.dragHandle, '记录'),
      (Glyphs.eye, '化验'),
      (Glyphs.more, '账户'),
    ];
    return SizedBox(
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cs.surface,
          border: Border(top: BorderSide(color: cs.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 58,
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelected(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GlyphIcon(
                            items[i].$1,
                            size: 22,
                            color: selectedIndex == i ? cs.primary : cs.onSurfaceVariant,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            items[i].$2,
                            style: AppTextStyle.caption2.of(context, emphasized: selectedIndex == i).copyWith(
                              color: selectedIndex == i ? cs.primary : cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
