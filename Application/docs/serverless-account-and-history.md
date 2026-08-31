# Serverless 账号与数独历史

## 结论

“静格”当前只需要按账号保存数独完成历史和少量统计，适合使用 AppGallery Connect（AGC）的云函数与云数据库，不需要维护常驻应用服务器。

推荐基线如下：

- Account Kit 标准华为账号登录负责取得一次性 Authorization Code。
- AGC Node.js 云函数保存 Client Secret，完成换码、令牌校验和应用用户映射。
- 云函数签发“静格”自己的短期应用会话；客户端不持有 Client Secret，也不直接用华为 Access Token 访问业务数据。
- 历史写入和查询经过云函数，由已验证会话推导 `ownerId`。
- 客户端先保存本地完成记录，再异步、幂等地同步；断网不影响完成游戏。
- 访客历史默认只保存在本地，登录后是否合并必须由用户确认。

按官方当前计费说明，云函数免费试用额度包括每月 100 万次调用、400,000 GB-s 和 5 GB 函数外网出流量。对早期数独历史业务通常足够，但上线前仍需确认项目所在区域的云数据库配额并设置用量提醒。

## 为什么仍需要受信任的云函数

Authorization Code 不是用户标识，也不是应用会话。它有效期为五分钟且只能使用一次，必须与 Client ID、Client Secret 一起在受信任环境向华为账号 OAuth 服务交换。

如果客户端取得 Code 后直接记为“已登录”，存在三个问题：

1. 没有校验 Code 是否属于本应用、是否有效以及对应哪个账号。
2. 无法建立可过期、可刷新、可撤销的业务会话。
3. 客户端可以伪造历史记录中的用户标识，数据所有权没有可信边界。

Client Secret 不能放在 ArkTS、HAP、普通云数据库字段或 Git 中。云函数是本项目最小的受信任执行边界。

## 约束

### Account Kit

本项目属于游戏应用，使用标准华为账号登录：

```typescript
loginType: loginComponentManager.LoginType.ID
```

不改为获取手机号的 `QUICK_LOGIN`，也不申请、读取或保存手机号。

服务端换码请求：

```text
POST https://oauth-login.cloud.huawei.com/oauth2/v3/token
Content-Type: application/x-www-form-urlencoded

grant_type=authorization_code
code=<一次性 Authorization Code>
client_id=<应用 Client ID>
client_secret=<仅云端可见>
supportAlg=PS256
```

随后通过 POST 表单将 `access_token` 和 `open_id=OPENID` 提交到官方 Access Token 解析接口：

```text
https://oauth-api.cloud.huawei.com/rest.php?nsp_fmt=JSON&nsp_svc=huawei.oauth2.user.getTokenInfo
```

至少校验：

- 返回的 `client_id` 与本应用一致；
- 令牌有效且未过期；
- `union_id` 或 `open_id` 存在；
- 返回身份与当前 AGC 项目、应用配置一致。

`union_id` 适合在同一开发者账号下跨应用识别用户；`open_id` 只在对应应用范围内稳定。静格当前只有一个应用，优先保存服务端生成的内部用户 ID，同时保存经过保护的身份映射，不把原始标识返回给业务页面。

### AGC 云函数调整

官方公告说明，自 2025 年 11 月 4 日起，新建业务存在以下限制：

- 不再支持新建 HTTP 请求触发方式；
- 不再支持新建 API 网关触发器；
- 新业务应使用 Node.js 运行环境，不能新建 Java、Python 或 Custom Runtime 函数。

因此本设计不依赖公开 `/login` HTTP 地址。客户端应使用当前 HarmonyOS 可用的 AGC 云函数 SDK 调用函数。正式编码前必须在目标 AGC 项目中验证以下能力：

- ArkTS 客户端 SDK 的函数调用 API 和依赖版本；
- 调用是否能自动附带 AGC 认证用户上下文；
- 云函数安全配置/环境变量如何保存 Client Secret；
- 云函数访问云数据库所需的服务账号、权限和区域限制。

