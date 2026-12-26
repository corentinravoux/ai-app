import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../core/agents.dart';
import '../core/profiles.dart';
import '../look/look.dart';

extension Words on BuildContext {
  TextTheme get words => Theme.of(this).textTheme;
}

class Logo extends StatelessWidget {
  const Logo({super.key});

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/icon/ai-app.png',
    width: 28,
    height: 28,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
  );
}

// ---- names ---------------------------------------------------------------

/// The agent alone, without where it runs.
String agentName(Profile p) => switch (p.localAgent) {
  LocalAgent.claudeFull => 'Claude Code (full)',
  _ => switch (p.kind) {
    AgentKind.claude => 'Claude Code',
    AgentKind.codex => 'Codex',
    AgentKind.opencode => 'OpenCode',
    AgentKind.pi => 'Pi',
    AgentKind.qwen => 'Qwen Code',
  },
};

/// What a label says after its dot: the account, or the machine.
String placeOf(Profile p) =>
    p.label.split(' · ').skip(1).join(' · ').ifEmpty(p.label);

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

/// A machine or a route inside a sentence: "This machine" loses its capital.
String inSentence(String s) => s.startsWith('This ') ? 't${s.substring(1)}' : s;

/// "Pi on this machine", "Claude Code, your account".
String agentAndPlace(Profile p) {
  final place = placeOf(p);
  if (p.isNative) {
    return '${agentName(p)}, '
        '${place.endsWith('account') ? place : '$place account'}';
  }
  return '${agentName(p)} on ${inSentence(place)}';
}

/// A session is called after its folder.
String sessionName(OpenTab t, AppState state) {
  if (t.profile == null) return t.title;
  final cwd = t.spec.cwd;
  if (cwd == state.sandbox.realHome) return 'Home folder';
  final parts = cwd.split(RegExp(r'[/\\]')).where((s) => s.isNotEmpty);
  return parts.isEmpty ? cwd : parts.last;
}

/// What tells two sessions of the same folder apart, and that one has ended.
String? sessionNote(OpenTab t, AppState state) {
  final name = sessionName(t, state);
  final p = t.profile;
  final twin =
      p != null &&
      state.tabs.any((x) => x != t && sessionName(x, state) == name);
  final number = RegExp(r' \(\d+\)$').firstMatch(t.title)?[0] ?? '';
  final said = [
    if (twin) '${agentName(p)}$number',
    if (!t.running) 'ended',
  ].join(', ');
  return said.isEmpty ? null : said;
}

/// Where the requests of a session go: the one thing never left unsaid.
String sessionRoute(OpenTab t) {
  final p = t.profile;
  if (p == null) return t.route;
  if (p.isNative) return agentAndPlace(p);
  return '${agentName(p)} on ${inSentence(t.route)}';
}

String tilde(String path, AppState state) {
  final home = state.sandbox.realHome;
  return path.startsWith(home) ? '~${path.substring(home.length)}' : path;
}

// ---- the menu --------------------------------------------------------------

/// The menu of this app: wider than the common one, its rows closer.
abstract final class MenuSize {
  static const width = 268.0;
  static const row = 29.0;

  /// From the edge of a row to the name of an agent, after its plus.
  static const plus = 23.0;
}

/// The name of a group of the menu, under a line but for the first one.
class MenuGroup extends StatelessWidget {
  const MenuGroup(this.label, {super.key, this.end, this.first = false});

  final String label;
  final Widget? end;
  final bool first;

  @override
  Widget build(BuildContext context) => Container(
    margin: EdgeInsets.fromLTRB(
      LookSpace.m,
      first ? 0 : LookSpace.m,
      LookSpace.m,
      0,
    ),
    padding: EdgeInsets.only(
      top: first ? 0 : 10,
      bottom: first ? LookSpace.xs : 1,
    ),
    decoration: first
        ? null
        : BoxDecoration(
            border: Border(top: BorderSide(color: context.look.line)),
          ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: context.words.bodySmall,
          ),
        ),
        ?end,
      ],
    ),
  );
}

/// A row of the menu: a session, or an agent to start. Without [onTap] it is
/// off, and [why] says why.
class MenuRow extends StatefulWidget {
  const MenuRow(
    this.label, {
    super.key,
    this.on = false,
    this.shown = false,
    this.start = false,
    this.end,
    this.over,
    this.why,
    required this.onTap,
  });

  final String label;

  /// Where the user is.
  final bool on;

  /// On the page too, beside where the user is.
  final bool shown;

  /// Opens something new: a plus before the name.
  final bool start;
  final Widget? end;

