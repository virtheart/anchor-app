#!/usr/bin/env bash
# 拉取 C02 端侧语音识别模型（X-ASR 160ms 中英流式 Zipformer，int8）。
#
# 模型约 160MB，不进 Git；首次构建前执行一次即可：
#   tool/fetch_asr_model.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT/assets/asr/x-asr-160ms-zh-en-int8"
NAME="sherpa-onnx-x-asr-160ms-streaming-zipformer-transducer-zh-en-int8-2026-06-05"
URL="https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/$NAME.tar.bz2"

if [[ -f "$DEST/encoder.int8.onnx" && -f "$DEST/tokens.txt" ]]; then
  echo "模型已存在：$DEST"
  exit 0
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "下载 $NAME ..."
curl -L --retry 3 --fail -o "$TMP/model.tar.bz2" "$URL"
tar xjf "$TMP/model.tar.bz2" -C "$TMP"

mkdir -p "$DEST"
cp "$TMP/$NAME/encoder.int8.onnx" \
   "$TMP/$NAME/decoder.onnx" \
   "$TMP/$NAME/joiner.int8.onnx" \
   "$TMP/$NAME/tokens.txt" \
   "$DEST/"

echo "完成：$DEST"
