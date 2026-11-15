import 'package:shared_preferences/shared_preferences.dart';

/// 模拟登录态：用一个本地 token 表示「已登录」。
/// 接入真实鉴权时，替换此类实现即可，上层页面不需要改动。
class AuthRepository {
  const AuthRepository(this._prefs);

  static const String tokenKey = 'anchor.mock_token';
  static const String mockToken = 'anchor_mock_token_v1';

  final SharedPreferences _prefs;

  bool get isSignedIn {
    final token = _prefs.getString(tokenKey);
    return token != null && token.isNotEmpty;
  }

  Future<void> signIn() => _prefs.setString(tokenKey, mockToken);

  Future<void> signOut() => _prefs.remove(tokenKey);
}
