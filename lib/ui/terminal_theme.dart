import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart';

import '../look/look.dart';

/// The terminal has the ground and the ink of the page around it. The sixteen
/// colours belong to the programs that run in it.
TerminalTheme terminalTheme(Look look) => look.isDark ? _dark : _light;

final _dark = _theme(Look.dark, const [
  // onelook: ok, colours of the terminal
  Color(0xFF1C212B), Color(0xFFE47F7A), Color(0xFF7DC49B), Color(0xFFE0B65E),
  // onelook: ok, colours of the terminal
  Color(0xFF6F9BEA), Color(0xFFC49BE0), Color(0xFF6CC3C8), Color(0xFFC9CED8),
  // onelook: ok, colours of the terminal
  Color(0xFF636B7A), Color(0xFFF0A09B), Color(0xFFA3DDB9), Color(0xFFF0D08C),
  // onelook: ok, colours of the terminal
  Color(0xFF9DBDF3), Color(0xFFDABCF0), Color(0xFF98DCDF), Color(0xFFF2F4F7),
]);

/// The same ones, darker: each can be read on white.
final _light = _theme(Look.light, const [
  // onelook: ok, colours of the terminal
  Color(0xFF1C212B), Color(0xFFB53A33), Color(0xFF1F7547), Color(0xFF855B00),
  // onelook: ok, colours of the terminal
  Color(0xFF2F62BD), Color(0xFF8446AC), Color(0xFF0B6F76), Color(0xFF5A616D),
  // onelook: ok, colours of the terminal
  Color(0xFF6A7180), Color(0xFFC54A43), Color(0xFF2B8055), Color(0xFF946A0A),
  // onelook: ok, colours of the terminal
  Color(0xFF3E73D3), Color(0xFF965ABD), Color(0xFF1B7D84), Color(0xFF3A404B),
]);

TerminalTheme _theme(Look look, List<Color> c) => TerminalTheme(
  cursor: look.mark,
  selection: look.select.withValues(alpha: .3),
  foreground: look.ink,
  background: look.ground,
  black: c[0],
  red: c[1],
  green: c[2],
  yellow: c[3],
  blue: c[4],
  magenta: c[5],
  cyan: c[6],
  white: c[7],
  brightBlack: c[8],
  brightRed: c[9],
  brightGreen: c[10],
  brightYellow: c[11],
  brightBlue: c[12],
  brightMagenta: c[13],
  brightCyan: c[14],
  brightWhite: c[15],
  searchHitBackground: look.highlight,
  searchHitBackgroundCurrent: look.highlight,
  searchHitForeground: look.ink,
);
