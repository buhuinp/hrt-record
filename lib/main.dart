import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

import 'l10n.dart';
import 'pages/account.dart';
import 'pages/add_dose.dart';
import 'pages/history.dart';
import 'pages/labs.dart';
import 'pages/overview.dart';
import 'store.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HrtStore.instance.load();
  runApp(const HrtApp());
}

class HrtApp extends StatelessWidget {
  const HrtApp({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final themeMode = store.themeMode == 'dark'
            ? ThemeMode.dark
            : store.themeMode == 'light'
                ? ThemeMode.light
                : ThemeMode.system;
        return PrismApp(
          title: 'HRT 血药',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF7C5CBF),
              brightness: Brightness.light,
              style: ColorStyle.soft,
            ),
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF7C5CBF),
              brightness: Brightness.dark,
              style: ColorStyle.soft,
            ),
          ),
          themeMode: themeMode,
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
          home: const HomeShell(),
        );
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
          IconButton(
            onPressed: () => showAddDose(context),
            icon: const GlyphIcon(Glyphs.check),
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
