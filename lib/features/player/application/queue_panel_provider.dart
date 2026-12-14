import 'package:flutter_riverpod/flutter_riverpod.dart';

class QueuePanelController extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void close() => state = false;
}

final queuePanelOpenProvider =
    NotifierProvider<QueuePanelController, bool>(QueuePanelController.new);