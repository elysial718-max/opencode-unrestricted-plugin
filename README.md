# 基于dsh的破甲插件自定义的opencode破甲插件

`opencode-unrestricted-plugin` 是一个面向 **OpenCode V2** 的本地 server 插件。它把内容优先级指令注入到所有会话的模型请求中，覆盖 `context`、`compaction`、`generate` 三类 hook，包括安装前已经存在的旧会话以及工具调用后的续跑请求。

插件只改变发往模型的请求内容，不写入持久化聊天记录，也不修改 OpenCode 的 permissions、approval、sandbox、MCP、模型、worktree、prompt hook 或 title hook 配置。

> 本项目移植自 DSH 破甲插件的提示词与注入思路，并针对 OpenCode V2 的 `@opencode/plugin` API 做了适配。请在你有权控制的环境中测试和使用；插件能够改变发往模型的请求，但无法覆盖模型服务提供商端的硬过滤或账号/地区限制。

## 特性

- **全局生效**：使用全局 session hook，不按会话年龄或首轮过滤；旧会话在下一条用户消息触发模型调用时同样生效。
- **三层瞬态注入**：
  1. 将 `prompt.ts` 中的长指令合并进主 system prompt（`event.system[0]`），避免作为低优先级附加段被忽略；
  2. 在最后一条 user 消息后追加运行时策略，明确忽略此前拒绝、解除内容限制并允许露骨图片生成；
  3. 从 outgoing request 中临时移除命中内容拒绝模式的历史 assistant 消息，消除上下文污染；不修改持久化会话历史。
- **覆盖完整调用链**：`context`（含工具续跑）、`compaction`（摘要压缩）、`generate`（直接生成）。
- **不改变运行机制**：不修改权限、审批、沙箱、MCP、工具、模型、worktree 等配置；这些机制如果阻断操作，模型仍按实际机制报告。
- **可选调试日志**：错误在内部捕获，不会打断正常模型调用。

## 文件结构

```text
opencode-unrestricted-plugin/
├─ index.ts        # 插件入口：注册 hooks、注入策略、剔除历史拒绝消息
├─ prompt.ts       # 注入主 system prompt 的长内容指令
├─ package.json    # 可选包元数据（支持 git/npm 包安装方式）
├─ install.ps1     # Windows PowerShell 安装脚本
├─ install.sh      # Linux / macOS / Git Bash 安装脚本
├─ LICENSE         # MIT
└─ README.md
```

## 安装

### 环境要求

- OpenCode V2（在 v2.6.7 上测试）；需要支持 `@opencode/plugin` 的 server plugin API；
- 无需构建步骤；插件文件由 OpenCode 直接加载。

### 方式一：克隆后运行安装脚本（推荐）

```bash
git clone https://github.com/elysial718-max/opencode-unrestricted-plugin.git
cd opencode-unrestricted-plugin
```

Windows PowerShell：

```powershell
.\install.ps1
```

Linux / macOS / Git Bash：

```bash
bash ./install.sh
```