如果 AGC 认证服务能够把 Account Kit 身份转换为可验证的 AGC 用户，并把用户上下文传给云函数，应优先使用该原生身份，减少自建会话。若目标环境不能完成这条桥接，则使用下文的应用会话基线；其余数据模型和同步流程无需改变。

## 总体架构

```mermaid
flowchart LR
  A[HarmonyOS 客户端] -->|Authorization Code| B[loginWithHuawei 云函数]
  B -->|Code + Client ID + Client Secret| C[华为账号 OAuth]
  C -->|Access Token / ID Token| B
  B -->|Access Token| D[TokenInfo]
  D -->|UnionID / OpenID| B
  B -->|创建或查询用户| E[(Cloud DB)]
  B -->|应用会话| A
  A -->|会话 + 完成记录| F[recordSudokuCompletion]
  F --> E
  A -->|会话 + 游标| G[listSudokuHistory]
  G --> E
```

## 登录流程

```mermaid
sequenceDiagram
  participant U as 用户
  participant A as 静格客户端
  participant F as loginWithHuawei
  participant H as 华为账号服务
  participant D as Cloud DB

  U->>A: 点击华为账号登录
  A->>H: Account Kit 授权
  H-->>A: 一次性 Authorization Code
  A->>F: Code + 客户端随机请求 ID
  F->>H: 使用 Client Secret 换取 Token
  H-->>F: Access/ID/Refresh Token
  F->>H: 查询并校验 TokenInfo
  H-->>F: UnionID/OpenID、client_id、有效期
  F->>D: 查询或创建内部用户
  F->>D: 创建/轮换会话记录
  F-->>A: 短期 Access Session + Refresh Session
  A->>A: 安全保存应用会话
  A-->>U: 进入游戏大厅
```

登录函数必须处理：

- Code 缺失、过期、重复使用或应用不匹配；
- 同一 Code 的并发重复请求；
- OAuth/TokenInfo 超时和非成功响应；
- 数据库写入失败时不向客户端返回成功会话；
- 日志中不记录 Code、Access Token、Refresh Token、Client Secret 或完整 UnionID/OpenID。

只有最后一步成功后，客户端才把模式设置为华为账号。取消授权或网络失败时仍可选择访客模式。

## 应用会话

若不能直接使用 AGC 认证上下文，采用以下设计：

- Access Session：随机不可预测或签名令牌，建议 15 至 60 分钟有效。
- Refresh Session：高熵随机值，建议 30 至 90 天有效；数据库只保存其哈希。
- 每次刷新轮换 Refresh Session；旧值再次出现时撤销该会话链。
- 退出账号时撤销当前应用会话，并清除客户端本地副本。
- 服务端根据会话解析内部用户 ID，业务请求体不接收 `ownerId`。
- 在 HarmonyOS 提供合适的安全存储能力时保存 Refresh Session；普通 Preferences 只保存非敏感展示状态。

是否长期保存华为账号 Refresh Token 应单独决策。当前业务只需识别用户并维护应用会话，若无需调用其他华为账号 API，可优先避免长期保存该令牌，降低凭证暴露面。

## 云函数边界

初期保持四个函数即可：

| 函数 | 职责 | 是否需要应用会话 |
| --- | --- | --- |
| `loginWithHuawei` | 换码、校验身份、映射用户、签发会话 | 否 |
| `refreshSession` | 验证并轮换刷新会话 | Refresh Session |
| `recordSudokuCompletion` | 校验输入、按当前用户幂等写入完成记录 | 是 |
| `listSudokuHistory` | 按当前用户分页返回历史和统计 | 是 |

早期不必单独增加 `getSudokuStats`。`listSudokuHistory` 可返回第一页历史和轻量聚合；数据量或查询成本增长后再拆分。

所有函数统一：

- 校验输入类型、长度和枚举值；
- 设置短超时并限制响应大小；
- 使用结构化错误码，不把上游响应正文直接返回客户端；
- 日志只包含内部请求 ID、匿名用户 ID、耗时和结果类别；
- 对登录、刷新和写入设置合理的用户/设备级频率限制。

