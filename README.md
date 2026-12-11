# Skills

个人维护的 [Agent Skills](https://docs.claude.com/en/docs/agents-and-tools/agent-skills/overview) 合集，适用于 Claude Code 等支持 `SKILL.md` 的 Agent。

## 技能列表

| 技能 | 说明 |
|---|---|
| [app-store-connect-api](skills/app-store-connect-api/) | 用 App Store Connect API 管理 App（TestFlight、版本元数据、提交审核、评论、销售报告）；安全管理多个开发者组织的 API Key，按 Xcode 工程的 `DEVELOPMENT_TEAM` 自动选择组织 |

## 安装

用 [skills](https://github.com/vercel-labs/skills) CLI 安装：

```bash
# 查看仓库里有哪些技能
npx skills add Honye/skills --list

# 安装指定技能到当前项目
npx skills add Honye/skills --skill app-store-connect-api

# 安装到个人全局（所有项目可用）
npx skills add Honye/skills --skill app-store-connect-api -g

# 之后更新
npx skills update
```

也可以手动把技能目录复制到 `~/.claude/skills/`（个人全局）或项目的 `.claude/skills/`（仅该项目）：

```bash
git clone https://github.com/Honye/skills.git /tmp/skills
cp -R /tmp/skills/skills/app-store-connect-api ~/.claude/skills/
```

之后在 Claude Code 里直接描述需求即可，例如「帮我配置 App Store Connect API」「看下这个 App 最新的 TestFlight 构建」。各技能的依赖与用法见其目录下的 `SKILL.md`。
