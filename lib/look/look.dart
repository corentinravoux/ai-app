// Written by onelook from look.toml. Do not edit: change look.toml and write again.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The colours of one theme.
@immutable
class Look extends ThemeExtension<Look> {
  final Color ground, surface, desk, raised, selected, onSelected, button, hover, track, line, outline, ink, muted, disabled, select, good, warning, bad, highlight, action, onAction, actionHover, mark, markFill, markPaper;
  final bool isDark;

  /// No animation, no ripple, no transparency.
  final bool isFlat;

  const Look._({required this.ground, required this.surface, required this.desk, required this.raised, required this.selected, required this.onSelected, required this.button, required this.hover, required this.track, required this.line, required this.outline, required this.ink, required this.muted, required this.disabled, required this.select, required this.good, required this.warning, required this.bad, required this.highlight, required this.action, required this.onAction, required this.actionHover, required this.mark, required this.markFill, required this.markPaper, required this.isDark, required this.isFlat});

  static const dark = Look._(
    ground: Color(0xFF181818),
    surface: Color(0xFF101010),
    desk: Color(0xFF181818),
    raised: Color(0xFF1F1F1E),
    selected: Color(0xFF2B2B2B),
    onSelected: Color(0xFFF0EFEC),
    button: Color(0xFF2B2B2B),
    hover: Color(0xFF383838),
    track: Color(0xFF363636),
    line: Color(0xFF303030),
    outline: Color(0x00000000),
    ink: Color(0xFFF0EFEC),
    muted: Color(0xFFA5A49F),
    disabled: Color(0xFF7C7C79),
    select: Color(0xFF8CC4D2),
    good: Color(0xFF5CCB8E),
    warning: Color(0xFFE9B45A),
    bad: Color(0xFFF0857A),
    highlight: Color(0xFF4A4526),
    action: Color(0xFFF0EFEC),
    onAction: Color(0xFF181818),
    actionHover: Color(0xFFFFFFFF),
    mark: Color(0xFF7FAAFA),
    markFill: Color(0xFF7FAAFA),
    markPaper: Color(0xFF4B72BE),
    isDark: true,
    isFlat: false,
  );

  static const light = Look._(
    ground: Color(0xFFFFFFFF),
    surface: Color(0xFFF2F2F0),
    desk: Color(0xFFE6E6E4),
    raised: Color(0xFFFFFFFF),
    selected: Color(0xFFE3E3E0),
    onSelected: Color(0xFF1B1B1A),
    button: Color(0xFFE5E5E4),
    hover: Color(0xFFD6D6D4),
    track: Color(0xFFDCDCDB),
    line: Color(0xFFE4E4E1),
    outline: Color(0x00000000),
    ink: Color(0xFF1B1B1A),
    muted: Color(0xFF63625E),
    disabled: Color(0xFF8A8985),
    select: Color(0xFF1F7A92),
    good: Color(0xFF187343),
    warning: Color(0xFF8F5A00),
    bad: Color(0xFFB93327),
    highlight: Color(0xFFFBF0B5),
    action: Color(0xFF1B1B1A),
    onAction: Color(0xFFFFFFFF),
    actionHover: Color(0xFF3B3B39),
    mark: Color(0xFF4B72BE),
    markFill: Color(0xFF7FAAFA),
    markPaper: Color(0xFF4B72BE),
    isDark: false,
    isFlat: false,
  );

  static const eink = Look._(
    ground: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    desk: Color(0xFFFFFFFF),
    raised: Color(0xFFFFFFFF),
    selected: Color(0xFF000000),
    onSelected: Color(0xFFFFFFFF),
    button: Color(0xFFFFFFFF),
    hover: Color(0xFFFFFFFF),
    track: Color(0xFFCCCCCC),
    line: Color(0xFFBBBBBB),
    outline: Color(0xFF000000),
    ink: Color(0xFF000000),
    muted: Color(0xFF000000),
    disabled: Color(0xFF767676),
    select: Color(0xFF000000),
    good: Color(0xFF000000),
    warning: Color(0xFF000000),
    bad: Color(0xFF000000),
    highlight: Color(0xFFDDDDDD),
    action: Color(0xFF000000),
    onAction: Color(0xFFFFFFFF),
    actionHover: Color(0xFF000000),
    mark: Color(0xFF000000),
    markFill: Color(0xFF000000),
    markPaper: Color(0xFF000000),
    isDark: false,
    isFlat: true,
  );

