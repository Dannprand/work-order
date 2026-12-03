import 'package:flutter/material.dart';

const navy = Color(0xff103469);
const blue = Color(0xff135dca);
const mist = Color(0xffeff5fb);

const helpdeskBackground = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xffd6e9fc), Color(0xfff5faff), Color(0xffcfe6ff)],
    stops: [0, 0.52, 1],
  ),
);

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: const EdgeInsets.all(5),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xffe0e7f1)),
    ),
    child: Hero(
      tag: 'helpdesk-logo',
      child: Image.asset(
        'assets/images/helpdesk-icon.png',
        excludeFromSemantics: true,
      ),
    ),
  );
}