## 数据模型

### `users`

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `id` | string | 服务端生成的内部用户 ID，主键 |
| `identityHash` | string | 对稳定 Huawei 身份做带服务端密钥的 HMAC，用于唯一查找 |
| `createdAt` | timestamp | 服务端时间 |
| `lastLoginAt` | timestamp | 服务端时间 |
| `status` | enum | `active` / `disabled` / `deleted` |

不要仅使用普通 SHA-256 哈希低熵或可枚举标识；使用服务端密钥参与的 HMAC。确需保留原始 UnionID/OpenID 时，应加密存储并限制访问，但当前业务没有这个必要。

### `sessions`

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `id` | string | 会话 ID，主键 |
| `ownerId` | string | 内部用户 ID |
| `refreshHash` | string | Refresh Session 的哈希 |
| `createdAt` | timestamp | 服务端时间 |
| `expiresAt` | timestamp | 到期时间 |
| `revokedAt` | timestamp? | 撤销时间 |
| `lastUsedAt` | timestamp | 最近刷新时间 |

索引至少包括 `refreshHash` 唯一索引和 `ownerId + expiresAt`。

### `sudokuCompletions`

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `id` | string | 服务端记录 ID |
| `ownerId` | string | 从会话推导，不接受客户端赋值 |
| `clientRecordId` | string | 客户端生成 UUID，用于幂等 |
| `difficulty` | enum | `easy` / `medium` / `hard` |
| `elapsedSeconds` | integer | 完成用时，服务端限制合理范围 |
| `mistakeCount` | integer | 可选，非负整数 |
| `puzzleFingerprint` | string | 可选，题目匿名指纹，不保存完整解答 |
| `completedAtClient` | timestamp | 可选，仅用于展示，不能作为可信审计时间 |
| `createdAt` | timestamp | 云端接收时间，服务端生成 |

唯一约束：`ownerId + clientRecordId`。查询索引至少包括：

- `ownerId + createdAt DESC`
- `ownerId + difficulty + elapsedSeconds ASC`（需要按难度最佳时间时）

初期不要维护容易失真的独立统计表。用户历史规模很小时，在服务端对当前用户记录做聚合即可。确认查询成本后，再增加 `sudokuStats` 并在同一事务中更新。

## 本地优先同步

完成游戏不能依赖网络：

1. 客户端生成 `clientRecordId` 并写入本地完成记录，状态为 `pending`。
2. 立即停止计时并展示成功庆祝。
3. 华为账号模式在后台调用 `recordSudokuCompletion`。
4. 成功后标记为 `synced`；超时或断网保持 `pending`。
5. 应用启动、网络恢复或进入历史页时重试。
6. 云端利用唯一约束对重复请求返回同一结果。

服务端可以校验值域，但无法完全证明客户端确实独立完成了题目。当前功能是个人历史而非竞技排行榜，应把数据定义为“该账号客户端上报的完成记录”。未来若加入排行榜或奖励，需要额外的题目签名、过程证明和反作弊设计。

## 访客数据合并

默认策略：访客记录只保存在本地。用户首次成功登录且本地存在访客历史时，显示一次明确选择：

- 合并到华为账号；
- 暂不合并。

合并时逐条沿用原 `clientRecordId` 上传，保证中途失败后可安全重试。不要在用户不知情时自动把本地历史关联到账号。登出后保留还是清除已同步的本地缓存，需要在隐私说明和产品设置中保持一致。

## 查询与统计

历史接口采用游标分页，不使用不断增长的 offset：

```text
listSudokuHistory({ cursor?, pageSize? })
```

- 默认每页 20 条，最大 50 条；
- 按云端 `createdAt` 倒序；
- 游标包含上一页最后一条记录的排序键，并由服务端签名或在服务端保存；
- 返回总完成数、各难度次数和各难度最佳时间时，要明确统计口径；
- 不返回身份映射、会话记录或其他用户数据。

## 安全与隐私检查