  @override
  Look copyWith() => this;

  @override
  Look lerp(Look? other, double t) => t < 0.5 ? this : (other ?? this);
}

const lookFont = 'Barlow', lookFontCode = 'IBM Plex Mono';

abstract final class LookWeight {
  static const normal = FontWeight.w400;
  static const medium = FontWeight.w500;
  static const strong = FontWeight.w600;
}

abstract final class LookText {
  static const figure = 24.0;
  static const title = 28.0;
  static const lead = 20.0;
  static const section = 17.0;
  static const item = 16.0;
  static const body = 15.0;
  static const small = 14.0;
}

abstract final class LookSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 20.0;
  static const xxl = 32.0;
}

abstract final class LookCorner {
  static const panel = 10.0;
  static const control = 7.0;
  static const check = 5.0;
}

abstract final class LookSize {
  static const control = 38.0;
  static const controlSmall = 30.0;
  static const touch = 50.0;
  static const menuRow = 34.0;
  static const menuWidth = 208.0;
  static const bar = 60.0;
  static const pageTop = 28.0;
  static const pageSide = 40.0;
  static const icon = 20.0;
  static const outline = 1.5;
}

extension LookOf on BuildContext {
  Look get look => Theme.of(this).extension<Look>()!;

  /// Whether the theme was made for a finger.
  bool get lookTouch => Theme.of(this).materialTapTargetSize == MaterialTapTargetSize.padded;
}

/// The bars of Android, above and below the page: AnnotatedRegion(value: lookBars(context.look), child: …).
SystemUiOverlayStyle lookBars(Look look) => (look.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
    .copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: look.ground);

