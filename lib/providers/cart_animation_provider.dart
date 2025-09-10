import 'package:flutter/material.dart';

class CartAnimationProvider extends ChangeNotifier {
  int _bumpKey = 0;
  int get bumpKey => _bumpKey;

  void triggerBump() {
    _bumpKey++;
    notifyListeners();
  }
}
