class DouYinResp {
  final dynamic code;
  final dynamic permission;
  final dynamic authCode;
  final dynamic state;

  const DouYinResp({
    required this.code,
    required this.permission,
    required this.authCode,
    required this.state,
  });

  factory DouYinResp.fromJson(Map<String, dynamic> json) {
    return DouYinResp(
      code: json['code'],
      permission: json['permission'],
      authCode: json['authCode'],
      state: json['state'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'permission': permission,
      'authCode': authCode,
      'state': state,
    };
  }
}