/// The Material theme of [look]. With [touch], buttons and fields are taller.
ThemeData lookTheme(Look look, {bool touch = false}) {
  final height = touch ? LookSize.touch : LookSize.control;
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(LookCorner.control));
  final outline = BorderSide(color: look.outline, width: LookSize.outline);
  final floating = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(LookCorner.panel),
    side: look.outline.a > 0 ? outline : BorderSide(color: look.track),
  );

  TextStyle text(double size, FontWeight weight, Color color, [double tracking = 0]) =>
      TextStyle(
        fontFamily: lookFont,
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: tracking,
        height: size > LookText.lead ? 1.2 : 1.4,
        leadingDistribution: TextLeadingDistribution.even,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  // Off, under the pointer or pressed, at rest.
  WidgetStateProperty<Color?> states(Color off, Color hover, Color rest) => WidgetStateProperty.resolveWith((s) =>
      s.contains(WidgetState.disabled)
          ? off
          : s.contains(WidgetState.hovered) || s.contains(WidgetState.pressed)
              ? hover
              : rest);
  WidgetStateProperty<BorderSide?> ring(BorderSide rest) => WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.focused) ? BorderSide(color: look.select, width: 2) : rest);

  ButtonStyle button(Color back, Color hover, Color front) => ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(height, height)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: LookSpace.l)),
        elevation: const WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(shape),
        textStyle: WidgetStatePropertyAll(text(LookText.body, LookWeight.medium, front)),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        backgroundColor: states(look.button, hover, back),
        foregroundColor: states(look.disabled, front, front),
        side: ring(outline),
      );

  OutlineInputBorder field(BorderSide side) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(LookCorner.control), borderSide: side);

  final base = ThemeData(
    brightness: look.isDark ? Brightness.dark : Brightness.light,
    fontFamily: lookFont,
    scaffoldBackgroundColor: look.ground,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: touch ? MaterialTapTargetSize.padded : MaterialTapTargetSize.shrinkWrap,
    hoverColor: look.hover,
    canvasColor: look.raised,
    splashFactory: look.isFlat ? NoSplash.splashFactory : null,
    // On Android, the default one of Flutter fades the whole page: heavy, and it killed an emulator.
    pageTransitionsTheme: look.isFlat
        ? PageTransitionsTheme(builders: {for (final p in TargetPlatform.values) p: const _NoTransition()})
        : const PageTransitionsTheme(builders: {TargetPlatform.android: OpenUpwardsPageTransitionsBuilder()}),
    colorScheme: (look.isDark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
      primary: look.action,
      onPrimary: look.onAction,
      surface: look.surface,
      onSurface: look.ink,
      onSurfaceVariant: look.muted,
      outline: look.muted,
      outlineVariant: look.line,
      error: look.bad,
      onError: look.ground,
    ),
  );
  return base.copyWith(
    extensions: [look],
    textTheme: base.textTheme.copyWith(
      displaySmall: text(LookText.figure, LookWeight.strong, look.ink, -.3),
      headlineMedium: text(LookText.title, LookWeight.strong, look.ink, -.3),
      titleMedium: text(LookText.section, LookWeight.strong, look.ink),
      titleLarge: text(LookText.lead, LookWeight.normal, look.ink),
      bodyLarge: text(LookText.item, LookWeight.normal, look.ink),
      bodyMedium: text(LookText.body, LookWeight.normal, look.ink),
      bodySmall: text(LookText.small, LookWeight.normal, look.muted),
    ),
    iconTheme: IconThemeData(size: LookSize.icon, color: look.ink),
    dividerTheme: DividerThemeData(color: look.line, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: look.ground,
      foregroundColor: look.ink,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: text(LookText.section, LookWeight.strong, look.ink),
    ),
    cardTheme: CardThemeData(
      color: look.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(LookCorner.panel), side: outline),
    ),
    filledButtonTheme: FilledButtonThemeData(style: button(look.action, look.actionHover, look.onAction)),
    // The plain button. Elevated or outlined, it is the same one.
    elevatedButtonTheme: ElevatedButtonThemeData(style: button(look.button, look.hover, look.ink)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: button(look.button, look.hover, look.ink)),
    // On a phone only. On a wide screen the main button is at the top of the page.
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: look.action,
      foregroundColor: look.onAction,
      elevation: 0,
      hoverElevation: 0,
      focusElevation: 0,
      highlightElevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(LookCorner.panel)),
    ),
    // A link: a small action inside a text or a list. Never the answer of a dialog.
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size.zero),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: LookSpace.xs)),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(shape),
        side: ring(BorderSide.none),
        foregroundColor: states(look.disabled, look.ink, look.ink),
        textStyle: WidgetStatePropertyAll(text(LookText.body, LookWeight.normal, look.ink)
            .copyWith(decoration: TextDecoration.underline, decorationColor: look.muted)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        iconSize: WidgetStatePropertyAll(touch ? 22 : LookSize.icon),
        minimumSize: WidgetStatePropertyAll(Size.square(touch ? 48 : LookSize.controlSmall)),
        fixedSize: WidgetStatePropertyAll(Size.square(touch ? 48 : LookSize.controlSmall)),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(shape),
        side: ring(BorderSide.none),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled)
            ? look.disabled
            : s.contains(WidgetState.selected)
                ? look.onSelected
                : look.ink),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected)
            ? look.selected
            : s.contains(WidgetState.hovered)
                ? look.hover
                : Colors.transparent),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      visualDensity: touch ? null : const VisualDensity(horizontal: -4, vertical: -4),
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? look.ink : Colors.transparent),
      checkColor: WidgetStatePropertyAll(look.ground),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      side: WidgetStateBorderSide.resolveWith((s) => BorderSide(
          width: s.contains(WidgetState.focused) ? 2 : 1.75,
          color: s.contains(WidgetState.focused)
              ? look.select
              : s.contains(WidgetState.selected)
                  ? look.ink
                  : look.muted)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(LookCorner.check)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected)
          ? look.ground
          : s.contains(WidgetState.disabled)
              ? look.disabled
              : look.muted),
      trackColor: WidgetStateProperty.resolveWith((s) => !s.contains(WidgetState.selected)
          ? look.surface
          : s.contains(WidgetState.disabled)
              ? look.disabled
              : look.ink),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.focused)
          ? look.select
          : s.contains(WidgetState.selected)
              ? Colors.transparent
              : look.muted),
      trackOutlineWidth: const WidgetStatePropertyAll(1.75),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    // A few options side by side in a form. For pages, LookTabs.
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(0, height)),
        elevation: const WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(shape),
        side: ring(look.outline.a > 0 ? outline : BorderSide(color: look.track)),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        textStyle: WidgetStatePropertyAll(text(LookText.body, LookWeight.normal, look.ink)),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected)
            ? look.selected
            : s.contains(WidgetState.hovered)
                ? look.hover
                : Colors.transparent),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected)
            ? look.onSelected
            : s.contains(WidgetState.disabled)
                ? look.disabled
                : look.ink),
      ),
      selectedIcon: const SizedBox.shrink(),
    ),
    // Also the rows of SwitchListTile and CheckboxListTile.
    listTileTheme: ListTileThemeData(
      contentPadding: EdgeInsets.zero,
      horizontalTitleGap: LookSpace.m,
      minTileHeight: touch ? 48 : LookSize.control,
      iconColor: look.ink,
      selectedColor: look.onSelected,
      selectedTileColor: look.selected,
      shape: shape,
      titleTextStyle: text(LookText.body, LookWeight.normal, look.ink),
      subtitleTextStyle: text(LookText.small, LookWeight.normal, look.muted),
      leadingAndTrailingTextStyle: text(LookText.small, LookWeight.normal, look.muted),
    ),
    // For how full something is, LookGauge.
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: look.ink,
      linearTrackColor: look.track,
      linearMinHeight: 4,
      borderRadius: BorderRadius.circular(2),
      strokeWidth: 2.5,
      constraints: const BoxConstraints.tightFor(width: 22, height: 22),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(6),
      radius: const Radius.circular(3),
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.hovered) || s.contains(WidgetState.dragged) ? look.muted : look.disabled),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: look.select,
      selectionHandleColor: look.select,
      selectionColor: look.isFlat ? look.highlight : look.select.withValues(alpha: .3),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: look.surface,
      hintStyle: text(LookText.body, LookWeight.normal, look.muted),
      isDense: true,
      errorMaxLines: 4,
      prefixIconColor: look.muted,
      prefixIconConstraints: BoxConstraints(minWidth: 40, minHeight: height),
      suffixIconConstraints: BoxConstraints(minWidth: 40, minHeight: height),
      constraints: BoxConstraints(minHeight: height),
      contentPadding: EdgeInsets.symmetric(horizontal: LookSpace.m, vertical: (height - LookText.body * 1.4) / 2),
      enabledBorder: field(look.outline.a > 0 ? outline : BorderSide(color: look.track)),
      focusedBorder: field(BorderSide(color: look.select, width: 2)),
      errorBorder: field(BorderSide(color: look.bad, width: look.isFlat ? 3 : 1.5)),
      focusedErrorBorder: field(BorderSide(color: look.bad, width: look.isFlat ? 3 : 2)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: look.raised,
      surfaceTintColor: Colors.transparent,
      shape: floating,
      titleTextStyle: text(LookText.section, LookWeight.strong, look.ink),
      contentTextStyle: text(LookText.body, LookWeight.normal, look.muted),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: look.raised,
      surfaceTintColor: Colors.transparent,
      textStyle: text(LookText.item, LookWeight.normal, look.ink),
      shape: floating,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: look.raised,
      contentTextStyle: text(LookText.body, LookWeight.normal, look.ink),
      actionTextColor: look.ink,
      shape: floating,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: look.action, borderRadius: BorderRadius.circular(LookCorner.check)),
      textStyle: text(LookText.small, LookWeight.normal, look.onAction),
    ),
  );
}

