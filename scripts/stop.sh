#!/bin/bash
# 一键关闭 HeiQiaoBa Status：只关闭本项目启动的服务，不影响其他项目。
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PID_FILE="$ROOT/.dev-pids"
PORT="${HEIQIAOBA_PORT:-3001}"

echo "==> [1/2] 关闭服务进程"
if [ -f "$PID_FILE" ]; then
  while read -r pid; do
    [ -n "$pid" ] || continue
    if kill -0 "$pid" 2>/dev/null; then
      # npm run start 会派生 node 子进程，杀掉整个进程组
      pgid="$(ps -o pgid= -p "$pid" 2>/dev/null | tr -d ' ')"
      [ -n "$pgid" ] && kill -- "-$pgid" 2>/dev/null || true
      kill "$pid" 2>/dev/null || true
    fi
  done <"$PID_FILE"
  rm -f "$PID_FILE"
  echo "    已按 PID 记录关闭"
else
  echo "    无 PID 记录，尝试按项目路径匹配..."
fi

# 兜底：按项目路径匹配残留的 node server.js 进程
pkill -f "$ROOT/server/server.js" 2>/dev/null || true

# 等待端口释放
for i in $(seq 1 10); do
  nc -z -w 1 127.0.0.1 "$PORT" 2>/dev/null || break
  sleep 1
done

if nc -z -w 1 127.0.0.1 "$PORT" 2>/dev/null; then
  echo "    ⚠️  端口 :$PORT 仍被占用，可能被其他进程使用"
else
  echo "    已关闭，端口 :$PORT 已释放"
fi

echo ""
echo "✅ HeiQiaoBa Status 已关闭"
echo "   重新启动: ./scripts/start.sh"
