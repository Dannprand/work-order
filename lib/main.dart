import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'auth/login_page.dart';
import 'home/home_page.dart';
import 'shared/branding.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString(
      'assets/fonts/OFL-KumbhSans.txt',
    );
    yield LicenseEntryWithLineBreaks(['Kumbh Sans'], license);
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
      fontFamily: 'Kumbh Sans',
      colorScheme: ColorScheme.fromSeed(seedColor: blue, primary: blue),
      scaffoldBackgroundColor: mist,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    home: const HelpdeskSession(),
  );
}

class HelpdeskSession extends StatefulWidget {
  const HelpdeskSession({super.key});

  @override
  State<HelpdeskSession> createState() => _HelpdeskSessionState();
}

class _HelpdeskSessionState extends State<HelpdeskSession> {
  String? _email;

  @override
  Widget build(BuildContext context) {
    final email = _email;
    if (email == null) {
      return LoginPage(onSignIn: (email) => setState(() => _email = email));
    }

    return HomePage(
      email: email,
      onSignOut: () => setState(() => _email = null),
    );
  }
}