class _NoTransition extends PageTransitionsBuilder {
  const _NoTransition();

  @override
  Widget buildTransitions<T>(
          PageRoute<T> route, BuildContext context, Animation<double> a, Animation<double> b, Widget child) =>
      child;
}

/// The style of a button inside a list or a side panel.
const lookSmall = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size(LookSize.controlSmall, LookSize.controlSmall)),
  padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 10)),
);

/// An app with pages: the menu on the left, the page beside it.
class LookApp extends StatelessWidget {
  const LookApp({super.key, required this.side, required this.page});

  final Widget side, page;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        // The keyboard goes through the menu, then through the page.
        children: [
          SizedBox(width: LookSize.menuWidth, child: FocusTraversalGroup(child: side)),
          Expanded(child: FocusTraversalGroup(child: page)),
        ],
      );
}

/// The menu: the logo and the name, the rows, and at the bottom the settings and what the app is doing.
class LookSide extends StatelessWidget {
  const LookSide({super.key, required this.logo, required this.name, required this.children, this.last = const []});

  final Widget logo;
  final String name;
  final List<Widget> children, last;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: context.look.surface,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(LookSpace.m, 26, LookSpace.m, LookSpace.xl),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(LookSpace.m, 0, LookSpace.m, 24),
              child: Row(children: [
                SizedBox.square(dimension: 28, child: logo),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(name,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyLarge!.copyWith(fontWeight: LookWeight.strong)),
                ),
              ]),
            ),
            Expanded(child: ListView(padding: EdgeInsets.zero, children: children)),
            ...last,
          ]),
        ),
      );
}

