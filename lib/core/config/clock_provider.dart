import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Current time source. Overridden in tests for stable results.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
