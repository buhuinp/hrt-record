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

ColorScheme _pureScheme(ColorScheme base, Brightness brightness) {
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
        );
        final darkScheme = _pureScheme(
          ColorScheme.fromSeed(
            seedColor: Color(t.seedColor),
            brightness: Brightness.dark,
            style: t.style,
          ),
          Brightness.dark,
        );
        return PrismApp(
          title: 'HRT 血药',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: lightScheme,
            scaffoldBackgroundColor: const Color(0xFFFFFFFF),
          ),
          darkTheme: ThemeData(
            colorScheme: darkScheme,
            scaffoldBackgroundColor: const Color(0xFF000000),
          ),
          themeMode: themeMode,
          textScale: t.textScale,
          liquidGlass: t.glassEnabled
              ? (t.glassQuality == 'ultra'
                  ? LiquidGlassQuality.ultra
                  : LiquidGlassQuality.standard)
              : null,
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

  @override
  Widget build(BuildContext context) {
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
      foot: NavigationDock(
        destinations: const [
          NavigationDestination(glyph: Glyphs.pin, label: '概览'),
          NavigationDestination(glyph: Glyphs.dragHandle, label: '记录'),
          NavigationDestination(glyph: Glyphs.eye, label: '化验'),
          NavigationDestination(glyph: Glyphs.more, label: '账户'),
        ],
        selectedIndex: _index,
        onSelected: (i) => setState(() => _index = i),
      ),
      body: IndexedStack(
        index: _index,
        children: const [
          OverviewPage(),
          HistoryPage(),
          LabsPage(),
          AccountPage(),
        ],
      ),
    );
  }
}
