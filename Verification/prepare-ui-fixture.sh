#!/bin/bash
# 为 UI 测试准备系统相册样本图（本工程 UI 测试从系统相册选择一张图片）。
# 用法：./Verification/prepare-ui-fixture.sh [设备UDID]
set -euo pipefail
DEVICE="${1:-booted}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
xcrun simctl addmedia "$DEVICE" "$ROOT/Verification/fixtures/printlink-sample.jpg"
echo "已向 $DEVICE 相册加入样本图：Verification/fixtures/printlink-sample.jpg"
