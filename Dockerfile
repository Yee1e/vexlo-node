# Vexlo Xray 部署模板（VLESS + WS + TLS）
# 基础镜像：teddysun/xray（Alpine + Xray-core 二进制）
# 备选：ghcr.io/xtls/xray-core:latest（官方镜像；二进制在 /usr/local/bin/xray，
# 若换官方镜像，需把 entrypoint.sh 里的 XRAY_BIN 默认值一起改）
FROM teddysun/xray:latest

# 平台注入的环境变量（部署时在控制台填；PORT 由平台自动注入）
# UUID 不设默认值：没填时 entrypoint.sh 会直接报错退出，避免用错 UUID 上线
ENV WS_PATH=/ray
ENV PORT=8080

COPY config.json /etc/xray/config.json.template
COPY fallback/ /usr/share/fallback/
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# 平台注入的端口（默认 8080）；实际监听端口以运行时环境变量 PORT 为准
EXPOSE ${PORT}

# 健康检查：探本地 fallback 伪装站（127.0.0.1:8081），应回 200
# Vexlo 平台自带 5 分钟 HTTP 健康检查，同样靠这个伪装站回 200 通过
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1:8081/ || exit 1

ENTRYPOINT ["/entrypoint.sh"]
CMD ["xray", "-config", "/etc/xray/config.json"]