/// A row of the menu. A word and, at the end, a count or a sign. No icon.
class LookMenu extends StatelessWidget {
  const LookMenu(this.label, {super.key, this.count, this.end, this.on = false, this.inside = false, this.onTap});

  final String label;
  final int? count;
  final Widget? end;

  /// Where the user is.
  final bool on;

  /// Inside the row above.
  final bool inside;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => _Press(
        on: on,
        onTap: onTap,
        height: context.lookTouch ? 48 : LookSize.menuRow,
        padding: EdgeInsets.only(left: inside ? 28 : LookSpace.m, right: LookSpace.m),
        size: LookText.item,
        child: Row(children: [
          Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
          if (count != null)
            Text('$count', style: Theme.of(context).textTheme.bodySmall!.copyWith(color: on ? context.look.onSelected : null)),
          ?end,
        ]),
      );
}

/// The name of a group of the menu, under a line.
class LookGroup extends StatelessWidget {
  const LookGroup(this.label, {super.key, this.end});

  final String label;
  final Widget? end;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(LookSpace.m, 18, LookSpace.m, 2),
        padding: const EdgeInsets.only(top: 14),
        constraints: const BoxConstraints(minHeight: 44),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: context.look.line))),
        child: Row(children: [
          Expanded(child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
          ?end,
        ]),
      );
}

/// What the app is doing, in words, at the bottom of the menu.
class LookNote extends StatelessWidget {
  const LookNote(this.text, {super.key, this.end});

  final String text;
  final Widget? end;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(LookSpace.m, 2, LookSpace.m, 0),
        constraints: const BoxConstraints(minHeight: 30),
        child: Row(children: [
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
          ?end,
        ]),
      );
}

/// The top of a page: its name or the state one came to read, and the buttons. On one line: on a phone, write the
/// title and the note one under the other, on as many lines as they need.
class LookHead extends StatelessWidget {
  const LookHead(this.title, {super.key, this.start, this.note, this.actions = const []});

  final String title;
  final Widget? start;
  final String? note;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: LookSize.control),
        child: Row(children: [
          if (start != null) ...[start!, const SizedBox(width: LookSpace.m)],
          Expanded(
            child: Text.rich(
              TextSpan(text: title, style: Theme.of(context).textTheme.headlineMedium, children: [
                if (note != null) ...[
                  const WidgetSpan(child: SizedBox(width: 14)),
                  TextSpan(text: note, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: context.look.muted)),
                ],
              ]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          for (final action in actions) Padding(padding: const EdgeInsets.only(left: LookSpace.s), child: action),
        ]),
      );
}

