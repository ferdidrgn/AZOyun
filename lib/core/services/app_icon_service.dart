import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_icon_web_stub.dart'
    if (dart.library.html) 'app_icon_web.dart' as web_icon;

/// Persists the player's AZ Oyun icon choice and applies platform-specific branding.
class AppIconService extends ChangeNotifier {
  AppIconService._();

  static final AppIconService instance = AppIconService._();
  static const defaultIconId = 8;
  static const iconIds = <int>[3, 8, 13];
  static const _preferenceKey = 'az_app_icon_v1';
  static const _channel = MethodChannel('azoyun/app_icon');

  int _selectedIconId = defaultIconId;
  static bool get isSupportedPlatform =>
      kIsWeb || defaultTargetPlatform == TargetPlatform.android;
  int get selectedIconId => _selectedIconId;
  String get selectedAsset => 'assets/branding/az-icon-$_selectedIconId.png';

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.getInt(_preferenceKey);
    _selectedIconId = iconIds.contains(stored) ? stored! : defaultIconId;
    try {
      await _apply(_selectedIconId);
    } on PlatformException {
      // The manifest default is icon 8; a native sync failure must not block startup.
    } on MissingPluginException {
      // The Flutter web/iOS variants do not register the Android channel.
    }
    notifyListeners();
  }

  Future<bool> select(int iconId) async {
    if (!isSupportedPlatform || !iconIds.contains(iconId)) return false;
    try {
      await _apply(iconId);
      final preferences = await SharedPreferences.getInstance();
      await preferences.setInt(_preferenceKey, iconId);
      _selectedIconId = iconId;
      notifyListeners();
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> _apply(int iconId) async {
    if (kIsWeb) {
      web_icon.updateWebIcon(iconId);
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      final applied = await _channel.invokeMethod<bool>(
        'setAppIcon',
        <String, int>{'iconId': iconId},
      );
      if (applied == false) {
        throw PlatformException(code: 'icon_update_failed');
      }
    }
  }
}