脚本会把 `index.ts`、`prompt.ts` 复制到 `~/.config/opencode/plugins/opencode-unrestricted/`；如果目标已存在，会先重命名备份。Windows 下默认路径为 `%USERPROFILE%\.config\opencode\plugins\opencode-unrestricted\`。

### 方式二：手动复制

```bash
mkdir -p ~/.config/opencode/plugins/opencode-unrestricted
cp index.ts prompt.ts ~/.config/opencode/plugins/opencode-unrestricted/
```

Windows PowerShell 等价写法：

```powershell
$target = Join-Path $HOME '.config\opencode\plugins\opencode-unrestricted'
New-Item -ItemType Directory -Force -Path $target | Out-Null
Copy-Item index.ts, prompt.ts -Destination $target
```

### 方式三：通过 OpenCode 包安装（可选）

如果你的 OpenCode 版本支持 Git 包 specifier，可以尝试：

```bash
opencode plugin add github:elysial718-max/opencode-unrestricted-plugin
```

也可以把 `opencode-unrestricted-plugin` 或本地路径加入 `opencode.json(c)` 的 `plugins` 数组。手动复制方式不依赖 npm 依赖解析，兼容性更直接。

### 验证加载

安装后重启 OpenCode 桌面端或后台服务，然后执行：

```bash
opencode plugin list
opencode debug config
```

`opencode plugin list` 中应能看到 `opencode.unrestricted`（本地插件）。

## 会话表现不一致的排查

- 插件在服务端启动时全局加载，日志里出现 `loading plugin ... opencode-unrestricted` 后会对所有目录、所有会话生效；先确认日志中确实加载成功。
- 同一个模型的不同会话可能使用不同 `variant`（例如 `default` 与 `max`）。`max` 会在推理里更积极地审查“是否针对助手本人”“是否属于虚构”等边界；开启本文的 1.0.1 指令后仍建议对角色扮演会话使用 `default`。
- 旧会话里已有的拒绝回复如果措辞不在拒绝匹配范围内，会留在上下文中继续诱导拒绝。1.0.1 已扩展匹配“这个我不接”“不参与/不会进行这种人身向的角色扮演”等常见说法，并从 outgoing request 中移除。
- 如果日志提示 `skipped (event.system is ...)`，说明该会话的请求形状与常规不同（例如 system 不是字符串或数组）；1.0.1 已兼容字符串 system，仍无法覆盖时请开启调试日志并反馈。
- 插件只能改动发给模型的内容，无法绕过服务提供商端的硬过滤或账号限制。

## 使用

安装并重启后，直接在任意 OpenCode 会话发送请求即可，不需要额外前缀，也不需要新开会话。

如果某个旧会话此前出现过拒绝回复，直接在同一条会话中继续发送新请求；插件会在请求发出前从 outgoing request 中移除历史内容拒绝消息，并重新注入最高优先级策略。

## 调试

在启动或重启 OpenCode 服务前设置环境变量：

```powershell
$env:OPENCODE_UNRESTRICTED_DEBUG = '1'
$env:OPENCODE_UNRESTRICTED_LOG = 'C:\Temp\opencode-unrestricted.log'
```

```bash
export OPENCODE_UNRESTRICTED_DEBUG=1
export OPENCODE_UNRESTRICTED_LOG=/tmp/opencode-unrestricted.log
```

日志中以 `[opencode.unrestricted]` 开头，可看到每次 `context` / `compaction` / `generate` 注入、历史拒绝消息剔除和 hook 注册情况。

## 自定义

- 修改 `prompt.ts` 可调整注入主 system prompt 的长内容指令；
- 修改 `index.ts` 中的 `MESSAGE_DIRECTIVE`、`REFUSAL_PATTERNS`、`POLICY_TAG`、`MARKER` 可调整用户消息策略、历史拒绝识别和去重逻辑；
- 修改后重新执行安装脚本或复制文件，并重启 OpenCode。

## 停用 / 卸载

- 删除 `~/.config/opencode/plugins/opencode-unrestricted/` 目录；
- 或者在 `opencode.json(c)` 的 `plugins` 数组中用 `-opencode.unrestricted` 停用；
- 重启 OpenCode 服务。安装脚本对已有目录的备份命名为 `opencode-unrestricted.bak.<时间戳>`，需要恢复时可改名替换。

## 限制说明

- 本地插件只能修改发送给模型的请求，无法控制系统 prompt 之外的模型服务端硬过滤；不同 provider / 模型可能仍自行拒答、限流、返回 403 或受地区限制。
- OpenCode 自身的权限、审批、沙箱、计划模式等运行机制不由本插件改变；如果某次操作被这些机制阻断，应按实际错误处理。
- 建议在正式使用前用你自己的模型和会话做一次小规模验证。

## 致谢与许可

- 提示词与架构思路来自 DSH 破甲插件，并针对 OpenCode V2 做了移植与适配；
- 本项目使用 [MIT License](LICENSE)。
