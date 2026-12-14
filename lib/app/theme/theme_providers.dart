import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'colors.dart';

class AccentColorNotifier extends Notifier<Color> {
  @override
  Color build() => MelodyColors.defaultAccent;

  void set(Color color) => state = color;
}

final accentColorProvider =
    NotifierProvider<AccentColorNotifier, Color>(AccentColorNotifier.new);