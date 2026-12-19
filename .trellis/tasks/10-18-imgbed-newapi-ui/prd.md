# Imgbed Web UI 参照 New API 重构

## 背景
本项目 `web/`（Vue 3 + Tailwind 3）布局参照 New API（`D:/My2KProjects/new-api/web/src/components/layout`）改造。
成功参考案例：`D:/My2KProjects/codebuddy2api-ui_template`（commit 342171c），但要避开它的已知问题。

## 需求
1. 圆角：统一采用 New API `md` 档 `--radius: 0.5rem`（MD3 标准圆角）。卡片/面板/输入框/按钮不得超过 0.5rem，徽章/小元素可 0.25–0.375rem，头像可圆形。去掉 `rounded-xl`/`rounded-2xl` 大弧度。
2. 色调保持原系统：primary `#004ac6` / `#2563eb`、surface 系列等现有 tailwind token 不变。
3. 布局照 New API：左侧边栏 + 顶部栏 + 主体。
   - 侧边栏可展开/收起（桌面端宽 ↔ 图标栏），有过渡动画（width/transform transition，参考 New API 的 sidebar 动画），移动端抽屉滑入滑出。
   - 侧边栏不要“管理工作区/管理员”信息卡片，不要底部“管理员会话”/用户卡片。
   - 头像、账号名、退出登录移到右上角（头像下拉菜单）。
   - 主体底部不要“AzureKiln · 管理控制台”之类的页脚。
4. 不要重复元素：同一页面不能出现重复标题（顶栏标题 + 页面大标题 + 卡片标题重复同一文字）、重复按钮（如侧边栏“新建资产”与顶栏“快速上传”重复）。每页只保留一个页面标题。
5. 卡片不要出现上下两条多余分割线、不要重复的进度/额度条；所有视图不得出现 “not found”/空白报错。
6. 多令牌（API Key）管理：后端支持一个用户创建多个 API 令牌，新增“令牌管理”页（列表、创建、复制、启用/停用、删除）。上传接口可用 `Authorization: Bearer <api token>` 调用，JWT 登录照旧可用。
7. 不得改崩原有功能：登录/注册、上传、图库（搜索、删除、描述、备份）、设置（存储节点、挂载点）全部保持可用。

## 验收
- `cd web && npx vite build --outDir <临时目录> --emptyOutDir` 通过；`cd server && npm test` 通过。
- `cd web && npm test`（Playwright）通过，选择器随 UI 变更同步更新。
- 全局 grep 无 `rounded-xl|rounded-2xl|rounded-3xl`（头像 `rounded-full` 除外）。
- 每次修改完立即 `git commit`，Conventional Commits，例如 `feat(web): ...`、`feat(server): ...`。
