import 'package:material_ui/material_ui.dart';

const _orange = Color(0xFFFF9A3D);
const _panel = Color(0xFF191615);
const _field = Color(0xCC14100F);

ThemeData appTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: _orange,
    brightness: Brightness.dark,
  ).copyWith(primary: _orange, onPrimary: Colors.black);
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: color),
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      centerTitle: true,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: _panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        minimumSize: const Size(64, 54),
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: _field,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 54),
        side: BorderSide.none,
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: Colors.white),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
      shape: StadiumBorder(),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: _field,
      selectedColor: Colors.white,
      checkmarkColor: Colors.black,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      labelStyle: TextStyle(
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.black
              : Colors.white,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: _field,
      border: border(Colors.white24),
      enabledBorder: border(Colors.white24),
      focusedBorder: border(_orange),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: _panel,
      indicatorColor: Color(0x55FF9A3D),
    ),
  );
}

/// A Scaffold on a dark background with a warm glow rising from the bottom.
class GlowScaffold extends StatelessWidget {
  const GlowScaffold({
    super.key,
    this.appBar,
    this.body,
    this.floatingActionButton,
    this.bottomNavigationBar,
  });

  final PreferredSizeWidget? appBar;
  final Widget? body, floatingActionButton, bottomNavigationBar;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0A0302), Color(0xFF1C0704), Color(0xFF4F1408)],
      ),
    ),
    child: Scaffold(
      appBar: appBar,
      body: body,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
    ),
  );
}

/// The bright rounded card that holds each screen's headline content.
class HeroPanel extends StatelessWidget {
  const HeroPanel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(34),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF160302),
          Color(0xFF6E1409),
          Color(0xFFB62C12),
          Color(0xFFD9661A),
        ],
      ),
      boxShadow: const [
        BoxShadow(color: Color(0x66E8771F), blurRadius: 32, spreadRadius: -6),
      ],
    ),
    child: child,
  );
}