  /// Takes the place of [end] under the pointer.
  final Widget? over;
  final String? why;
  final VoidCallback? onTap;

  @override
  State<MenuRow> createState() => _MenuRowState();
}

class _MenuRowState extends State<MenuRow> {
  bool _over = false, _ring = false, _inside = false;

  @override
  Widget build(BuildContext context) {
    final look = context.look, w = widget;
    final off = w.onTap == null;
    final ink = off ? look.disabled : (w.on ? look.onSelected : look.ink);
    final corner = BorderRadius.circular(LookCorner.control);
    final name = Text(
      w.label,
      overflow: TextOverflow.ellipsis,
      style: context.words.bodyLarge!.copyWith(
        color: ink,
        fontWeight: w.on || w.shown ? LookWeight.strong : null,
      ),
    );
    final row = MouseRegion(
      onEnter: (_) => setState(() => _over = true),
      onExit: (_) => setState(() => _over = false),
      child: Semantics(
        selected: w.on,
        button: true,
        enabled: !off,
        child: Material(
          color: w.on ? look.selected : Colors.transparent,
          borderRadius: corner,
          child: InkWell(
            onTap: w.onTap,
            borderRadius: corner,
            hoverColor: w.on ? Colors.transparent : look.hover,
            focusColor: Colors.transparent,
            highlightColor: Colors.transparent,
            splashFactory: NoSplash.splashFactory,
            onFocusChange: (v) => setState(() => _ring = v),
            child: Container(
              height: MenuSize.row,
              padding: const EdgeInsets.symmetric(horizontal: LookSpace.m),
              foregroundDecoration: _ring
                  ? BoxDecoration(
                      borderRadius: corner,
                      border: Border.all(color: look.select, width: 2),
                    )
                  : null,
              child: Row(
                children: [
                  if (w.start)
                    SizedBox(
                      width: MenuSize.plus,
                      child: Align(
                        alignment: const Alignment(-1.4, 0),
                        child: Icon(
                          Icons.add_rounded,
                          size: 17,
                          color: off ? look.disabled : look.muted,
                        ),
                      ),
                    ),
                  // The name of an agent is short and stays whole; the name of
                  // a session gives way.
                  if (w.start && w.end != null)
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) => Row(
                          children: [
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: box.maxWidth * .7,
                              ),
                              child: name,
                            ),
                            const SizedBox(width: LookSpace.s),
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: _end(ink),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    Expanded(child: name),
                    _end(ink),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (w.why == null) return row;
    // Why a row is off is said at once; the rest only to who waits for it.
    return Tooltip(
      message: w.why,
      waitDuration: Duration(milliseconds: off ? 0 : 700),
      child: row,
    );
  }

  Widget _end(Color ink) {
    final w = widget, open = _over || _inside;
    final end = w.end == null
        ? null
        : DefaultTextStyle(
            style: context.words.bodySmall!.copyWith(color: ink),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            child: w.end!,
          );
    if (w.over == null) return end ?? const SizedBox();
    return Stack(
      alignment: Alignment.centerRight,
      children: [
        if (end != null)
          Padding(
            padding: const EdgeInsets.only(left: LookSpace.s),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Opacity(opacity: open ? 0 : 1, child: end),
            ),
          ),
        Opacity(
          opacity: open ? 1 : 0,
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onFocusChange: (v) => setState(() => _inside = v),
            child: w.over!,
          ),
        ),
      ],
    );
  }
}

/// A few words under a row or a title of the menu.
class MenuWords extends StatelessWidget {
  const MenuWords(this.text, {super.key, this.color, this.inside = false});

  final String text;
  final Color? color;
  final bool inside;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      inside ? LookSpace.m + MenuSize.plus : LookSpace.m,
      0,
      LookSpace.m,
      LookSpace.xs,
    ),
    child: Text(
      text,
      style: context.words.bodySmall!.copyWith(color: color, height: 1.3),
    ),
  );
}

// ---- forms -----------------------------------------------------------------

/// A field under its name.
class Labelled extends StatelessWidget {
  const Labelled(this.label, {super.key, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: LookSpace.xs,
    children: [
      Text(label, style: context.words.bodySmall),
      Semantics(label: label, child: child),
    ],
  );
}

/// What went wrong in a dialog, or what to expect, with its sign.
class Said extends StatelessWidget {
  const Said(this.text, {super.key, this.warning = false});

  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final color = warning ? context.look.warning : context.look.bad;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: LookSpace.s,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(
            warning ? Icons.warning_amber_rounded : Icons.error_outline_rounded,
            size: 17,
            color: color,
          ),
        ),
        Expanded(
          child: Text(
            text,
            style: context.words.bodyMedium!.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
