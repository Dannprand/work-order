import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'auth/login_page.dart';
import 'home/home_page.dart';
import 'profile/profile_page.dart';
import 'shared/animated_splash_screen.dart';
import 'shared/branding.dart';
import 'shared/helpdesk_controller.dart';
import 'shared/page_transitions.dart';
import 'shared/processing_loading.dart';
import 'request/request_model.dart';
import 'request/request_page.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString(
      'assets/fonts/OFL-PlusJakartaSans.txt',
    );
    yield LicenseEntryWithLineBreaks(['Plus Jakarta Sans'], license);
  });
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Ciputra Hospital Helpdesk',
    theme: ThemeData(
      fontFamily: 'Plus Jakarta Sans',
      colorScheme: ColorScheme.fromSeed(seedColor: blue, primary: blue),
      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontSize: 19,
          height: 1.16,
          fontWeight: FontWeight.w800,
        ),
        titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        titleSmall: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        bodyLarge: TextStyle(fontSize: 14),
        bodyMedium: TextStyle(fontSize: 12),
        bodySmall: TextStyle(fontSize: 11),
        labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        labelSmall: TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
      ).apply(fontFamily: 'Plus Jakarta Sans'),
      scaffoldBackgroundColor: mist,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: HelpdeskPageTransitionsBuilder(),
          TargetPlatform.windows: HelpdeskPageTransitionsBuilder(),
          TargetPlatform.linux: HelpdeskPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    home: const AnimatedSplashScreen(nextPage: HelpdeskSession()),
  );
}

class HelpdeskSession extends StatefulWidget {
  const HelpdeskSession({super.key});

  @override
  State<HelpdeskSession> createState() => _HelpdeskSessionState();
}

class _HelpdeskSessionState extends State<HelpdeskSession> {
  String? _email;
  HelpdeskController? _controller;
  final _navigatorKey = GlobalKey<NavigatorState>();
  int _currentTab = 0;
  TicketStatus? _ticketFilter;
  bool _isProcessing = false;

  Future<void> _runWithLoading(ProcessingOperation operation) async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await operation();
      // Biarkan halaman baru selesai dibangun sebelum overlay memudar.
      await WidgetsBinding.instance.endOfFrame;
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _signIn(String email) {
    setState(() {
      _email = email;
      _controller = HelpdeskController(email: email);
      _currentTab = 0;
      _ticketFilter = null;
    });
  }

  void _signOut() {
    setState(() {
      _controller?.dispose();
      _controller = null;
      _email = null;
      _currentTab = 0;
      _ticketFilter = null;
    });
  }

  Widget _pageFor(int destination, {TicketStatus? filter}) {
    final controller = _controller!;
    void navigate(int tab, {TicketStatus? filter}) {
      final supportsStatusFilter = tab == 1 || tab == 2;
      if (tab == _currentTab &&
          (!supportsStatusFilter ||
              filter == null ||
              filter == _ticketFilter)) {
        return;
      }

      _currentTab = tab;
      _ticketFilter = supportsStatusFilter ? filter : null;
      _navigatorKey.currentState?.pushReplacement<void, void>(
        PageRouteBuilder<void>(
          pageBuilder: (context, animation, secondaryAnimation) =>
              _pageFor(tab, filter: _ticketFilter),
          transitionDuration: const Duration(milliseconds: 200),
          reverseTransitionDuration: const Duration(milliseconds: 200),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final smoothAnimation = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOut,
            );
            return FadeTransition(opacity: smoothAnimation, child: child);
          },
        ),
      );
    }

    return switch (destination) {
      0 => HomePage(controller: controller, onNavigate: navigate),
      1 => RequestPage(
        controller: controller,
        onNavigate: navigate,
        mode: RequestPageMode.created,
        initialFilter: filter,
      ),
      2 => RequestPage(
        controller: controller,
        onNavigate: navigate,
        mode: RequestPageMode.assigned,
        initialFilter: filter,
      ),
      _ => ProfilePage(
        controller: controller,
        onNavigate: navigate,
        onSignOut: _signOut,
      ),
    };
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final email = _email;
    final Widget page = email == null
        ? LoginPage(onSignIn: _signIn)
        : Navigator(
            key: _navigatorKey,
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => _pageFor(_currentTab, filter: _ticketFilter),
            ),
          );

    return ProcessingActions(
      runWithLoading: _runWithLoading,
      child: Stack(
        fit: StackFit.expand,
        children: [
          page,
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              reverseDuration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation.drive(
                  CurveTween(curve: Curves.easeInOutCubic),
                ),
                child: child,
              ),
              child: _isProcessing
                  ? const ProcessingLoadingScreen(
                      key: ValueKey('processing-visible'),
                    )
                  : const SizedBox.expand(key: ValueKey('processing-hidden')),
            ),
          ),
        ],
      ),
    );
  }
}
