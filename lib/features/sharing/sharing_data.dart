/// J · Sharing 的示例数据。
///
/// 项目成员名单目前是本地的固定团队（与设计稿 J01 / J03 一致），
/// 邀请与分配只改内存状态；接后端时替换成成员查询即可。
library;

enum MemberRole { owner, editor, viewer }

class SharingMember {
  const SharingMember({
    required this.key,
    required this.name,
    required this.email,
    required this.role,
    this.todayTasks = 0,
    this.pending = false,
    this.pendingDays = 0,
  });

  final String key;
  final String name;
  final String email;
  final MemberRole role;

  /// J03 分配抽屉里的「今天 N 项任务」。
  final int todayTasks;
  final bool pending;
  final int pendingDays;

  SharingMember copyWith({MemberRole? role}) => SharingMember(
    key: key,
    name: name,
    email: email,
    role: role ?? this.role,
    todayTasks: todayTasks,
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
    todayTasks: 9,
  ),
  SharingMember(
    key: 'jonah',
    name: 'Jonah Price',
    email: 'jonah@northwind.co',
    role: MemberRole.editor,
    todayTasks: 3,
  ),
  SharingMember(
    key: 'maya',
    name: 'Maya Lin',
    email: 'maya@lin.studio',
    role: MemberRole.editor,
    todayTasks: 5,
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

/// J02 的推荐联系人。
const List<SharingMember> sharingSuggestions = <SharingMember>[
  SharingMember(
    key: 'ava',
    name: 'Ava Thompson',
    email: 'ava@northwind.co',
    role: MemberRole.editor,
  ),
  SharingMember(
    key: 'ben',
    name: 'Ben Carter',
    email: 'ben.carter@gmail.com',
    role: MemberRole.editor,
  ),
];

/// 项目 `members` 是人数而不是名单，按顺序截取固定团队。
List<SharingMember> membersForProject(int count) =>
    sharingRoster.take(count.clamp(1, sharingRoster.length)).toList();

/// J02 发送后返回给 J01：邀请对象 + 角色。
class InviteResult {
  const InviteResult({required this.recipient, required this.role});

  final String recipient;
  final MemberRole role;

  /// 邀请页里输入的可能是邮箱，也可能是姓名；Pending 行直接展示原文。
  SharingMember toPending() => SharingMember(
    key: recipient,
    name: recipient,
    email: recipient,
    role: role,
    pending: true,
  );
}
