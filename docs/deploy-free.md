# 免费部署指南：Render + Cloudflare Workers

> 目标：用免费额度让 HeiQiaoBa Status 公开可访问，并把链接挂到个人博客项目页。
> 本项目是 **Node.js 服务 + SQLite 单文件数据库**，不是前后端分离的 SPA，因此**不能用博客那套 Workers 静态托管**，直接用 Render Web Service 即可。

## 架构

```
访客浏览器 ──https──> Render Web Service (heiqiaoba-status.onrender.com)
                        └─ Docker 镜像（本仓库 Dockerfile 构建）
                           └─ SQLite 数据库（持久化磁盘 /app/data）
```

Render 免费层会休眠，首次访问有 30~50 秒冷启动，属正常。

## 第 1 步：Render 部署（Web Service）

1. Render Dashboard → New → **Web Service** → 连接 GitHub 仓库 `Heiqiaoba/heiqiaoba-status`
2. 设置：
   - **Name**：`heiqiaoba-status`
   - **Runtime**：`Docker`
   - **Dockerfile Path**：`docker/dockerfile`
   - **Docker Build Context**：`./`（仓库根目录）
   - **Docker Build Target**：`release`
   - **Plan**：Free
3. 环境变量（Environment）：

```env
NODE_ENV=production
PORT=3001
HOST=0.0.0.0
TZ=Asia/Shanghai
UPTIME_KUMA_AUTH_SECRET=<用 openssl rand -base64 32 生成>
# 首次启动管理员（可选，数据库已有用户后自动忽略）
# UK_INITIAL_ADMIN_USERNAME=admin
# UK_INITIAL_ADMIN_PASSWORD=<强密码>
```

4. **持久化磁盘**：Render 免费层不提供持久卷，SQLite 数据会在重启后丢失。
   - 方案 A（推荐）：升级到 Render Starter（$7/月）并挂载 Disk 到 `/app/data`。
   - 方案 B（免费）：接受重启后重新初始化（监控项/状态页配置会丢）。
   - 方案 C（免费）：改用外部 Postgres —— 首次进入 Web 的 Setup Database 页面选 Postgres 填 Neon 连接串，但每次重启后需重新选择（除非用 `UPTIME_KUMA_DB_*` 环境变量固定，见 `.env.example`）。
5. 部署完成后得到地址：`https://heiqiaoba-status.onrender.com`，首次访问进入初始化引导页，创建管理员账号。

> ⚠️ 不要用官方镜像 `louislam/uptime-kuma:2`，那是**原版**、不含本项目改造。必须让 Render 从本仓库 Dockerfile 构建。

## 第 2 步：Cloudflare Workers（可选，仅用于自定义域名/同源）

Render 地址可直接使用，无需 Worker。若要绑定自己的域名或同源代理：

1. Cloudflare Dashboard → Workers & Pages → Create Worker → 新建 worker `heiqiaoba-status`
2. 用 `wrangler` 配置路由，把请求代理到 Render 地址：
   ```toml
   # wrangler.toml
   name = "heiqiaoba-status"
   compatibility_date = "2026-12-07"
   [vars]
   BACKEND_URL = "https://heiqiaoba-status.onrender.com"
   ```
   Worker 代码把请求 `fetch(BACKEND_URL + path)` 转发即可（可参考个人博客 `src/index.ts` 的代理写法）。
3. 在 Cloudflare 给该 Worker 绑定自定义域名。

## 第 3 步：博客挂链接（已完成）

博客项目页 `Projects.tsx` 已加入状态页外链卡片，中英文案已补，代码已推送到
`Heiqiaoba/HeiQiaoBa-personal-site` 的 `main` 分支。Cloudflare Workers Builds 连接该仓库后会自动重新部署；部署完成即可在 <https://heiqiaoba-personal-site.a634086776.workers.dev/projects> 看到新卡片。

> 卡片当前指向 `https://heiqiaoba-status.onrender.com`。若你在 Render 改了服务名，需同步修改 `frontend/src/routes/Projects.tsx` 中的 `href` 并重新提交。

## 验证清单

- [ ] Render 服务状态 `Live`，访问根路径返回 200
- [ ] 初始化管理员账号成功，能进入 Dashboard
- [ ] 添加至少一个监控项（如博客 URL），状态显示正常
- [ ] 创建一个公开 Status Page，复制其 URL
- [ ] 博客 `/projects` 页面能看到状态页卡片，点击能打开
