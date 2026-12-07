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
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: pageMaxWidth),
            child: Column(
              children: [
                _RequestPageHeader(title: title),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _RequestPageHeader extends StatelessWidget {
  const _RequestPageHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(pageInset, 20, pageInset, 14),
    child: Row(
      children: [
        const BackCircleButton(),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: AppText.pageTitle),
          ),
        ),
      ],
    ),
  );
}

/// Tombol kembali bulat putih, sama di semua halaman turunan.
class BackCircleButton extends StatelessWidget {
  const BackCircleButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: 'Kembali',
    onPressed: () => Navigator.maybePop(context),
    style: IconButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: blue,
      fixedSize: const Size.square(44),
      side: const BorderSide(color: ticketLine),
    ),
    icon: const Icon(Icons.chevron_left_rounded, size: 24),
  );
}
