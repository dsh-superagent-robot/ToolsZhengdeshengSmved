#!/bin/bash
# 从 UI 测试 Runner 容器收集由测试保存的截图到 Verification/screenshots。
# 用法：./Verification/collect-ui-screenshots.sh [设备UDID]
set -euo pipefail
DEVICE="${1:-booted}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
UDID=$(xcrun simctl list devices | awk -v d="$DEVICE" '$0 ~ d {gsub(/[()]/,""); print $(NF-1); exit}')
if [ -z "${UDID:-}" ]; then
  UDID="$DEVICE"
fi
SOURCE=$(find "$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Containers/Data/Application" -maxdepth 5 -type d -name PLWScreenshots 2>/dev/null | head -1)
if [ -z "$SOURCE" ]; then
  echo "未找到 UI 测试截图目录；请先运行 UI 测试。" >&2
  exit 1
fi
mkdir -p "$ROOT/Verification/screenshots"
cp "$SOURCE"/*.png "$ROOT/Verification/screenshots/"
echo "已复制截图：$SOURCE -> Verification/screenshots"
