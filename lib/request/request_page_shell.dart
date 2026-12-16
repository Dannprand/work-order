import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../shared/branding.dart';

/// Kerangka halaman yang dibuka di atas tab utama: kepala putih, sama
/// dengan tab utama.
class RequestPageShell extends StatelessWidget {
  const RequestPageShell({super.key, required this.title, required this.body});

  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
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
                  child: _RequestPageHeader(title: title),
                ),
              ),
            ),
          ),
          Expanded(
            child: Builder(
              builder: (context) => MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: pageMaxWidth,
                        ),
                        child: body,
                      ),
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
          child: Text(title, style: AppText.pageTitle.copyWith(color: ink)),
        ),
      ),
    ],
  );
}

/// Tombol kembali bulat abu berikon gelap, sama di semua halaman turunan.
class BackCircleButton extends StatelessWidget {
  const BackCircleButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: 'Kembali',
    onPressed: () => Navigator.maybePop(context),
    style: IconButton.styleFrom(
      backgroundColor: mist,
      foregroundColor: ink,
      fixedSize: const Size.square(44),
    ),
    icon: const Icon(Icons.chevron_left_rounded, size: 24),
  );
}
