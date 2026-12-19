#!/usr/bin/env bash
# One-shot dispatch of the four pi agents for this task.
B='Active task: .trellis/tasks/10-18-imgbed-newapi-ui 。你是本仓库 D:/MyNewWebProjects/azurekiln-imgbed 的实现者之一，直接动手实现，不要再派子代理。先读该任务目录下 prd.md 和 implement.md（含分工表、接口约定、提交规则），参考 D:/My2KProjects/new-api/web/src/components/layout 和 D:/My2KProjects/codebuddy2api-ui_template 的布局。只改分工表里属于你的文件；每完成一块立即 git add 自己的文件并 git commit（Conventional Commits）。你的名字是'

herdr agent prompt img-shell "$B img-shell。任务：重做 DashboardView 外壳——New API 式可折叠侧边栏（桌面端展开/收起图标栏带 width 过渡动画，移动端抽屉滑入滑出）、移除侧边栏“新建资产”按钮和底部用户卡片、顶栏只保留折叠按钮+搜索+右上角头像下拉（用户名/角色/退出登录）、无页脚、无顶栏重复标题；导航加入“令牌管理”(key=tokens，组件 web/src/components/TokensView.vue 由 img-tokens 编写，若尚未存在先建最小占位再由对方覆盖)；tailwind 圆角改为 0.5rem 档（DEFAULT 0.375rem, lg/xl/2xl 都收敛到 0.5rem）。" | tail -c 150; echo

herdr agent prompt img-views "$B img-views。任务：重整 UploadView/GalleryView/SettingsView/AuthView——按 New API 风格收紧卡片（圆角不超过 0.5rem，去掉 rounded-xl 等大弧度）、每页只保留一个 h2 页面标题（删掉重复的小标签/大标题/重复说明）、卡片去掉多余的上下分割线、不要重复按钮，色调保持现有 tailwind token。所有原有功能（上传、图库搜索/删除/描述/备份、存储节点、挂载点、登录注册）逻辑不得改坏，保留现有 id/aria-label 以免测试失效。" | tail -c 150; echo

herdr agent prompt img-tokens "$B img-tokens。任务：多 API 令牌。server：新增表 user_api_tokens(id, user_id, name, token_hash sha256, token_prefix, status, last_used_at, created_at)，写入 database.sql 并新建 migrate-api-tokens.sql；新增 routes/tokens.js（GET/POST/PUT/DELETE /api/tokens，只能操作自己的令牌，创建时只返回一次明文）并在 app.js 挂载；middleware/auth.js 在 JWT 校验失败时按 sha256 查 user_api_tokens(status=1) 认证并更新 last_used_at，令牌认证不得调用 /api/tokens 管理接口；补 server/test（node --test）。web：编写 web/src/components/TokensView.vue（列表、创建并显示一次性明文可复制、启用/停用、删除），圆角 0.5rem、单一 h2 标题。DashboardView 接入由 img-shell 负责，你不要改它。" | tail -c 150; echo

herdr agent prompt img-review "$B img-review。任务：先阅读现有 web/tests 和 PRD；等 img-shell、img-views、img-tokens 都提交完成（git log 观察，或 herdr agent list 看它们变 idle）。之后做全量检查：vite build（临时 outDir，用完删除）、cd server && npm test、cd web && npm test，按 prd 验收逐条核对（grep 大圆角、重复标题/按钮、侧边栏动画、右上角头像菜单、令牌页、旧功能不回归），发现问题直接修复并提交；最后更新 .trellis/spec/frontend 记录 0.5rem 圆角和布局约定并提交。" | tail -c 150; echo