- Client Secret、HMAC 密钥和会话签名密钥使用 AGC 支持的安全配置，不作为普通环境文件提交。
- Cloud DB 默认拒绝客户端直接访问会话和身份映射表。
- 若客户端 SDK 必须直连 Cloud DB，只开放按认证 UID 严格隔离的只读范围；完成写入仍优先经过云函数。
- 所有时间、所有者和记录 ID 的最终值由服务端生成或校验。
- 对登录和刷新接口设置频率限制；对写入设置每用户合理上限。
- 提供删除云端历史和删除账号数据的能力，并明确保留期。
- 隐私声明说明处理的账号标识、完成历史、用途、保留期和删除方式。
- 日志和监控不采集题目答案、凭证或完整账号标识。

## 分阶段实施

### 阶段 0：控制台验证

- 创建正式 AGC 项目与 HarmonyOS 应用，确定数据处理区域。
- 确认 bundleName、应用 Client ID、签名 SHA-256 指纹。
- 开通 Account Kit、云函数、云数据库；确认区域内服务均可用。
- 用最小 ArkTS 样例调用一个 Node.js 云函数。
- 验证 AGC 认证服务能否直接桥接 Account Kit 用户上下文。
- 确认密钥配置、数据库服务端访问和配额告警方式。

阶段 0 未通过前，不在客户端实现“真实账号已登录”持久状态。

### 阶段 1：可信登录

- 实现 `loginWithHuawei`、`refreshSession` 和对应单元测试。
- 客户端上传 Code，云端校验成功后再保存应用会话。
- 实现会话过期、刷新、退出和失败降级。
- 对 Code 重放、错误 Client ID、过期会话和日志脱敏做集成测试。

### 阶段 2：本地历史

- 定义本地完成记录与同步状态。
- 在 `finishGame()` 先写本地再展示成功。
- 增加本地历史查询和删除能力，访客也可使用。

### 阶段 3：云同步

- 建立 `sudokuCompletions` 模型、唯一约束和查询索引。
- 实现写入和分页查询函数。
- 增加离线重试、重复提交和越权测试。
- 实现访客历史合并确认。

### 阶段 4：上线治理

- 补充隐私声明、数据删除、监控告警和费用提醒。
- 在签名真机验证登录、刷新、断网、跨设备和退出流程。
- 根据真实查询量决定是否增加聚合统计表。

## 实施前待确认

以下问题不影响当前架构选择，但会影响具体配置：

1. AGC 项目和 HarmonyOS 应用是否已创建，使用哪个数据处理区域？
2. 访客历史登录后默认提示合并，还是只在历史页提供手动合并？
3. 云端历史保留多久，用户是否可以删除单条记录和全部记录？
4. 是否保存 `mistakeCount` 和题目指纹，还是只保存难度、用时、完成时间？
5. 产品是否计划增加公开排行榜或奖励？如果有，当前“可信客户端上报”模型不够。

## 官方参考

- [AGC Serverless 服务概述](https://developer.huawei.com/consumer/cn/doc/AppGallery-connect-Guides/agc-serverless-overview-0000001509965245)
- [云函数运行环境与触发器调整公告](https://developer.huawei.com/consumer/cn/doc/AppGallery-connect-Guides/agc-cloud-function-adjust-runtime-and-trigger-0000002459639050)
- [云函数计费说明](https://developer.huawei.com/consumer/cn/doc/AppGallery-connect-Guides/agc-cloud-function-price-0000001211271102)
- [云函数使用限制](https://developer.huawei.com/consumer/cn/doc/AppGallery-connect-Guides/agc-cloud-function-restriction-0000001058641770)
- [服务端通过 Authorization Code 获取用户 Token](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/account-api-get-token-info)
- [服务端解析 Access Token](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/account-api-get-token-info)

> 注意：AGC 控制台、SDK 和文档会演进。开始编码时应以目标项目控制台可创建的资源和当期官方 SDK 文档为准，尤其不要按旧教程新建 HTTP/API 网关触发器。
