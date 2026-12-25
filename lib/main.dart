import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data/api.dart';
import 'screens/login_screen.dart';
import 'screens/password_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/ceo/ceo_main_screen.dart';
import 'screens/employee/employee_main_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/app_parts.dart';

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

class MyApp extends StatefulWidget {
  /// 테스트에서만 바꾼다.
  final Api? api;
  const MyApp({super.key, this.api});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _navigator = GlobalKey<NavigatorState>();
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final Api _api = widget.api ?? Api();

  @override
  void initState() {
    super.initState();
    _api.onSessionExpired = () {
      _navigator.currentState?.pushNamedAndRemoveUntil('/login', (_) => false);
      _messenger.currentState?.showSnackBar(
        const SnackBar(content: Text('로그인이 만료됐어요. 다시 로그인해주세요.')),
      );
    };
  }

  @override
  Widget build(BuildContext context) {
    return ApiScope(
      api: _api,
      child: MaterialApp(
        title: 'Commute App',
        debugShowCheckedModeBanner: false,
        navigatorKey: _navigator,
        scaffoldMessengerKey: _messenger,
        theme: buildAppTheme(),
        initialRoute: '/login',
        routes: {
          '/login': (context) => const LoginScreen(),
          '/signup': (context) => const SignupScreen(),
          '/password': (context) => const _SignedIn(route: '/password', child: PasswordScreen()),
          '/ceo_main': (context) => const _SignedIn(route: '/ceo_main', child: CeoMainScreen()),
          '/employee_main': (context) => const _SignedIn(route: '/employee_main', child: EmployeeMainScreen()),
        },
      ),
    );
  }
}

/// 웹 주소로 바로 들어와도 로그인과 역할을 확인한다. 실제 권한 검사는 서버가 한다.
class _SignedIn extends StatefulWidget {
  final String route;
  final Widget child;
  const _SignedIn({required this.route, required this.child});

  @override
  State<_SignedIn> createState() => _SignedInState();
}

class _SignedInState extends State<_SignedIn> {
  late bool _allowed = _check();

  bool _check() => ApiScope.of(context).user?.homeRoute == widget.route;

  @override
  void initState() {
    super.initState();
    if (!_allowed) _restore();
  }

  Future<void> _restore() async {
    final api = ApiScope.of(context);
    await api.restored;
    if (!mounted) return;
    if (_check()) {
      setState(() => _allowed = true);
    } else {
      Navigator.pushReplacementNamed(context, api.user?.homeRoute ?? '/login');
    }
  }

  @override
  Widget build(BuildContext context) =>
      _allowed ? widget.child : const Scaffold(body: AppLoading());
}
