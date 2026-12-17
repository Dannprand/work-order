import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../shared/branding.dart';
import '../shared/ui.dart' show glassCircle;

/// Kerangka halaman yang dibuka di atas tab utama: kepala menyatu dengan
/// latar, sama dengan tab utama.
class RequestPageShell extends StatelessWidget {
  const RequestPageShell({super.key, required this.title, required this.body});

  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: statusBarStyle,
    child: Scaffold(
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

/// Tombol kembali bulat kaca, sama di semua halaman turunan.
class BackCircleButton extends StatelessWidget {
  const BackCircleButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Kembali',
    onPressed: () => Navigator.maybePop(context),
    style: glassCircle(size: 44),
    icon: const Icon(Icons.chevron_left_rounded, size: 24),
  );
}
