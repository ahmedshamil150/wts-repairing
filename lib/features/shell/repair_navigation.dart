import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which tab the repair shell is showing. Overview cards and the
/// "See all" buttons jump straight to another tab.
class RepairShellTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void set(int index) => state = index;
}

final repairShellTabProvider =
    NotifierProvider<RepairShellTabNotifier, int>(RepairShellTabNotifier.new);
