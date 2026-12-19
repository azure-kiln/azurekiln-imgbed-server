# 分工（4 个 pi 同一工作树，按文件归属避免冲突）

| pi | 名称 | 负责文件（只改这些） |
|----|------|------|
| p2 | img-shell | `web/src/components/DashboardView.vue`、`web/tailwind.config.js`、`web/src/style.css`、新建 `web/src/components/layout/*` |
| p3 | img-views | `web/src/components/UploadView.vue`、`GalleryView.vue`、`SettingsView.vue`、`AuthView.vue` |
| p4 | img-tokens | `server/**`（新表 `user_api_tokens` + `server/migrate-aimg-tokens.sql`、`routes/tokens.js`、`middleware/auth.js` 支持 API token、`server/test/*`）、新建 `web/src/components/TokensView.vue` |
| p5 | img-review | `web/tests/**`、`.trellis/spec/**`；最后做全量代码检查 |

## 接口约定
- 视图切换：DashboardView 的导航项 key：`upload` / `gallery` / `tokens` / `settings`。img-shell 负责把 `TokensView.vue` 接入导航（图标 `key`，标签“令牌管理”）；在 img-tokens 提交前可先用占位 import 判断文件存在后再接入。
- 页面标题只由各视图自己渲染一次（`h2`，`text-2xl font-bold`），顶栏不渲染页面标题，只放：菜单/折叠按钮、搜索、右上角头像下拉（用户名、角色、退出登录）。
- 令牌 API：`GET /api/tokens`、`POST /api/tokens {name}` → 返回一次性明文 `token`、`PUT /api/tokens/:id {status}`、`DELETE /api/tokens/:id`。数据库只存 sha256 哈希 + 前缀用于展示。

## 规则
- 只 `git add` 自己负责的文件，不用 `git add .`；改完一块立即提交，Conventional Commits；遇到 `index.lock` 等几秒重试。
- 构建验证：`cd web && npx vite build --outDir ../.tmp-build-<名字> --emptyOutDir`，验证后删除该目录。不要动 `web/dist`。
- 不 push、不 amend、不 force。
- img-review：等其余三人提交后，跑 build + `server npm test` + `web npm test`，按 PRD 验收逐条检查（圆角 grep、重复标题、重复按钮、侧边栏动画、右上角头像菜单），发现问题直接修复（可跨文件，此时其他人已完成）并提交，最后更新 `.trellis/spec/frontend` 记录圆角/布局约定。
