# HeiQiaoBa Status

> 自托管的网站/服务可用性监控与状态页 —— 由 [HeiQiaoBa](https://github.com/Heiqiaoba) 基于 [uptime-kuma](https://github.com/louislam/uptime-kuma)（MIT License）二次开发。
> 原项目版权归 Louis Lam 及贡献者所有；本项目保留原 MIT 许可证（见 [LICENSE](LICENSE)），改造部分沿用同一协议。

一个漂亮的、自托管的状态监控面板：定时检查你的网站、TCP 端口、DNS、Docker 容器等是否可用，宕机时通过 Telegram / Discord / 邮件等 90+ 渠道告警，并对外展示一个可绑定域名的公开状态页。

本项目用于监控 HeiQiaoBa 的个人项目与服务，公开状态页会挂在个人博客的项目页上。

## 一键启停（推荐，本地开发/自用）

要求 Node.js >= 26.2.0；`start.sh` 会自动选用本机 nvm 下已安装的 Node 26+。

```bash
./scripts/start.sh   # 自动安装依赖（如需）+ 构建（如需）+ 启动服务
./scripts/stop.sh    # 关闭服务并释放端口
```

- 启动后访问 <http://localhost:3001>，首次会进入数据库初始化与管理员创建引导。
- 数据保存在项目根目录 `data/`（SQLite），已 gitignore，请勿上传到公开仓库。
- 自定义端口：`HEIQIAOBA_PORT=3002 ./scripts/start.sh`。
- 日志输出到 `/tmp/heiqiaoba-status.log`。

## 功能

- 监控类型：HTTP(s) / TCP / Ping / DNS / WebSocket / Docker 容器 / Push 等，默认 20 秒间隔
- 告警渠道：Telegram、Discord、Slack、Gotify、SMTP 邮件等 90+ 种
- 公开状态页：多个状态页、自定义域名映射、事件公告、维护窗口、RSS
- 中文等多语言界面、2FA、反向代理支持、证书信息与 Ping 图表

## Docker 部署（使用本仓库源码构建）

> ⚠️ 官方镜像 `louislam/uptime-kuma` 是**原版**，不含本项目的品牌化改造。
> 请使用本仓库的 Dockerfile 自行构建，确保镜像里是 HeiQiaoBa Status。

```bash
git clone https://github.com/Heiqiaoba/heiqiaoba-status.git
cd heiqiaoba-status

# 方式一：Docker Compose（会先用本仓库 Dockerfile 构建镜像）
docker compose up -d --build

# 方式二：手动构建并运行
docker build -f docker/dockerfile --target release -t heiqiaoba-status:latest .
docker run -d --restart=always -p 3001:3001 \
  -v "$(pwd)/data:/app/data" --name heiqiaoba-status heiqiaoba-status:latest
```

数据卷 `./data:/app/data` 持久化 SQLite 数据库、上传文件与配置。升级时重新构建镜像并替换容器即可。

## 非 Docker 部署（PM2）

```bash
npm ci
npm run build          # 构建前端 dist/
npm install -g pm2
pm2 start server/server.js --name heiqiaoba-status
pm2 startup && pm2 save
```

## 配置

可通过环境变量或项目根目录 `.env` 文件配置（如 `PORT`、`UPTIME_KUMA_HOST` 等，详见上游 wiki 与源码 `server/config.js`）。通知渠道、监控项、状态页均在 Web 界面中配置。

## 更新检查

本 fork 不跟随上游版本节奏，因此**更新检查已关闭/不依赖上游版本服务**；需要升级时请拉取本仓库最新代码重新构建。

## 许可证

MIT —— 保留 Louis Lam 与原贡献者的版权声明，详见 [LICENSE](LICENSE)。
