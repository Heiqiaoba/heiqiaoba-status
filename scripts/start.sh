#!/bin/bash
# 一键启动 HeiQiaoBa Status（生产模式：构建前端 + 后端服务）。
# 重复执行安全：已运行的服务会跳过；dist 已存在且比源码新时跳过重新构建。
# PID 记录到 .dev-pids，供 stop.sh 精确关闭。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PID_FILE="$ROOT/.dev-pids"
LOG_FILE="${HEIQIAOBA_LOG:-$ROOT/data/status.log}"
PORT="${HEIQIAOBA_PORT:-3001}"

cd "$ROOT"

is_ours() {
  # 判断端口占用是否属于本项目：PID 记录命中，或监听进程命令行含本项目的 server/server.js
  local pids addr
  pids="$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | sort -u | tr '\n' ' ')"
  [ -z "$pids" ] && return 1
  if [ -f "$PID_FILE" ]; then
    while read -r saved; do
      [ -n "$saved" ] || continue
      case " $pids " in *" $saved "*) return 0 ;; esac
    done <"$PID_FILE"
  fi
  for addr in $pids; do
    ps -p "$addr" -o command= 2>/dev/null | grep -qF -e "$ROOT/server/server.js" -e "heiqiaoba-status" && return 0
  done
  return 1
}

echo "==> [1/5] 检查 Node.js"
if [ -s "$HOME/.nvm/nvm.sh" ] && [ -d "$HOME/.nvm/versions/node" ]; then
  # 自动挑选本机已安装的 >= 26 版本，保证满足上游硬性要求
  node26="$(ls -1 "$HOME/.nvm/versions/node" | grep -E '^v2[6-9]|^v[3-9][0-9]' | sort -V | tail -1)"
  if [ -n "$node26" ]; then
    export PATH="$HOME/.nvm/versions/node/$node26/bin:$PATH"
  fi
fi
if ! command -v node >/dev/null 2>&1; then
  echo "    ❌ 未找到 node，请先安装 Node.js >= 26.2.0"
  exit 1
fi
node_major="$(node -v | sed 's/^v\([0-9]*\).*/\1/')"
if [ "$node_major" -lt 26 ]; then
  echo "    ❌ 当前 Node $(node -v) 版本过低，本项目要求 >= 26.2.0"
  echo "       可执行: nvm install 26 && nvm use 26"
  exit 1
fi
echo "    Node $(node -v)"

echo "==> [2/5] 检查依赖"
if [ ! -d node_modules ]; then
  echo "    首次运行：安装依赖（使用独立缓存目录避免权限问题）..."
  npm ci --no-audit --no-fund --cache /tmp/heiqiaoba-npm-cache
else
  echo "    node_modules 已存在，跳过安装"
fi

echo "==> [3/5] 检查原生模块 ABI"
# Node 大版本切换后 better-sqlite3 等原生模块需重新编译，否则启动报 NODE_MODULE_VERSION 不匹配
if node -e "require('better-sqlite3')" >/dev/null 2>&1; then
  echo "    better-sqlite3 可用，跳过重编译"
else
  echo "    better-sqlite3 需重编译（Node ABI 变化）..."
  npm rebuild better-sqlite3
fi

echo "==> [4/5] 构建前端"
need_build=0
if [ ! -f dist/index.html ]; then
  need_build=1
elif find src public index.html vite.config.mjs package.json package-lock.json .env -newer dist/index.html -print -quit 2>/dev/null | grep -q .; then
  need_build=1
fi
if [ "$need_build" -eq 1 ]; then
  echo "    构建中..."
  npm run build
else
  echo "    dist 已是最新，跳过构建"
fi

echo "==> [5/5] 启动服务"
if is_ours; then
  echo "    服务已在运行 (::$PORT)，跳过启动"
  exit 0
fi
if nc -z -w 1 127.0.0.1 "$PORT" 2>/dev/null; then
  echo "    ❌ 端口 :$PORT 已被其它进程占用，请先关闭它或设置 HEIQIAOBA_PORT："
  lsof -nP -iTCP:"$PORT" -sTCP:LISTEN 2>/dev/null || true
  exit 1
fi

mkdir -p "$(dirname "$LOG_FILE")"
# 生产模式：server.js 默认 NODE_ENV=production 并托管 dist 静态资源
nohup env PORT="$PORT" npm run start >"$LOG_FILE" 2>&1 &
pid=$!
echo "$pid" >"$PID_FILE"

# 等待就绪（首次启动会初始化 SQLite 数据库）
echo "==> 等待服务就绪..."
for i in $(seq 1 40); do
  if curl -sf "http://127.0.0.1:$PORT/" >/dev/null 2>&1; then
    break
  fi
  if ! kill -0 "$pid" 2>/dev/null; then
    echo "    ❌ 服务启动失败，日志尾部："
    tail -20 "$LOG_FILE" || true
    rm -f "$PID_FILE"
    exit 1
  fi
  sleep 1
done

echo ""
echo "✅ HeiQiaoBa Status 已启动"
echo "   访问地址: http://localhost:$PORT"
echo "   日志:     $LOG_FILE"
echo "   PID:      $(cat "$PID_FILE")"
echo "   关闭:     ./scripts/stop.sh"
