#!/bin/sh
# 启动入口：把环境变量代入 config 模板，启动本地伪装站，再启动 xray。
# 用法：平台部署时在控制台填环境变量 UUID / WS_PATH / PORT（PORT 由平台注入）。
# config.json 里只保留占位符，真实值永不写回仓库文件。
# xray 本身不保证解析 ${...} 占位符，所以这里用 sed 在启动时生成真实配置。
set -e

if [ -z "$UUID" ]; then
  echo "错误：环境变量 UUID 未设置。请在平台控制台填入本节点专用的 UUID（新生成，勿复用其他节点）。" >&2
  exit 1
fi

WS_PATH="${WS_PATH:-/ray}"
PORT="${PORT:-8080}"
XRAY_BIN="${XRAY_BIN:-xray}"

# 模板位置：Docker 镜像里是 /etc/xray/config.json.template；
# Nixpacks / 本地运行时是 ./config.json.template（仓库里的 config.json 本身就是占位符版）。
if [ -f /etc/xray/config.json.template ]; then
  TEMPLATE=/etc/xray/config.json.template
  DEST=/etc/xray/config.json
  FALLBACK_DIR=/usr/share/fallback
elif [ -f ./config.json.template ]; then
  TEMPLATE=./config.json.template
  DEST=./config.json
  FALLBACK_DIR=./fallback
else
  TEMPLATE=./config.json
  DEST=./config.json
  FALLBACK_DIR=./fallback
fi

# 生成实际配置（经临时文件，避免模板与目标同名时截断）
# 注意：PORT 在 JSON 里是数字字段，模板写作 "${PORT}"（带引号）只是为了占位，
# 这里替换时连引号一起去掉，生成 "port": 8080；UUID / WS_PATH 本来就是字符串，保留引号。
sed -e "s|\"\${PORT}\"|${PORT}|g" \
    -e "s|\${UUID}|${UUID}|g" \
    -e "s|\${WS_PATH}|${WS_PATH}|g" \
    "$TEMPLATE" > "$DEST.tmp" && mv "$DEST.tmp" "$DEST"

# 本地伪装站：127.0.0.1:8081，供 xray fallback 与平台健康检查（回 200）
httpd -f -p 8081 -h "$FALLBACK_DIR" &
echo "fallback 伪装站已启动：http://127.0.0.1:8081/（目录：$FALLBACK_DIR）"

# 有启动参数时按参数执行（Dockerfile 的 CMD 就是 xray -config /etc/xray/config.json）；
# 无参数时按默认方式启动 xray
if [ "$#" -gt 0 ]; then
  exec "$@"
else
  exec "$XRAY_BIN" -config "$DEST"
fi
