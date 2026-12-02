import 'package:flutter/material.dart';

import '../shared/branding.dart';
import '../shared/helpdesk_page_frame.dart';

const requestDetailSurface = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(18)),
  border: Border.fromBorderSide(BorderSide(color: Color(0xffdeebf8))),
);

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
            constraints: const BoxConstraints(maxWidth: 560),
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
        IconButton.filled(
          tooltip: 'Kembali',
          onPressed: () => Navigator.maybePop(context),
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: blue,
          ),
          icon: const Icon(Icons.chevron_left_rounded, size: 24),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: ink,
              fontSize: 19,
              height: 1.16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 48),
      ],
    ),
  );
}
