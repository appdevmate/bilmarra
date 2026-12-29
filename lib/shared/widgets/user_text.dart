import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart';

/// Text a person typed. It can be in the other language than the app: an
/// English sentence in the Arabic app keeps its full stop at its own end.
/// The block itself stays on the side where the page starts.
class UserText extends StatelessWidget {
  const UserText(this.text, {this.style, this.textAlign, super.key});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  /// Null: no letters to decide by (only signs, such as "..."), so follow the page.
  static TextDirection? directionOf(String text) =>
      switch (intl.Bidi.estimateDirectionOfText(text)) {
        intl.TextDirection.RTL => TextDirection.rtl,
        intl.TextDirection.LTR => TextDirection.ltr,
        _ => null,
      };

  /// For typed text inside a sentence of the app ("Note: ..."): invisible
  /// marks keep its direction apart from the words around it. Line by line,
  /// because a mark ends where its line ends.
  static String isolate(String text) =>
      text.split('\n').map((String line) => '\u2068$line\u2069').join('\n');

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: style,
    textDirection: directionOf(text),
    // "start" would follow the text here, not the page.
    textAlign:
        textAlign ??
        (Directionality.of(context) == TextDirection.rtl
            ? TextAlign.right
            : TextAlign.left),
  );
}
