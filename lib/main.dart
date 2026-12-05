import 'package:flutter/material.dart';
import 'l10n/app_strings.dart';
import 'screens/projects_screen.dart';

void main() {
  runApp(const PatternStudioApp());
}

class PatternStudioApp extends StatefulWidget {
  const PatternStudioApp({super.key});

  @override
  State<PatternStudioApp> createState() => _PatternStudioAppState();
}

class _PatternStudioAppState extends State<PatternStudioApp> {
  final AppLocaleController _localeController = AppLocaleController();

  static const Color _topBarSurface = Color(0xFFD9DDE3);
  static const Color _surfaceColor = Color(0xFFE5E7EB);
  static const Color _backgroundColor = Color(0xFFF3F4F6);
  static const Color _activeAccent = Color(0xFF1F2937);
  static const Color _activeText = Colors.white;
  static const Color _borderColor = Color(0xFF6B7280);

  @override
  void dispose() {
    _localeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const colorScheme = ColorScheme.light(
      primary: _activeAccent,
      onPrimary: _activeText,
      secondary: Color(0xFF4B5563),
      onSecondary: _activeText,
      surface: _surfaceColor,
      onSurface: Colors.black87,
      surfaceContainerHighest: _topBarSurface,
      outline: _borderColor,
      outlineVariant: Color(0xFF9CA3AF),
    );

    return AppLocaleScope(
      controller: _localeController,
      child: AnimatedBuilder(
        animation: _localeController,
        builder: (context, _) {
          final strings = AppStrings(_localeController.language);
          return MaterialApp(
            title: strings.appTitle,
            locale: _localeController.locale,
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              useMaterial3: true,
              colorScheme: colorScheme,
              scaffoldBackgroundColor: _backgroundColor,
              appBarTheme: const AppBarTheme(
                backgroundColor: _topBarSurface,
                foregroundColor: Colors.black87,
                surfaceTintColor: Colors.transparent,
                elevation: 6,
                shadowColor: Colors.black54,
              ),
              dialogTheme: DialogThemeData(
                backgroundColor: _surfaceColor,
                surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: _borderColor, width: 1.0),
                ),
              ),
              bottomSheetTheme: const BottomSheetThemeData(
                backgroundColor: _surfaceColor,
                surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                  side: BorderSide(color: _borderColor, width: 1.0),
                ),
              ),
              inputDecorationTheme: InputDecorationTheme(
                filled: true,
                fillColor: Colors.white70,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _activeAccent, width: 1.8),
                ),
              ),
              sliderTheme: const SliderThemeData(
                activeTrackColor: _activeAccent,
                inactiveTrackColor: Colors.black26,
                thumbColor: _activeAccent,
                overlayColor: Color(0x261F2937),
              ),
              switchTheme: SwitchThemeData(
                thumbColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) return _activeText;
                  return Colors.black54;
                }),
                trackColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) return _activeAccent;
                  return Colors.black26;
                }),
                trackOutlineColor: WidgetStateProperty.all(_borderColor),
              ),
              checkboxTheme: CheckboxThemeData(
                fillColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) return _activeAccent;
                  return Colors.white70;
                }),
                checkColor: WidgetStateProperty.all(_activeText),
                side: const BorderSide(color: _borderColor, width: 1.2),
              ),
            ),
            home: const ProjectsScreen(),
          );
        },
      ),
    );
  }
}