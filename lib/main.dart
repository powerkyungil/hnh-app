import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/ceo/ceo_main_screen.dart';
import 'screens/employee/employee_main_screen.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  LicenseRegistry.addLicense(() async* {
    for (final font in ['IBMPlexSansKR', 'JetBrainsMono', 'NanumGothicCoding']) {
      yield LicenseEntryWithLineBreaks(
        [font],
        await rootBundle.loadString('assets/fonts/OFL-$font.txt'),
      );
    }
  });
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Commute App',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),
        '/ceo_main': (context) => const CeoMainScreen(),
        '/employee_main': (context) => const EmployeeMainScreen(),
      },
    );
  }
}
