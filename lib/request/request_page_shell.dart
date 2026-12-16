import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../shared/branding.dart';

/// Header bersama untuk halaman yang dibuka di atas tab utama.
class RequestPageShell extends StatelessWidget {
  const RequestPageShell({
    super.key,
    required this.title,
    required this.body,
    this.light = false,
  });

  final String title;
  final Widget body;

  /// Kepala putih bergaya tab utama, sebagai ganti header biru.
  final bool light;

  Widget _content() => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: pageMaxWidth),
          child: body,
        ),
      ),
    ),
  );

  Widget _lightPage() => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: Scaffold(
      backgroundColor: pageSurface,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: pageMaxWidth),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    pageInset,
                    8,
                    pageInset,
                    0,
                  ),
                  child: _RequestPageHeader(title: title, light: true),
                ),
              ),
            ),
          ),
          Expanded(
            child: Builder(
              builder: (context) => MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: _content(),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => light
      ? _lightPage()
      : Scaffold(
          body: DecoratedBox(
            decoration: helpdeskBackground,
            child: Column(
              children: [
                CurvedHeader(child: _RequestPageHeader(title: title)),
                Expanded(child: HeaderSheet(child: _content())),
              ],
            ),
          ),
        );
}

class _RequestPageHeader extends StatelessWidget {
  const _RequestPageHeader({required this.title, this.light = false});

  final String title;
  final bool light;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      BackCircleButton(light: light),
      const SizedBox(width: 12),
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: AppText.pageTitle.copyWith(
              color: light ? ink : Colors.white,
            ),
          ),
        ),
      ),
    ],
  );
}

/// Tombol kembali bulat tembus pandang di atas header biru, sama di semua
/// halaman turunan.
class BackCircleButton extends StatelessWidget {
  const BackCircleButton({super.key, this.light = false});

  /// Di kepala putih: bulatan abu berikon gelap.
  final bool light;

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: 'Kembali',
    onPressed: () => Navigator.maybePop(context),
    style: IconButton.styleFrom(
      backgroundColor: light ? mist : Colors.white.withValues(alpha: 0.16),
      foregroundColor: light ? ink : Colors.white,
      fixedSize: const Size.square(44),
    ),
    icon: const Icon(Icons.chevron_left_rounded, size: 24),
  );
}