/// Pages or options side by side. Without [onChanged], they cannot be used now. [ends] are signs after the words.
class LookTabs extends StatelessWidget {
  const LookTabs(this.labels, {super.key, required this.selected, required this.onChanged, this.ends = const []});

  final List<String> labels;
  final int selected;
  final ValueChanged<int>? onChanged;
  final List<Widget?> ends;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (final (i, label) in labels.indexed)
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: _Press(
              on: i == selected,
              onTap: onChanged == null ? null : () => onChanged!(i),
              off: onChanged == null,
              height: context.lookTouch ? 48 : LookSize.controlSmall,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              size: context.lookTouch ? LookText.item : LookText.body,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(label),
                if (ends.elementAtOrNull(i) case final end?) ...[const SizedBox(width: LookSpace.s), end],
              ]),
            ),
          ),
      ]);
}

/// One thing that is wrong: what it is, what to do, and the button that goes there.
class LookProblem {
  const LookProblem(this.text, {required this.todo, this.warning = false, this.action});

  final String text, todo;
  final bool warning;
  final Widget? action;
}

/// What is wrong, the worst first, right under the title. No box. What to do can be copied: it may be a command.
/// On a phone, put each one in a LookRow that opens the page, instead of a button.
class LookTrouble extends StatelessWidget {
  const LookTrouble(this.problems, {super.key});

  final List<LookProblem> problems;

  @override
  Widget build(BuildContext context) {
    final look = context.look, words = Theme.of(context).textTheme;
    return Column(children: [
      for (final p in problems)
        Padding(
          padding: EdgeInsets.only(top: p == problems.first ? 0 : LookSpace.m),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 14),
              child: Icon(p.warning ? Icons.warning_amber_rounded : Icons.error_outline_rounded,
                  color: p.warning ? look.warning : look.bad),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.text, style: words.titleMedium!.copyWith(fontWeight: LookWeight.normal)),
                LookCopyable(p.todo, style: words.bodyMedium!.copyWith(color: look.muted)),
              ]),
            ),
            if (p.action != null) Padding(padding: const EdgeInsets.only(left: LookSpace.l), child: p.action),
          ]),
        ),
    ]);
  }
}

/// Names in grey, values in ink.
class LookFacts extends StatelessWidget {
  const LookFacts(this.facts, {super.key});

  final List<(String, Widget)> facts;

  @override
  Widget build(BuildContext context) => Table(
        // On a phone, a long name leaves room for the value.
        columnWidths: const {0: MinColumnWidth(IntrinsicColumnWidth(), FractionColumnWidth(.44)), 1: FlexColumnWidth()},
        children: [
          for (final (name, value) in facts)
            TableRow(children: [
              Padding(
                padding: const EdgeInsets.only(right: 22, bottom: LookSpace.s),
                child: Text(name, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: context.look.muted)),
              ),
              Padding(padding: const EdgeInsets.only(bottom: LookSpace.s), child: value),
            ]),
        ],
      );
}

/// How full something is, from 0 to 1.
class LookGauge extends StatelessWidget {
  const LookGauge(this.value, {super.key});

  final double value;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: LinearProgressIndicator(
          value: value.clamp(0, 1).toDouble(),
          minHeight: 8,
          color: context.look.ink,
          backgroundColor: context.look.track,
        ),
      );
}

/// Rows under a line each. [numbers] are the columns written from the right, their unit in the heading.
class LookTable extends StatelessWidget {
  const LookTable({super.key, required this.head, required this.rows, this.numbers = const {}, this.widths = const {}});

  final List<String> head;
  final List<List<Widget>> rows;
  final Set<int> numbers;
  final Map<int, TableColumnWidth> widths;

