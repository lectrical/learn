import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The current time. Overridden in tests so timers can be controlled.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);
