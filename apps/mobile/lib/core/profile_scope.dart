import 'package:flutter/foundation.dart';

/// The active viewing profile's library key (8.4): '' for guests and for the
/// account's main profile (the original library), otherwise the profile id.
/// SessionController sets it; the library and its account sync follow it.
class ProfileScope {
  ProfileScope._();

  static final ValueNotifier<String> libraryKey = ValueNotifier('');

  static void set(String key) {
    if (libraryKey.value != key) libraryKey.value = key;
  }
}