  @override
  Widget build(BuildContext context) {
    final words = Theme.of(context).textTheme;
    Widget cell(int column, Widget child) => Padding(
          padding: EdgeInsets.only(right: column == head.length - 1 ? 0 : LookSpace.l),
          child: Align(alignment: numbers.contains(column) ? Alignment.centerRight : Alignment.centerLeft, child: child),
        );
    return Table(
      columnWidths: widths,
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(children: [
          for (final (i, name) in head.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: cell(i, Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: words.bodySmall)),
            ),
        ]),
        for (final row in rows)
          TableRow(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: context.look.line))),
            children: [
              for (final (i, child) in row.indexed)
                SizedBox(
                  height: context.lookTouch ? 48 : 33,
                  child: cell(i, DefaultTextStyle(style: words.bodyMedium!, maxLines: 1, overflow: TextOverflow.ellipsis, child: child)),
                ),
            ],
          ),
      ],
    );
  }
}

/// Words to select and copy. The keyboard passes over them: nothing would show that it is there.
class LookCopyable extends StatelessWidget {
  const LookCopyable(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Focus(
        canRequestFocus: false,
        descendantsAreTraversable: false,
        child: SelectableText(text, style: style),
      );
}

/// A key, a command or a reply, on its own ground.
class LookCode extends StatelessWidget {
  const LookCode(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(LookSpace.m),
        decoration: BoxDecoration(color: context.look.surface, borderRadius: BorderRadius.circular(LookCorner.control)),
        child: LookCopyable(text,
            style: Theme.of(context)
                .textTheme
                .bodyMedium!
                .copyWith(fontFamily: lookFontCode, fontSize: LookText.small, height: 1.5)),
      );
}

/// A row that opens something. Its grey and its ring go a little past the words.
class LookRow extends StatefulWidget {
  const LookRow({super.key, required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<LookRow> createState() => _LookRowState();
}

class _LookRowState extends State<LookRow> {
  bool over = false, ring = false;

  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: widget.onTap,
          onHover: (v) => setState(() => over = v),
          onHighlightChanged: (v) => setState(() => over = v),
          onFocusChange: (v) => setState(() => ring = v),
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          highlightColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(
              left: -10,
              right: -10,
              top: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: over ? context.look.hover : null,
                  borderRadius: BorderRadius.circular(LookCorner.control),
                  border: ring ? Border.all(color: context.look.select, width: 2) : null,
                ),
              ),
            ),
            MergeSemantics(child: Semantics(button: true, child: widget.child)),
          ]),
        ),
      );
}

/// A page with nothing in it yet: what will come here, and how.
class LookEmpty extends StatelessWidget {
  const LookEmpty(this.title, {super.key, required this.text, this.action});

  final String title, text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: LookSpace.xs),
          Text(text, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: context.look.muted)),
          if (action != null) Padding(padding: const EdgeInsets.only(top: LookSpace.l), child: action),
        ]),
      );
}

/// What can be chosen: grey under the pointer, on the chosen grey when it is, with a ring for the keyboard.
class _Press extends StatefulWidget {
  const _Press({
    required this.on,
    required this.onTap,
    required this.height,
    required this.padding,
    required this.size,
    required this.child,
    this.off = false,
  });

  final bool on, off;
  final VoidCallback? onTap;
  final double height, size;
  final EdgeInsets padding;
  final Widget child;

  @override
  State<_Press> createState() => _PressState();
}

class _PressState extends State<_Press> {
  bool ring = false;

  @override
  Widget build(BuildContext context) {
    final look = context.look, corner = BorderRadius.circular(LookCorner.control);
    return Semantics(
      selected: widget.on,
      child: Material(
        color: widget.on ? look.selected : Colors.transparent,
        borderRadius: corner,
        child: InkWell(
          onTap: widget.onTap,
          onFocusChange: (focus) => setState(() => ring = focus),
          borderRadius: corner,
          hoverColor: widget.on ? Colors.transparent : look.hover,
          focusColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          child: Container(
            height: widget.height,
            padding: widget.padding,
            foregroundDecoration:
                ring ? BoxDecoration(borderRadius: corner, border: Border.all(color: look.select, width: 2)) : null,
            child: DefaultTextStyle(
              style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                    fontSize: widget.size,
                    color: widget.off
                        ? look.disabled
                        : widget.on
                            ? look.onSelected
                            : look.ink,
                    fontWeight: widget.on ? LookWeight.strong : LookWeight.normal,
                  ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
