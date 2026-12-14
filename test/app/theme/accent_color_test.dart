import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody/app/theme/colors.dart';
import 'package:melody/app/theme/theme_providers.dart';

void main() {
  test('accent defaults to MELODY violet and can be changed', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(accentColorProvider), MelodyColors.defaultAccent);

    container.read(accentColorProvider.notifier).set(const Color(0xFF22C55E));
    expect(container.read(accentColorProvider), const Color(0xFF22C55E));
  });
}