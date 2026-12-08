import 'package:flutter/foundation.dart';

/// Bottom-nav index for [RoleShell]. Shared so Profile shortcuts can jump tabs.
class ShellTabController extends ChangeNotifier {
  int _index = 0;

  int get index => _index;

  void go(int index) {
    if (index == _index) return;
    _index = index;
    notifyListeners();
  }
}
