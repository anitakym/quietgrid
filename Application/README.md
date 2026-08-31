# 静格

静格是一款面向 HarmonyOS NEXT 的极简益智游戏应用。目前包含完整数独游戏，支持简单、中等、复杂三档难度。

## 功能

- 华为账号授权入口，或免登录直接体验
- 随机生成唯一解数独题目
- 计时、输入校验、错误反馈和关联区域高亮
- 完成动画与退出未完成游戏确认
- 全局竖屏与极简黑白视觉风格

## 工程结构

```text
entry/src/main/ets/
  entryability/EntryAbility.ets  # 启动与会话恢复
  model/SudokuEngine.ets         # 数独生成和校验
  model/UserSession.ets          # 本地进入方式
  pages/Login.ets                # 华为账号/免登录入口
  pages/Index.ets                # 游戏大厅
  pages/SudokuStart.ets          # 难度选择
  pages/SudokuGame.ets           # 数独游戏
```

## 开发环境

- DevEco Studio 与 HarmonyOS SDK 6.1.1(24)
- Node.js 20
- Phone 设备

安装依赖：

```zsh
/Applications/DevEco-Studio.app/Contents/tools/ohpm/bin/ohpm install
```

构建 debug HAP：

```zsh
export DEVECO_SDK_HOME=/Applications/DevEco-Studio.app/Contents/sdk
export PATH=/Applications/DevEco-Studio.app/Contents/tools/hvigor/bin:$PATH
hvigorw assembleHap --mode module \
  -p product=default -p module=entry@default -p buildMode=debug --no-daemon
```

## 华为账号服务

项目使用 Account Kit 的标准华为账号登录按钮，而非游戏类应用不可用的手机号一键登录。

当前代码只检查客户端返回的 Authorization Code，并在本地记录进入方式，尚未交换 Code、取得 UnionID/OpenID 或建立云端账号会话。未完成云端接入时，仍可通过“免登录体验”使用全部数独功能。

首次运行前需在 AGC 创建应用并配置签名指纹和 Client ID。客户端配置见 [docs/account-kit-setup.md](docs/account-kit-setup.md)，目标 Serverless 登录和数独历史架构见 [docs/serverless-account-and-history.md](docs/serverless-account-and-history.md)。

工程审查问题及逐项验收状态见 [docs/engineering-review.md](docs/engineering-review.md)。

## 发布前检查

- 将 `AppScope/app.json5` 中的 `bundleName` 改为新 AGC 应用包名。
- 在 DevEco Studio 中配置与 AGC 指纹一致的本地签名。
- 不要将证书、密钥库、Client Secret 或本机绝对路径提交到仓库。
- 上线账号历史前，完成云端 Authorization Code 交换、应用会话、越权测试和数据删除流程。

## 许可

见 [LICENSE](LICENSE)。