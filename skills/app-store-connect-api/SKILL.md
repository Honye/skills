---
name: app-store-connect-api
description: 通过 App Store Connect API 管理 App（TestFlight 构建与测试组、版本与元数据、提交审核、用户评论、销售报告等），并安全管理一个或多个 Apple 开发者组织的 API Key（AuthKey_*.p8、Key ID、Issuer ID、Team ID），在项目目录中按 Xcode 工程的 DEVELOPMENT_TEAM 自动选择组织。只要用户想查询或修改 App Store Connect 里的任何内容、配置或轮换 App Store Connect API Key、提到 AuthKey .p8 / Issuer ID / asc-api / asc-token / asc-profile、加入了多个开发者团队，或说出"看下最新的 TestFlight 构建""把构建加到测试组""提交审核""最近的用户评论""更新一下更新说明"这类话，就使用本技能——即使用户没有明确说"API"。Use for any App Store Connect API task or multi-team API key setup.
---

# App Store Connect API（多组织）

一套小工具，让 Agent 用 App Store Connect API 管理 App，同时安全地管理多个开发者组织的凭证：

| 命令 | 作用 |
|---|---|
| `asc-api <profile\|auto> <METHOD> <path> [curl 参数]` | 调 API（已带鉴权、`--globoff`） |
| `asc-token <profile\|auto>` | 输出 20 分钟有效的 JWT |
| `asc-profile [--explain] [--check]` | 判断当前项目属于哪个组织 |
| `asc-setup init\|add\|list\|doctor` | 初始化、添加 profile、列出、体检 |

凭证布局（`ASC_HOME`，默认 `~/.appstoreconnect`）：

```
~/.appstoreconnect/            700
├── private_keys/AuthKey_<KEYID>.p8   600   私钥，机密
├── profiles/<name>.json              600   key_id / issuer_id / team_id，非机密
└── bin/                                    脚本，链接到 ~/.local/bin
```

profile 名由用户自己定（如公司简称），每个组织一个。

## 1. 先确认是否已安装

运行 `command -v asc-api && asc-setup list`。

- 找不到命令 → 走「首次安装」。
- 已有 profile → 直接跳到「选择组织」。

## 2. 首次安装

1. 安装脚本（只会写 `~/.appstoreconnect` 和 `~/.local/bin`；已有的 profile 和私钥不会被改动）：
   ```bash
   bash <本技能目录>/scripts/install.sh --claude-deny
   ```
   `--claude-deny` 会备份并修改 `~/.claude/settings.json`，禁止 Claude 读写私钥目录。改用户配置前先说明并征得同意；用户不想要就去掉这个参数。
   依赖只有 `python3`、`openssl`、`curl`，macOS 自带。

2. 请用户在每个组织里创建 API Key。这一步需要账号权限，Agent 无法代办：
   - App Store Connect →「用户和访问」→「集成」→「App Store Connect API」→「团队密钥」。首次使用需要账户持有人先申请开通。
   - 角色按需选最小权限。给 Agent 用一般选 **App Manager**；只读场景选 Developer / Sales 等。不要用 Admin，除非要管理用户。
   - 记下页面顶部的 **Issuer ID** 和这把 key 的 **Key ID**，下载 `AuthKey_<KEYID>.p8`。私钥只能下载一次。
   - **Team ID**（10 位）在 developer.apple.com →「Membership details」里，或者就是 Xcode 工程里的 `DEVELOPMENT_TEAM`。

3. 添加 profile（每个组织一次）：
   ```bash
   asc-setup add acme --p8 ~/Downloads/AuthKey_ABC123DEFG.p8 \
     --issuer-id 69a6de7x-xxxx-xxxx-xxxx-xxxxxxxxxxxx --team-id ABCDE12345
   ```
   - 私钥会被复制进 `private_keys/` 并设为 600。之后可以提醒用户删掉 Downloads 里的原件。
   - 一个组织对应多个 Team ID 时，重复写 `--team-id`。
   - 个人密钥（Individual Key）用 `--individual`，不需要 `--issuer-id`。

4. 体检：`asc-setup doctor`。它会检查权限，并逐个 profile 调一次只读接口。

