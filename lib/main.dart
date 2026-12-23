import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'api/api_client.dart';
import 'auth/login_page.dart';
import 'home/home_page.dart';
import 'home/notification_opener.dart';
import 'loan/loan_tab_page.dart';
import 'profile/profile_page.dart';
import 'shared/animated_splash_screen.dart';
import 'shared/branding.dart';
import 'shared/device_notifier.dart';
import 'shared/helpdesk_controller.dart';
import 'shared/page_transitions.dart';
import 'shared/processing_loading.dart';
import 'shared/push_service.dart';
import 'shared/theme_setting.dart';
import 'shared/ui.dart' show buttonSheen, panelShape;
import 'request/request_model.dart';
import 'request/request_page.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    for (final (family, file) in [
      (appFont, 'OFL-Poppins.txt'),
      (monoFont, 'OFL-JetBrainsMono.txt'),
    ]) {
      final license = await rootBundle.loadString('assets/fonts/$file');
      yield LicenseEntryWithLineBreaks([family], license);
    }
  });
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.api, this.themeStore, this.notifier, this.push});

  /// Diisi di test dengan klien palsu; kosong berarti server sungguhan.
  final ApiClient? api;

  /// Kosong berarti penyimpanan HP, atau memori bila [api] palsu.
  final ThemeStore? themeStore;

  /// Kosong berarti notifikasi HP, atau tidak ada bila [api] palsu.
  final DeviceNotifier? notifier;

  /// Kosong berarti FCM, atau tidak ada bila [api] palsu.
  final PushService? push;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final _theming = ThemeSetting(
    widget.themeStore ??
        (widget.api == null ? SecureThemeStore() : MemoryThemeStore()),
  );

  @override
  void initState() {
    super.initState();
    _theming.load();
  }

  @override
  void dispose() {
    _theming.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ThemeScope(
    setting: _theming,
    child: ValueListenableBuilder(
      valueListenable: _theming,
      builder: (context, mode, _) => _app(mode),
    ),
  );

  Widget _app(ThemeMode mode) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Ciputra Hospital Helpdesk',
    // Aplikasi hanya berbahasa Indonesia, termasuk kalender dan teks bawaan.
    locale: const Locale('id'),
    supportedLocales: const [Locale('id')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (context, child) {
      final mediaQuery = MediaQuery.of(context);
      return MediaQuery(
        data: mediaQuery.copyWith(
          textScaler: _SlightlySmallerTextScaler(mediaQuery.textScaler),
        ),
        child: _PaletteScope(setting: _theming, child: child!),
      );
    },
    theme: _theme(AppPalette.light),
    darkTheme: _theme(AppPalette.dark),
    themeMode: mode,
    // Palet berganti seketika, jadi tema Material tidak dianimasikan.
    themeAnimationDuration: Duration.zero,
    home: AnimatedSplashScreen(
      nextPage: HelpdeskSession(
        api: widget.api,
        notifier: widget.notifier,
        push: widget.push,
      ),
    ),
  );
}

/// Tema Material untuk satu palet. Getter warna membaca [palette], jadi palet
/// itu dipasang sementara selama tema dibangun.
ThemeData _theme(AppPalette colors) {
  final active = palette;
  palette = colors;
  final theme = ThemeData(
    // Tema Dusk (lihat `DESIGN.md`) berlaku untuk seluruh aplikasi,
    // termasuk Splash dan Login.
    fontFamily: appFont,
    colorScheme: ColorScheme.fromSeed(
      seedColor: blue,
      brightness: colors.brightness,
      primary: blue,
      onPrimary: onColor(blue),
      surface: pageSurface,
      onSurface: ink,
      onSurfaceVariant: muted,
      error: danger,
    ),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        fontSize: 19,
        height: 1.16,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      titleSmall: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(fontSize: 14),
      bodyMedium: TextStyle(fontSize: 12),
      bodySmall: TextStyle(fontSize: 11),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
    ).apply(fontFamily: appFont),
    // Latar gradasi dipasang tiap halaman (transisi dan kerangka).
    scaffoldBackgroundColor: Colors.transparent,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: HelpdeskPageTransitionsBuilder(),
        TargetPlatform.windows: HelpdeskPageTransitionsBuilder(),
        TargetPlatform.linux: HelpdeskPageTransitionsBuilder(),
        TargetPlatform.iOS: HelpdeskCupertinoTransitionsBuilder(),
        TargetPlatform.macOS: HelpdeskCupertinoTransitionsBuilder(),
      },
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: mist,
      border: UnderlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.field + 4),
        borderSide: BorderSide.none,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        // Segmented control seperti baki: pilihan aktif adalah kartu
        // terang di atas baki abu-abu, bukan blok berwarna.
        side: WidgetStatePropertyAll(BorderSide(color: glassRim)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? fieldFill : paperRaised,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? ink : muted,
        ),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: fieldFill,
      surfaceTintColor: Colors.transparent,
      shape: panelShape(),
      titleTextStyle: AppText.intro,
      contentTextStyle: AppText.body,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink,
      contentTextStyle: TextStyle(
        color: onColor(ink),
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      shape: panelShape(cut: AppRadius.field),
    ),
    filledButtonTheme: const FilledButtonThemeData(
      style: ButtonStyle(backgroundBuilder: buttonSheen),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 44),
        textStyle: AppText.action,
      ),
    ),
  );
  palette = active;
  return theme;
}

