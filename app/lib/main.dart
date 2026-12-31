import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'home_page.dart';
import 'store.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Anek Bangla'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(SameSheetApp(Store(await SharedPreferences.getInstance())));
}

class SameSheetApp extends StatelessWidget {
  const SameSheetApp(this.store, {super.key});
  final Store store;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c, width: 2));
    return MaterialApp(
      title: 'Same Sheet',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Anek',
        colorScheme: ColorScheme.fromSeed(seedColor: C.sun, primary: C.ink, error: C.pay, surface: Colors.white, onSurface: C.ink),
        scaffoldBackgroundColor: Colors.transparent,
        textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 17, height: 1.4), bodyLarge: TextStyle(fontSize: 17)),
        textSelectionTheme: TextSelectionThemeData(cursorColor: C.ink, selectionColor: C.sun.withValues(alpha: .5), selectionHandleColor: C.ink),
        inputDecorationTheme: InputDecorationThemeData(
          filled: true,
          fillColor: Colors.white,
          hintStyle: const TextStyle(color: Color(0xFF857C72)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          enabledBorder: border(const Color(0x1A1C1917)),
          focusedBorder: border(C.ink),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: C.ink,
          contentTextStyle: const TextStyle(fontFamily: 'Anek', fontSize: 16, color: Colors.white),
          actionTextColor: C.sun,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      // the landscape stays put while pages change in front of it
      builder: (context, child) => AnnotatedRegion(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: Brightness.light,
          systemNavigationBarContrastEnforced: false,
        ),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Stack(children: [const Positioned.fill(child: Scene()), child!]),
        ),
      ),
      onGenerateRoute: (_) => fadeRoute(HomePage(store)),
    );
  }
}
