import 'package:flutter/material.dart';

import '../shared/branding.dart';

/// Header bersama untuk halaman yang dibuka di atas tab utama.
class RequestPageShell extends StatelessWidget {
  const RequestPageShell({super.key, required this.title, required this.body});

  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: helpdeskBackground,
      child: Column(
        children: [
          CurvedHeader(child: _RequestPageHeader(title: title)),
          Expanded(
            child: HeaderSheet(
              child: SafeArea(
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
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _RequestPageHeader extends StatelessWidget {
  const _RequestPageHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const BackCircleButton(),
      const SizedBox(width: 12),
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: AppText.pageTitle.copyWith(color: Colors.white),
          ),
        ),
      ),
    ],
  );
}

/// Tombol kembali bulat tembus pandang di atas header biru, sama di semua
/// halaman turunan.
class BackCircleButton extends StatelessWidget {
  const BackCircleButton({super.key, this.onPhoto = false});

  /// Di atas foto warnanya tidak bisa diandalkan, jadi tombolnya putih
  /// pekat dengan ikon gelap agar selalu terbaca.
  final bool onPhoto;

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: 'Kembali',
    onPressed: () => Navigator.maybePop(context),
    style: IconButton.styleFrom(
      backgroundColor: onPhoto
          ? fieldFill
          : Colors.white.withValues(alpha: 0.16),
      foregroundColor: onPhoto ? ink : Colors.white,
      fixedSize: const Size.square(44),
    ),
    icon: const Icon(Icons.chevron_left_rounded, size: 24),
  );
}
