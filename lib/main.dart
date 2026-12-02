import 'dart:io' show Platform;
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:tasks_scheduler/hive_models/save_calendar_color.dart';
import 'package:tasks_scheduler/hive_models/save_task.dart';
import 'package:tasks_scheduler/l10n/app_localizations.dart';
import 'package:tasks_scheduler/providers/accent_color_provider.dart';
import 'package:tasks_scheduler/providers/calendar_color_provider.dart';
import 'package:tasks_scheduler/providers/confirmation_provider.dart';
import 'package:tasks_scheduler/providers/locale_provider.dart';
import 'package:tasks_scheduler/providers/navigation_provider.dart';
import 'package:tasks_scheduler/providers/task_provider.dart';
import 'package:tasks_scheduler/providers/theme_provider.dart';
import 'package:tasks_scheduler/screens/home_screen.dart';
import 'package:tasks_scheduler/services/notification_service.dart';
import 'package:window_size/window_size.dart' as window;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    window.setWindowTitle('PlanIt');
  }

  await initializeDateFormatting('en', null);
  await initializeDateFormatting('ru', null);
  await initializeDateFormatting('de', null);

  await Hive.initFlutter();

  Hive.registerAdapter(SaveTaskAdapter());
  Hive.registerAdapter(SaveCalendarColorAdapter());

  await Hive.openBox<SaveTask>('tasks');
  await Hive.openBox<SaveTask>('trashed');
  await Hive.openBox<SaveTask>('unsorted');

  final box = await Hive.openBox<SaveCalendarColor>('calendar_colors');

  if (box.isEmpty) {
    await box.put(
      'colors',
      SaveCalendarColor(
        todayColorValue: Colors.grey.toARGB32(),
        selectedDayColorValue: Colors.blue.toARGB32(),
      ),
    );
  }

  await initNotifications();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AccentColorProvider()),
        ChangeNotifierProvider(create: (_) => ConfirmationProvider()),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProxyProvider<LocaleProvider, TaskProvider>(
          create: (_) => TaskProvider(),
          update: (_, localeProvider, taskProvider) {
            final provider = taskProvider ?? TaskProvider();
            provider.handleLocaleChanged(localeProvider.locale);
            return provider;
          },
        ),
        ChangeNotifierProvider(create: (_) => CalendarColorProvider(box)),
      ],
      child: const PlanItApp(),
    ),
  );
}

typedef TasksSchedulerApp = PlanItApp;

ThemeData _buildTheme(ColorScheme colorScheme, {bool isOled = false}) {
  final effectiveColorScheme = isOled
      ? colorScheme.copyWith(
          surface: Colors.black,
          surfaceContainerLowest: Colors.black,
          surfaceContainerLow: const Color(0xFF0A0A0A),
          surfaceContainer: const Color(0xFF121212),
          surfaceContainerHigh: const Color(0xFF1A1A1A),
          surfaceContainerHighest: const Color(0xFF242424),
          surfaceDim: Colors.black,
          surfaceBright: const Color(0xFF181818),
        )
      : colorScheme;

  final baseTheme = ThemeData(
    useMaterial3: true,
    colorScheme: effectiveColorScheme,
    scaffoldBackgroundColor: isOled ? Colors.black : null,
    canvasColor: isOled ? Colors.black : null,
    cardColor: isOled ? const Color(0xFF101010) : null,
    fontFamily: 'Monsterrat',
  );

  return baseTheme.copyWith(
    textTheme: baseTheme.textTheme.apply(fontFamily: 'Monsterrat'),
    primaryTextTheme: baseTheme.primaryTextTheme.apply(
      fontFamily: 'Monsterrat',
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: effectiveColorScheme.primary,
        foregroundColor: effectiveColorScheme.onPrimary,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: effectiveColorScheme.primary,
        foregroundColor: effectiveColorScheme.onPrimary,
      ),
    ),
    cardTheme: CardThemeData(color: isOled ? const Color(0xFF0F0F0F) : null),
    dialogTheme: DialogThemeData(
      backgroundColor: isOled ? const Color(0xFF121212) : null,
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: isOled ? Colors.black : null,
      labelType: NavigationRailLabelType.all,
      useIndicator: true,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: isOled ? Colors.black : null,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
  );
}

class PlanItApp extends StatelessWidget {
  const PlanItApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final localeProvider = context.watch<LocaleProvider>();
    final accentProvider = context.watch<AccentColorProvider>();

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final customSeed = accentProvider.getCustomSeedColor();

        ColorScheme lightColorScheme;
        ColorScheme darkColorScheme;

        if (customSeed != null) {
          lightColorScheme = ColorScheme.fromSeed(
            seedColor: customSeed,
            brightness: Brightness.light,
          );
          darkColorScheme = ColorScheme.fromSeed(
            seedColor: customSeed,
            brightness: Brightness.dark,
          );
        } else {
          if (lightDynamic != null && darkDynamic != null) {
            lightColorScheme = lightDynamic.harmonized();
            darkColorScheme = darkDynamic.harmonized();
          } else {
            lightColorScheme = ColorScheme.fromSeed(
              seedColor: AccentColorProvider.fallbackPurple,
              brightness: Brightness.light,
            );
            darkColorScheme = ColorScheme.fromSeed(
              seedColor: AccentColorProvider.fallbackPurple,
              brightness: Brightness.dark,
            );
          }
        }

        return MaterialApp(
          title: 'PlanIt',
          debugShowCheckedModeBanner: false,
          theme: _buildTheme(lightColorScheme),
          darkTheme: _buildTheme(darkColorScheme, isOled: themeProvider.isOled),
          themeMode: themeProvider.currentTheme,
          locale: localeProvider.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          localeResolutionCallback: (locale, supportedLocales) {
            if (locale != null) {
              for (final supported in supportedLocales) {
                if (supported.languageCode == locale.languageCode) {
                  return supported;
                }
              }
            }
            return const Locale('en');
          },
          home: const HomeScreen(),
        );
      },
    );
  }
}
