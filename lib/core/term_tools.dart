/// Small text helpers for the terminal tab: cell text, link detection,
/// search, zoom.
library;

import 'dart:convert';

import 'package:xterm/core.dart';

const kTermFontSize = 13.5;
const kMinFontSize = 9.0;
const kMaxFontSize = 24.0;

final _url = RegExp(r'''https?://[^\s<>"'()\[\]{}]+''');

/// The URL covering column [col] of [line], without trailing punctuation.
String? urlAt(String line, int col) {
  for (final m in _url.allMatches(line)) {
    final url = m.group(0)!.replaceFirst(RegExp(r'[.,;:!?]+$'), '');
    if (col >= m.start && col < m.start + url.length) return url;
  }
  return null;
}

class TextHit {
  const TextHit(this.line, this.start, this.end);
  final int line;
  final int start;
  final int end;

  @override
  bool operator ==(Object other) =>
      other is TextHit &&
      other.line == line &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(line, start, end);

  @override
  String toString() => 'TextHit($line, $start, $end)';
}

/// Every case-insensitive occurrence of [query], in reading order.
List<TextHit> findAll(List<String> lines, String query) {
  if (query.isEmpty) return const [];
  final q = query.toLowerCase();
  final hits = <TextHit>[];
  for (var y = 0; y < lines.length; y++) {
    final l = lines[y].toLowerCase();
    var i = l.indexOf(q);
    while (i >= 0) {
      hits.add(TextHit(y, i, i + q.length));
      i = l.indexOf(q, i + q.length);
    }
  }
  return hits;
}

/// Next font size: step +1 / -1 zooms, 0 resets.
double zoomed(double size, int step) => step == 0
    ? kTermFontSize
    : (size + step).clamp(kMinFontSize, kMaxFontSize).toDouble();

/// Text of cells [from, to) of [line].
///
/// Unlike xterm's `BufferLine.getText`, a cell that was never written reads
/// as a space: full-screen UIs such as codex (ratatui) move the cursor over
/// blank cells instead of printing spaces, and getText drops those cells,
/// gluing words together. The empty cell after a wide character is still
/// skipped. Trailing blanks are trimmed when [trimEnd].
String lineText(BufferLine line, {int from = 0, int? to, bool trimEnd = true}) {
  final end = to == null || to > line.length ? line.length : to;
  final b = StringBuffer();
  for (var i = from < 0 ? 0 : from; i < end; i++) {
    final cp = line.getCodePoint(i);
    if (cp != 0) {
      if (i + line.getWidth(i) <= end) b.writeCharCode(cp);
    } else if (i == 0 || line.getWidth(i - 1) != 2) {
      b.write(' ');
    }
  }
  final text = b.toString();
  return trimEnd ? text.trimRight() : text;
}

/// The text of [range], as `Buffer.getText` builds it but with [lineText]:
/// a newline between lines unless the next one is a wrapped continuation.
String selectionText(Buffer buffer, BufferRange range) {
  final r = range.normalized;
  final b = StringBuffer();
  final lines = buffer.lines;
  for (final seg in r.toSegments()) {
    if (seg.line < 0 || seg.line >= buffer.height) continue;
    final line = lines[seg.line];
    if (seg.line != r.begin.y && seg.line != 0 && !line.isWrapped) {
      b.write('\n');
    }
    // Trim when nothing but blanks follows the segment on its line.
    final reachesEnd =
        seg.end == null || lineText(line, from: seg.end!).isEmpty;
    final nextWrapped =
        seg.line + 1 < buffer.height && lines[seg.line + 1].isWrapped;
    b.write(
      lineText(
        line,
        from: seg.start ?? 0,
        to: seg.end,
        trimEnd: reachesEnd && !nextWrapped,
      ),
    );
  }
  return b.toString();
}

/// One mouse report for button [code] at [pos] (0-based), in [mode].
/// [code] is the protocol's: 0–2 buttons, +32 for motion, 64–67 wheel.
String mouseReport(
  int code,
  CellOffset pos,
  MouseReportMode mode, {
  bool release = false,
}) {
  final x = pos.x + 1;
  final y = pos.y + 1;
  // The legacy encodings have no release flag: button 3 means "released".
  final legacy = release ? (code & ~3) | 3 : code;
  switch (mode) {
    case MouseReportMode.sgr:
      return '\x1b[<$code;$x;$y${release ? 'm' : 'M'}';
    case MouseReportMode.urxvt:
      return '\x1b[${32 + legacy};$x;${y}M';
    case MouseReportMode.normal:
    case MouseReportMode.utf:
      final max = mode == MouseReportMode.normal ? 223 : 2015;
      String enc(int v) => v > max ? '\x00' : String.fromCharCode(32 + v);
      return '\x1b[M${String.fromCharCode(32 + legacy)}${enc(x)}${enc(y)}';
  }
}

/// True when the agent handles mouse drags itself (modes 1002/1003), as
/// OpenCode does: it draws its own selection and copies it through OSC 52.
bool tracksDrag(MouseMode mode) =>
    mode == MouseMode.upDownScrollDrag || mode == MouseMode.upDownScrollMove;

/// The text an OSC 52 clipboard write carries, or null for anything else
/// (other OSC codes, clipboard queries, invalid base64).
String? osc52Text(String code, List<String> args) {
  if (code != '52' || args.length < 2) return null;
  final data = args.last;
  if (data.isEmpty || data == '?') return null;
  try {
    return utf8.decode(base64.decode(base64.normalize(data)));
  } on FormatException {
    return null;
  }
}

/// xterm 4.0.0 reports the mouse wheel as buttons 68–71 (64 + 4…7), which
/// are Shift+wheel; the protocol wants 64–67. Full-screen agents that track
/// the mouse (OpenCode) then ignore the wheel and cannot be scrolled. This
/// handler reports the wheel with the right codes and leaves every other
/// event to xterm's default handler.
class WheelFixMouseHandler implements TerminalMouseHandler {
  const WheelFixMouseHandler();

  @override
  String? call(TerminalMouseEvent event) {
    final s = event.state;
    if (!event.button.isWheel) return defaultMouseHandler(event);
    if (!s.mouseMode.reportScroll ||
        event.buttonState != TerminalMouseButtonState.down) {
      return null;
    }
    return mouseReport(event.button.id - 4, event.position, s.mouseReportMode);
  }
}
