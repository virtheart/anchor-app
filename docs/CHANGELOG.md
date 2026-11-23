# HostBox 更新日志

> 每次发布前把当批改动记在这里；正式发版时把「未发布」段落的标题改成版本号与发布日期即可。
> 覆盖范围：`anchor_app`（Flutter 客户端）、`anchor-server`（API）、`anchor-ui`（官网/后台）、`anchor-deploy`（部署配置）。

## 未发布 · 截至 2026-11-23

### 一、多人协作改为 Pro 功能（本次重点修复）

此前免费账号发邀请时，服务端只返回一句「失败」，用户不知道要开通会员。本次把整条链路改成结构化提示：

- 服务端 `create_invitation` 增加 `plan_limits.ensure_pro(db, user.id, "collaboration")`，未开通会员返回 **403**，body 为 `{"code":"pro_required","feature":"collaboration","message":"..."}`，不再是笼统报错。
- 客户端 `ApiException` 新增 `code` / `feature` 字段与 `isProRequired` 判定；`sharing_api`、`collaboration_api`、`task_api` 三处 `_fail()` 都能解析 Map 形式的 `detail`，不再把结构化错误当成空字符串。
- 新增统一引导组件 `lib/features/sharing/collaboration_pro_guard.dart`：命中 `pro_required` 时弹「需要 HostBox Pro」说明，可点「去开通」直达 `ProPaywallPage`。
- 接入 4 个入口：邀请页、指派任务抽屉、成员页（改角色 / 重发邀请）、共享项目页（接受 / 拒绝邀请）。
- 邀请页遇 `pro_required` 立即停止后续收件人，不再继续逐个尝试后弹通用失败。

**真机验证**：免费账号 `test-gamma@virtheart.com` → 项目「协作验证项目」→ 填被邀请邮箱 → 点「发送邀请」→ 正确弹出 Pro 引导 → 点「去开通」进入购买页（¥39.90 永久有效）。购买页截图见 `小米推送申请素材/协作-需要Pro提示.png`。

### 二、会员体系与支付宝支付

- Pro 改为**一次买断、永久有效**；`lifetime` 会员不受到期时间影响，旧的到期字段仅为兼容保留。
- 新增支付宝 App 支付全链路：商品列表、创建订单、轮询订单状态、异步通知验签与回调、订单超时/关单处理。Android 11+ 增加 `alipays://` 可见性声明。
- App 内新增「方案与兑换」页：会员状态、Pro 购买、AI 点数包、兑换码开通与开通记录。
- 支付反馈文案补齐：创建订单中、唤起支付宝中、支付成功 / 取消 / 失败 / 待确认、未安装支付宝、桌面端仅可查看权益（购买需回手机 App）。
- 新增后台订单管理与支付宝配置；订单列表支持按状态筛选，回调有审计记录。

### 三、AI 助手与点数

- 引入 AI 点数：开通 Pro 赠送 100 点，点数永久有效；每日另给免费额度。
- 助手页展示「今日剩余免费点数 / 点数余额」，点数用尽时给出明确的购买引导空状态，不再静默失败。
- 新增用户分组 `cohort`（`standard` / `beta`），AI 相关权益与文案只对内测分组展示，普通用户不出现 AI 入口。
- 新增 AI 用量统计、按功能扣除点数与后台用量查看。

### 四、任务、提醒与历史限制

- 免费账号最多同时保留 **3 个** 未来仍会触发的提醒；创建 / 编辑任务时由服务端校验，Pro 不受限制。
- 免费账号任务列表只返回**最近 7 天**的已完成记录，进行中的任务始终可见；Pro 可查看全部历史与高级统计。
- 会员开通 / 到期 / 提醒容量变化都有对应通知与推送。

> 注意：服务端已返回 `reminder_limit_reached` 结构化错误，但客户端目前仍落入通用失败文案，**专门的多提醒额度提示尚未接入**，属于后续待办。

### 五、隐私合规与法务页面

- 首次进入登录页弹出隐私政策同意 sheet：「同意并继续」后可登录，「暂不使用」在 Android / 桌面端退出应用（iOS 不主动退出）。
- 隐私政策 / 用户协议不再随 App 包内置，改为加载官网同一份页面：`/privacy/embed`、`/terms/embed`；移动端内嵌 WebView，桌面端跳系统浏览器。首启弹窗、小米开放平台登记链接、「我的」页入口三处指向同一份内容，避免文案不一致。
- 删除旧的 `legal_texts.dart` 内置长文本。

### 六、官网与管理后台

- 新增 `/privacy/embed`、`/terms/embed` 无导航页，供 App 内嵌与商店登记使用。
- 下载页重做，接入公开 App 版本接口（无需登录）展示最新 Android / iOS 版本（iOS 显示「待发布」）。
- 后台概览新增：App 用户数、Pro 会员数、今日收入、今日 AI 调用、近 7 天收入柱状图、商品构成、服务状态、待办提醒、App 版本卡片。
- 新增后台「订单」与「版本发布」管理页；版本支持上传安装包、记录 SHA-256、版本号与更新说明，下载走重定向并统计次数。
- 引入 `hash-wasm` 用于安装包摘要校验。

### 七、部署与运维

- 备份改为 API 进程内置：每天 03:30（Asia/Shanghai）自动执行，启动时若超过 24 小时未备份会先补一次；宿主机 crontab 需要删除，避免重复备份。可用 `BACKUP_WORKER_ENABLED=false` 关闭，改为宿主机 cron。
- `.env.prod.example` 与 `docker-compose.prod.yml` 增加 `BACKUP_WORKER_ENABLED`，示例镜像标签更新到 0.0.12。
- 新增公开下载接口 `/public/app/*`、支付宝通知入口 `/payments/alipay/*`、App 计费接口 `/app/billing/*`。

### 八、数据库迁移

新增三个迁移，发布时需要执行 `alembic upgrade head`：

| 迁移 | 内容 |
| --- | --- |
| `b7f1c2d3e4a5` | `billing_orders` 订单表、永久会员与 AI 点数余额字段 |
| `c3d4e5f6a7b8` | `app_releases` 版本发布表（平台、版本、文件、SHA-256、更新说明、下载次数） |
| `e6b7c8d9f0a1` | `app_users.cohort` 用户分组字段与索引 |

### 九、验证记录

- `flutter analyze`：`No issues found!`
- 协作相关 4 个用例（J01 成员页、J02 邀请页、J01→J02 Pending 行、J03 分配任务）全部通过。
- 全量 `flutter test` 仍有 12 个失败，均为文案 / 需求调整引起（Ask 术语、隐私同意等），与本次协作修复无关，待统一处理。
- `flutter build apk --debug --dart-define=ANCHOR_API_BASE_URL=http://127.0.0.1:8000/api` 构建成功，并完成真机 Pro 引导回归。

### 十、已知待办（发布前建议确认）

1. 被指派给他人的任务不进入默认 `/app/tasks` 列表（`anchor-server/app/api/app_tasks.py` 仍按 `Task.app_user_id == 当前用户` 过滤），只有带 `project_id` 查询才能看到；需产品决定是否并入「今天 / 收件箱」。
2. 免费用户提醒数量达到上限时，客户端缺少专门的 `reminder_limit_reached` 提示与 Pro 引导。
3. 邀请闭环的真机完整回归（开通 Pro → 邀请 → 对方收到邀请 → 接受 → 成员列表更新）尚未走完；本次只验证了免费账号被正确拦截与引导。

---

## 发布模板

```md
## vX.Y.Z · YYYY-MM-DD

### 新增
- 

### 修复
- 

### 变更
- 

### 升级注意
- 
```
