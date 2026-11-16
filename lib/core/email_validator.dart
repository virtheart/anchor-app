/// 邮箱格式校验：纯函数，UI 只关心结果。
///
/// 目的是挡住「乱输入」而不是实现完整的 RFC 5322 —— 客户端不做真实投递验证，
/// 过度严格的正则反而会把合法邮箱挡在外面（例如 + 别名、单字母域名段）。
/// 这里按业界通行规则做结构性检查：
/// - 有且只有一个 `@`，本地段与域名段都不为空；
/// - 本地段允许字母数字与 `. _ % + -`，但首尾不能是 `.`，也不能出现连续的 `..`；
/// - 域名至少两段，顶级域是 2 位以上字母；
/// - 每段域名不以 `-` 开头或结尾；
/// - 总长 ≤ 254、本地段 ≤ 64（SMTP 上限）。
library;

/// 校验结果。`empty` 单独区分，是为了给「还没填」和「填错了」不同提示。
enum EmailProblem { none, empty, invalid }

abstract final class EmailValidator {
  /// SMTP 规定的整体上限。
  static const int maxLength = 254;

  /// SMTP 规定的 `@` 前长度上限。
  static const int maxLocalLength = 64;

  /// 结构：`本地段@域名段(.域名段)*.顶级域`，顶级域至少 2 位字母。
  static final RegExp _shape = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$',
  );

  static EmailProblem check(String raw) {
    final String value = raw.trim();
    if (value.isEmpty) return EmailProblem.empty;
    if (value.length > maxLength) return EmailProblem.invalid;
    // 连续点号在任何位置都不合法，顺手挡掉 "a@b..com"。
    if (value.contains('..')) return EmailProblem.invalid;

    final int at = value.indexOf('@');
    if (at <= 0 || at == value.length - 1) return EmailProblem.invalid;

    final String local = value.substring(0, at);
    if (local.length > maxLocalLength) return EmailProblem.invalid;
    if (local.startsWith('.') || local.endsWith('.')) {
      return EmailProblem.invalid;
    }

    if (!_shape.hasMatch(value)) return EmailProblem.invalid;

    // 正则允许 "a@-b.com"，域名标签不能以 - 开头或结尾。
    for (final String label in value.substring(at + 1).split('.')) {
      if (label.startsWith('-') || label.endsWith('-')) {
        return EmailProblem.invalid;
      }
    }
    return EmailProblem.none;
  }

  static bool isValid(String raw) => check(raw) == EmailProblem.none;
}