**协助配置时**：只向用户要文件路径和 ID。不要让用户把 .p8 内容粘贴进对话，因为对话内容会进入日志和上下文。Issuer ID、Key ID、Team ID 不是机密，可以直接说。

## 3. 选择组织

在项目目录里优先用 `auto`，`asc-profile` 会按下面的顺序判断：

1. 环境变量 `ASC_PROFILE`
2. 从当前目录往上找到的最近一个 `.asc-profile` 文件（内容就是 profile 名）
3. 往上找到的第一个含 Xcode 工程的目录：取 `*.xcodeproj` / `*.xcconfig` 里的 `DEVELOPMENT_TEAM`，和各 profile 的 `team_id` 比对。会扫描 3 层子目录，所以 Flutter / RN / uni-app 的 `ios/` 也能识别。

它**从不猜测**。找不到、有歧义（多个项目用了不同 team）、或 team 没有对应 profile 时，都会报错退出。遇到报错时：

- **不要自己挑一个组织继续**。用错组织轻则查不到数据，重则把写操作做到同名或相似的 App 上。
- 把报错原因告诉用户，问清楚该用哪个组织。然后建议在项目根目录写 `.asc-profile`，让以后都能自动识别：`echo acme > .asc-profile`。这个文件不含机密，可以提交到仓库。
- 不在项目目录、或用户明确点名了组织时，直接传 profile 名。

做写操作前，可以先跑一次 `asc-profile --check`。它会用工程里的 bundle ID 去该组织核对，确认 App 确实存在。

## 4. 调用 API

```bash
asc-api auto GET '/v1/apps?fields[apps]=name,bundleId&limit=200' | jq '.data[] | {id, name: .attributes.name, bundleId: .attributes.bundleId}'
```

- 路径用单引号包住（里面有 `?`、`&`、`[]`）。
- 几乎所有操作都要先拿到资源 ID。先 `GET` 按 bundleId 找到 App 的 `id`，再往下查。
- 写操作把 JSON 写进临时文件，再用 `-d @body.json` 传入，比在命令行里转义可靠。
- 分页：响应里的 `links.next` 是完整 URL，可以直接作为 `<path>` 传给 `asc-api`。
- 用 `fields[...]` 和 `limit` 只取需要的字段，避免把大段 JSON 灌进上下文。用 `jq` 筛选后再展示给用户。
- 常用端点、请求体示例、提交审核的完整流程见 `references/api-cheatsheet.md`。不确定端点或字段时先看这个文件。仍不确定的，以 Apple 官方文档 https://developer.apple.com/documentation/appstoreconnectapi 为准，不要凭印象编造字段名。

## 5. 安全边界

- **不要读取、打印、复制私钥文件**，也不要把它放进项目目录或 git。签名统一交给 `asc-token` 完成。JWT 也不要写进文件或代码；需要时现取，有效期很短。
- **以下操作执行前，先向用户确认**：提交审核、取消审核、发布版本、调整分阶段发布、修改价格或销售范围、删除任何资源、移除测试员或测试组、修改用户与权限。这些操作要么对外可见，要么难以撤回。确认时说清楚组织、App、版本和具体操作。
- 查询类操作（列 App、构建、评论、报告）可以直接执行。

## 6. 故障排查

| 现象 | 常见原因 |
|---|---|
| `401 NOT_AUTHORIZED` | Issuer ID 和 key 不属于同一组织；key 已被吊销；个人密钥却没加 `--individual`（或反过来）；本机时间偏差太大 |
| `403 FORBIDDEN` | key 的角色权限不够；或者该 key 被限定了 App 访问范围 |
| `404` / 结果为空 | 用错了组织（先跑 `asc-profile --explain`）；ID 写错 |
| `409 ENTITY_ERROR` | 请求体字段不合法，或者当前状态不允许这个操作。看 `errors[].detail` |
| `asc-profile: ... matches no profile` | 工程里的 Team ID 没有写进任何 profile。补到 profile 的 `team_id` 里，或者写 `.asc-profile` |
| `asc-profile: ... several Xcode projects` | 在一个装了多个项目的父目录里运行了。进入具体项目再运行 |
| 找不到 `asc-api` | `~/.local/bin` 不在 PATH 里 |
