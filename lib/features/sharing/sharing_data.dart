/// J · Sharing 在没有后端（设计稿预览 / 组件测试）时的回退数据。
///
/// 接上 [SharingStore] 后页面走真实成员与邀请，这里只负责演示态。
library;

import 'package:anchor_app/core/sharing_api.dart';

class SharingMember {
  const SharingMember({
    required this.key,
    required this.name,
    required this.email,
    required this.role,
    this.pending = false,
    this.pendingDays = 0,
  });

  final String key;
  final String name;
  final String email;
  final MemberRole role;
  final bool pending;
  final int pendingDays;

  SharingMember copyWith({MemberRole? role}) => SharingMember(
    key: key,
    name: name,
    email: email,
    role: role ?? this.role,
    pending: pending,
    pendingDays: pendingDays,
  );
}

/// 项目成员按加入顺序排列：Riley 是 owner，其余是 editor。
const List<SharingMember> sharingRoster = <SharingMember>[
  SharingMember(
    key: 'riley',
    name: 'Riley Carter',
    email: 'riley.carter@gmail.com',
    role: MemberRole.owner,
  ),
  SharingMember(
    key: 'jonah',
    name: 'Jonah Price',
    email: 'jonah@northwind.co',
    role: MemberRole.editor,
  ),
  SharingMember(
    key: 'maya',
    name: 'Maya Lin',
    email: 'maya@lin.studio',
    role: MemberRole.editor,
  ),
];

/// J01 的 Pending 示例邀请。
const SharingMember sharingPendingSam = SharingMember(
  key: 'sam',
  name: 'sam.ortiz@gmail.com',
  email: 'sam.ortiz@gmail.com',
  role: MemberRole.viewer,
  pending: true,
  pendingDays: 2,
);

/// 项目 `members` 是人数而不是名单，按顺序截取固定团队。
List<SharingMember> membersForProject(int count) =>
    sharingRoster.take(count.clamp(1, sharingRoster.length)).toList();

/// J02 发送后返回给 J01：邀请对象 + 角色。
class InviteResult {
  const InviteResult({required this.recipient, required this.role});

  final String recipient;
  final MemberRole role;

  SharingMember toPending() => SharingMember(
    key: recipient,
    name: recipient,
    email: recipient,
    role: role,
    pending: true,
  );
}
