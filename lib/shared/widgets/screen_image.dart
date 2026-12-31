import 'package:material_ui/material_ui.dart';

/// A picture from the internet, decoded at the size it has on the screen and
/// not at its full size. A 1600 pixel photo takes about 8 MB of memory, the
/// same photo in a small circle a few kilobytes (docs/performance.md).
/// [width] is the width of the box in logical pixels.
ImageProvider<Object> screenImage(
  BuildContext context,
  String url, {
  required double width,
}) => ResizeImage(
  NetworkImage(url),
  // Some room for a wide picture that is cut to fill the box.
  width: (width * 1.5 * MediaQuery.devicePixelRatioOf(context)).ceil(),
);