/// Memasang palet terang atau gelap sesuai pilihan tema (default: tema HP). Banyak widget membaca
/// warna langsung dari getter, bukan dari `Theme`, jadi saat tema berganti
/// seluruh pohon di bawahnya ditandai untuk dibangun ulang. Keadaan layar
/// (tab, isian, posisi gulir) tetap.
class _PaletteScope extends StatefulWidget {
  const _PaletteScope({required this.setting, required this.child});

  final ThemeSetting setting;
  final Widget child;

  @override
  State<_PaletteScope> createState() => _PaletteScopeState();
}

class _PaletteScopeState extends State<_PaletteScope>
    with WidgetsBindingObserver {
  AppPalette get _resolved {
    final dark = switch (widget.setting.value) {
      ThemeMode.light => false,
      ThemeMode.dark => true,
      ThemeMode.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark,
    };
    return dark ? AppPalette.dark : AppPalette.light;
  }

  @override
  void initState() {
    super.initState();
    palette = _resolved;
    widget.setting.addListener(_apply);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.setting.removeListener(_apply);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => _apply();

  void _apply() {
    if (_resolved == palette) return;
    palette = _resolved;
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _SlightlySmallerTextScaler extends TextScaler {
  const _SlightlySmallerTextScaler(this.parent);

  final TextScaler parent;
  static const _scale = 0.95;

  @override
  double scale(double fontSize) => parent.scale(fontSize) * _scale;

  @override
  double get textScaleFactor => scale(1);

  @override
  bool operator ==(Object other) =>
      other is _SlightlySmallerTextScaler && other.parent == parent;

  @override
  int get hashCode => Object.hash(parent, _scale);
}

class HelpdeskSession extends StatefulWidget {
  const HelpdeskSession({super.key, this.api, this.notifier, this.push});

  final ApiClient? api;
  final DeviceNotifier? notifier;
  final PushService? push;

  @override
  State<HelpdeskSession> createState() => _HelpdeskSessionState();
}

class _HelpdeskSessionState extends State<HelpdeskSession> {
  late final ApiClient _api = (widget.api ?? ApiClient())
    ..onUnauthorized = _onUnauthorized;
  late final DeviceNotifier? _notifier =
      widget.notifier ?? (widget.api == null ? SystemNotifier.create() : null);

  late final PushService? _push =
      widget.push ?? (widget.api == null ? FcmPushService.create() : null);

  /// Id FCM HP ini; tetap sama walau berganti akun.
  String? _deviceId;
  late final AppLifecycleListener _lifecycle;

  /// Notifikasi yang diketuk sebelum sesi siap.
  NotificationTarget? _pendingTarget;
  HelpdeskController? _controller;
  final _navigatorKey = GlobalKey<NavigatorState>();

  /// Login punya navigator sendiri agar halaman daftar akun dan lupa kata
  /// sandi tetap berada di bawah overlay proses.
  final _authNavigatorKey = GlobalKey<NavigatorState>();
  int _currentTab = 0;
  TicketStatus? _ticketFilter;

  // Selama sesi tersimpan diperiksa, tampilkan overlay proses di atas latar
  // kosong agar halaman Login tidak sempat muncul sekilas.
  bool _restoring = true;
  bool _isProcessing = true;

  @override
  void initState() {
    super.initState();
    _notifier?.start(_openTarget);
    _push?.start(
      onDevice: _onDevice,
      onMessage: (target, type) => _controller?.receivePush(
        kind: target.kind,
        ticketKey: target.ticketKey,
        type: type,
      ),
      onOpen: _openPushed,
    );
    // Pendaftaran yang gagal, misalnya karena offline, dicoba lagi.
    _lifecycle = AppLifecycleListener(onResume: _syncDevice);
    _restoreSession();
  }

  void _onDevice(String id) {
    if (id != _deviceId) _controller?.pushActive = false;
    _deviceId = id;
    _syncDevice();
  }

  Future<void> _syncDevice() async {
    final controller = _controller;
    if (controller == null || controller.pushActive) return;
    final id = _deviceId;
    if (id == null) {
      await _push?.register();
      return;
    }
    try {
      await _api.registerDevice(id);
      controller.pushActive = true;
    } on ApiException catch (e) {
      debugPrint('Perangkat belum terdaftar di server: ${e.message}');
    }
  }

  /// Push datang saat aplikasi di latar belakang, jadi data yang sudah dimuat
  /// bisa tertinggal dari server.
  void _openPushed(NotificationTarget target) {
    if (!mounted) return;
    _pendingTarget = target;
    final controller = _controller;
    if (controller != null && !_isProcessing) {
      _runWithLoading(controller.refresh);
    }
  }

  void _openTarget(NotificationTarget target) {
    if (!mounted) return;
    final controller = _controller;
    final context = _navigatorKey.currentContext;
    // Selama overlay proses tampil, tiket belum bisa diambil dari server.
    if (controller == null || context == null || _isProcessing) {
      _pendingTarget = target;
      return;
    }
    openNotification(
      context,
      controller,
      kind: target.kind,
      ticketKey: target.ticketKey,
    );
  }

  /// Dipanggil setelah overlay proses ditutup.
  void _openPending() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final target = _pendingTarget;
    if (target == null || _controller == null) return;
    _pendingTarget = null;
    _openTarget(target);
  });

  Future<void> _restoreSession() async {
    try {
      final user = await _api.restoreSession();
      if (user != null && mounted) {
        await _signIn(user);
      } else {
        // Sesi berakhir saat aplikasi tertutup, atau pelepasan waktu keluar
        // gagal karena offline.
        _push?.unregister();
      }
    } finally {
      if (mounted) {
        setState(() {
          _restoring = false;
          _isProcessing = false;
        });
        _openPending();
      }
    }
  }

  Future<void> _runWithLoading(ProcessingOperation operation) async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await operation();
      // Biarkan halaman baru selesai dibangun sebelum overlay memudar.
      await WidgetsBinding.instance.endOfFrame;
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
        _openPending();
      }
    }
  }

  /// Data awal dimuat selama overlay proses masih tampil, agar Beranda
  /// langsung terisi. Bila gagal, Beranda menampilkan pesan dan tombol
  /// muat ulang.
  Future<void> _signIn(Json user) async {
    final controller = HelpdeskController(api: _api, user: user);
    await controller.refresh();
    if (!mounted) {
      controller.dispose();
      return;
    }
    setState(() {
      _controller = controller;
      _currentTab = 0;
      _ticketFilter = null;
    });
    if (_notifier case final notifier?) {
      controller.onNotification = notifier.show;
      notifier.requestPermission();
    }
    if (_deviceId != null) _syncDevice();
    _push?.register();
  }

  void _signOut() {
    // Cabut token di server tanpa menahan layar; sesi lokal tetap berakhir
    // meski server tidak terjangkau.
    _api.logout(fid: _deviceId).ignore();
    _endSession();
  }

  /// Token kedaluwarsa atau dicabut: kembali ke Login tanpa memanggil server.
  void _onUnauthorized() {
    if (_controller != null && mounted) _endSession();
  }

  void _endSession() {
    _controller?.onNotification = null;
    _pendingTarget = null;
    _notifier?.clear();
    _push?.unregister();
    // Controller dilepas oleh [_SessionLifetime] setelah Beranda selesai
    // memudar keluar, karena halaman itu masih memakainya selama transisi.
    setState(() {
      _controller = null;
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
          transitionDuration: AppMotion.swap,
          reverseTransitionDuration: AppMotion.swap,
          transitionsBuilder: (context, animation, secondaryAnimation, child) =>
              fadeSwap(child, animation),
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
      4 => LoanTabPage(controller: controller, onNavigate: navigate),
      _ => ProfilePage(
        controller: controller,
        onNavigate: navigate,
        onSignOut: _signOut,
      ),
    };
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    if (widget.api == null) _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final Widget page = _restoring
        ? const SizedBox.expand(key: ValueKey('session-restoring'))
        : controller == null
        ? NavigatorPopHandler<Object?>(
            key: const ValueKey('session-login'),
            onPopWithResult: (_) => _authNavigatorKey.currentState?.maybePop(),
            child: Navigator(
              key: _authNavigatorKey,
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => LoginPage(api: _api, onSignIn: _signIn),
              ),
            ),
          )
        : _SessionLifetime(
            key: ObjectKey(controller),
            controller: controller,
            // Tombol kembali Android diteruskan ke halaman di dalam sesi.
            child: NavigatorPopHandler<Object?>(
              onPopWithResult: (_) => _navigatorKey.currentState?.maybePop(),
              child: Navigator(
                key: _navigatorKey,
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (_) => _pageFor(_currentTab, filter: _ticketFilter),
                ),
              ),
            ),
          );
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return ProcessingActions(
      runWithLoading: _runWithLoading,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Latar di belakang navigator, agar celah saat halaman
          // bergeser tidak tampil hitam.
          DecoratedBox(decoration: helpdeskBackground),
          // Login ↔ Beranda (termasuk saat keluar) memudar silang.
          AnimatedSwitcher(
            duration: disableAnimations ? Duration.zero : AppMotion.swap,
            transitionBuilder: fadeSwap,
            child: page,
          ),
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: disableAnimations ? Duration.zero : AppMotion.overlayIn,
              reverseDuration: disableAnimations
                  ? Duration.zero
                  : AppMotion.overlayOut,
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

/// Memegang [HelpdeskController] sesi selama halamannya masih tampil, lalu
/// melepasnya saat halaman itu benar-benar hilang (setelah pudar keluar).
class _SessionLifetime extends StatefulWidget {
  const _SessionLifetime({
    super.key,
    required this.controller,
    required this.child,
  });

  final HelpdeskController controller;
  final Widget child;

  @override
  State<_SessionLifetime> createState() => _SessionLifetimeState();
}

class _SessionLifetimeState extends State<_SessionLifetime> {
  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
