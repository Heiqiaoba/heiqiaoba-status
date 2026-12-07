#!/bin/bash
# 一键关闭 HeiQiaoBa Status：只关闭本项目启动的服务，不影响其他项目。
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PID_FILE="$ROOT/.dev-pids"
PORT="${HEIQIAOBA_PORT:-3001}"

echo "==> [1/2] 关闭服务进程"
closed=0
if [ -f "$PID_FILE" ]; then
  while read -r pid; do
    [ -n "$pid" ] || continue
    if kill -0 "$pid" 2>/dev/null; then
      # 先确认这个 PID 确实属于本项目，避免误杀复用的 PID
      cmd="$(ps -p "$pid" -o command= 2>/dev/null)"
      # PID 文件里记的是 `npm run start`，cmdline 不含绝对路径；
      # 它在启动脚本 cwd=$ROOT 下运行，是本项目的进程组组长，故按命令名识别。
      if echo "$cmd" | grep -qF -e "$ROOT" -e "npm run start"; then
        # npm run start 会派生 node 子进程，杀掉整个进程组
        pgid="$(ps -o pgid= -p "$pid" 2>/dev/null | tr -d ' ')"
        [ -n "$pgid" ] && kill -- "-$pgid" 2>/dev/null || true
        kill "$pid" 2>/dev/null || true
        closed=1
      else
        echo "    ⚠️  PID $pid 不属于本项目，跳过（可能是已复用的 PID）"
      fi
    fi
  done <"$PID_FILE"
  rm -f "$PID_FILE"
fi

# 兜底：按进程名/项目路径匹配残留的 server 进程（忽略本 grep 自身）
remaining="$(pgrep -f "$ROOT/server/server.js|heiqiaoba-status" 2>/dev/null | grep -v "$$" | tr '\n' ' ')"
if [ -n "$remaining" ]; then
  kill $remaining 2>/dev/null || true
  closed=1
  # 宽限期后仍未退出则强制结束
  sleep 2
  still="$(pgrep -f "$ROOT/server/server.js|heiqiaoba-status" 2>/dev/null | grep -v "$$" | tr '\n' ' ')"
  [ -n "$still" ] && kill -9 $still 2>/dev/null || true
fi
[ "$closed" -eq 1 ] && echo "    已关闭本项目进程" || echo "    未发现本项目进程"

# 等待端口释放
for i in $(seq 1 10); do
  nc -z -w 1 127.0.0.1 "$PORT" 2>/dev/null || break
  sleep 1
done

if nc -z -w 1 127.0.0.1 "$PORT" 2>/dev/null; then
  echo "    ⚠️  端口 :$PORT 仍被占用，请检查是否为其它服务："
  lsof -nP -iTCP:"$PORT" -sTCP:LISTEN 2>/dev/null || true
else
  echo "    端口 :$PORT 已释放"
fi

echo ""
echo "✅ HeiQiaoBa Status 已关闭"
echo "   重新启动: ./scripts/start.sh"
