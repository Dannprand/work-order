import 'package:flutter/material.dart';

const navy = Color(0xff103469);
const blue = Color(0xff135dca);
const mist = Color(0xffeff5fb);
const whiteMark = 'assets/images/helpdesk-white.png';

Widget pageHeading(String s) => Text(
  s,
  style: const TextStyle(
    fontSize: 30,
    height: 1.15,
    fontWeight: FontWeight.w700,
    letterSpacing: -1.2,
    color: navy,
  ),
);
Widget brandBanner(String title, String subtitle) => Container(
  padding: const EdgeInsets.all(26),
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(28),
    gradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xff124397), Color(0xff237de1), Color(0xff40b8de)],
    ),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Image.asset(whiteMark, width: 38),
          const SizedBox(width: 10),
          const Flexible(
            child: Text(
              'Ciputra Hospital',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 34),
      Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 34,
          fontWeight: FontWeight.bold,
          letterSpacing: -1.3,
        ),
      ),
      const SizedBox(height: 5),
      Text(subtitle, style: const TextStyle(color: Colors.white, height: 1.5)),
    ],
  ),
);
