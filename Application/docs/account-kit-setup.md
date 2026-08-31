# 华为账号服务接入

## 方案说明

本项目使用 Account Kit 的标准“华为账号登录”能力：

```typescript
loginType: loginComponentManager.LoginType.ID
```

华为官方当前不向游戏类应用开放“华为账号一键登录（获取手机号和 UnionID/OpenID）”，因此不要将登录类型改为 `QUICK_LOGIN`，也不要申请或读取手机号。

Account Kit 按钮返回的是一次性 Authorization Code。客户端不能直接从该 Code 得到可信的 UnionID/OpenID，它也不能替代应用会话。UnionID/OpenID 必须由受信任的云端换码并校验后取得。

## AGC 配置

1. 在 AppGallery Connect 创建 HarmonyOS 应用。
2. 将 [AppScope/app.json5](../AppScope/app.json5) 的 `bundleName` 改为 AGC 中的应用包名。
3. 在 DevEco Studio 中生成或选择签名证书。
4. 将证书 SHA-256 指纹配置到 AGC。指纹不一致时 Account Kit 会返回 `1001500001`。
5. 在 AGC 的“常规 > 应用”中查看应用 Client ID 和 APP ID。
6. 如果 Client ID 与 APP ID 不同，在 [entry/src/main/module.json5](../entry/src/main/module.json5) 的 `metadata` 中添加：

```json5
{
  "name": "client_id",
  "value": "AGC 中的应用 Client ID"
}
```

必须使用应用 Client ID，不要使用项目 Client ID。该登录场景无需申请手机号或账号扩展权限。

## 当前实现边界

官方按钮成功返回 Authorization Code 后，当前代码只检查其是否存在，然后在本地记录“华为账号”进入方式。它不会把 Code 发送到云端，不会取得 UnionID/OpenID，也没有建立经过验证的账号会话。

因此当前界面中的“华为账号”仅表示用户完成过一次客户端授权，不能用于绑定云端数独历史。数独本身仍是离线功能，访客与该模式的功能一致。

## 正式用户体系

本项目选择 AGC Serverless，不维护常驻应用服务器：

1. 客户端通过当前 AGC HarmonyOS SDK 调用 Node.js 云函数并提交一次性 Authorization Code。
2. 云函数使用应用 Client ID、Client Secret 和 Code 向华为账号服务换取 Token。
3. 云函数调用 TokenInfo，校验 `client_id`、有效期和账号身份，取得 UnionID/OpenID。
4. 云函数将稳定身份映射为“静格”内部用户，并返回应用自己的短期会话。
5. 客户端只保存应用会话；历史写入和查询由云函数从会话推导用户，不接受客户端传入任意 `ownerId`。

Authorization Code 有效期为五分钟且只能使用一次，收到后应立即提交云端。Client Secret、华为账号 Token 和应用会话密钥绝不能写入 ArkTS 客户端或提交到 Git 仓库。

AGC 自 2025 年 11 月 4 日起不再允许新建 HTTP/API 网关触发器，新业务应使用 Node.js 云函数。不要按旧教程创建公开登录 URL。完整架构、会话、数据模型与实施顺序见 [Serverless 账号与数独历史](serverless-account-and-history.md)。

正式编码前还需在目标 AGC 项目中验证：Account Kit 与 AGC 认证服务能否直接桥接用户上下文，以及 ArkTS 云函数 SDK、云端安全配置和 Cloud DB 服务端权限的当期 API。若原生身份上下文可用，应优先使用；否则按设计文档签发应用会话。

## 真机验证

- 设备已登录华为账号。
- 安装包签名与 AGC 指纹完全一致。
- 应用 Client ID 配置正确。
- 点击“华为账号登录”后，Code 由云函数成功交换和验证，客户端才进入账号模式。
- Code 过期、重复提交或 `client_id` 不匹配时拒绝登录。
- 会话过期时能够刷新或回到登录页；退出后旧会话不能继续访问历史。
- 取消授权、断网或账号服务异常时显示友好提示，不向用户展示原始错误码。
- “免登录体验”在无网络和未登录华为账号时均可进入数独。
- 一个账号只能读取自己的历史，客户端伪造 `ownerId` 不会越权。

官方文档：

- [Account Kit 指南](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/account-kit-guide)
- [使用“华为账号登录”按钮登录](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/account-unionid-login-button)
- [配置 Client ID](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/account-client-id)
- [AGC Serverless 服务概述](https://developer.huawei.com/consumer/cn/doc/AppGallery-connect-Guides/agc-serverless-overview-0000001509965245)
- [云函数运行环境与触发器调整公告](https://developer.huawei.com/consumer/cn/doc/AppGallery-connect-Guides/agc-cloud-function-adjust-runtime-and-trigger-0000002459639050)