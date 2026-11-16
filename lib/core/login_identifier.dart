/// 登录标识校验：一个输入框同时接受邮箱和手机号。
///
/// 含 `@` 的按邮箱规则走 [EmailValidator]；其余去掉空格 / 括号 / 连字符后
/// 按手机号规则（可带 `+`，7–15 位数字）检查。只挡「乱输入」，不做真实投递。
library;

import 'package:anchor_app/core/email_validator.dart';

enum IdentifierProblem { none, empty, invalid }

abstract final class LoginIdentifier {
  /// E.164 上限 15 位；下限 7 位是各国号码的通行最短长度。
  static final RegExp _phone = RegExp(r'^\+?\d{7,15}$');

  static String normalize(String raw) =>
      raw.trim().replaceAll(RegExp(r'[\s()-]'), '');

  static IdentifierProblem check(String raw) {
    final String value = raw.trim();
    if (value.isEmpty) return IdentifierProblem.empty;
    if (value.contains('@')) {
      return EmailValidator.isValid(value)
          ? IdentifierProblem.none
          : IdentifierProblem.invalid;
    }
    return _phone.hasMatch(normalize(value))
        ? IdentifierProblem.none
        : IdentifierProblem.invalid;
  }
}
