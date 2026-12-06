# Vexlo 节点部署模板（VLESS + WS + TLS）

- 平台：Vexlo（容器 PaaS，https://vexlo.cloud/，注意勿混淆同名不同公司的 `vexlo.in`、`vexlo.ca`）
- 方案：VLESS + WebSocket + TLS（TLS 由平台自动终结，容器内只跑明文 WS）
- 区域：**默认印度 `in-mum-1`（孟买）**；**不要找海得拉巴选项（官网没有）**，也不要指望选新加坡/美国（跨区迁移是付费档功能）
- 免费档 Starter 规格：0.5 vCPU / 512 MB RAM / 仅 1 个应用 / 不休眠 / 流量 Fair Use（无数字上限，但非无限）
- 注册邮箱（已确认，5 家共用这一个）：**baobao88yee@163.com**
- ⚠️ **绝不要把这个邮箱的密码、验证码写进任何文件。**注册验证码由用户在 163 邮箱里查到后发给我们。
- ⚠️ **仅单用户、低流量实验**：Fair Use 政策明文禁 open proxy，代理流量很容易触发“持续占用带宽”条款而被限速/停止/暂停，随时可能被封，不要多人共用、不要大流量。

## 文件清单

| 文件 | 用途 |
| --- | --- |
| `Dockerfile` | 部署镜像：teddysun/xray，复制配置模板与伪装站，暴露 `$PORT`，健康检查探本地 fallback |
| `config.json` | Xray 配置模板（占位符版）：VLESS inbound、WS、fallback 到 127.0.0.1:8081（与 Cloady 版相同） |
| `entrypoint.sh` | 启动入口：把环境变量代入配置模板，启动本地伪装站，再启动 xray |
| `nixpacks.toml` | 备选构建配置：Dockerfile 优先，Nixpacks 备选（未实测） |
| `docker-compose.yml` | 本地验证用（不是平台部署用） |
| `fallback/index.html` | 伪装站页面（普通个人主页，无代理字样），回 200 |
| `.gitignore` | 防止真实 UUID / 域名 / 订阅文件被提交进仓库 |
| `README.md` | 本文件 |

## 部署步骤（控制台操作）

### 1. 注册（用户手动）

1. 打开 https://vexlo.cloud/ → Sign up
2. 邮箱注册，填 **baobao88yee@163.com**；**不要用 `+` 号别名邮箱、不要用一次性邮箱**（会被拦截）
3. 收邮箱验证邮件：**用户在 163 邮箱里查到验证码后发给我们**，验证通过才能登录（也可以直接在手机上完成这一步）
4. 不要绑卡：Starter 不用卡；任何要求绑卡、上传证件的提示都先停手

### 2. 准备 GitHub 仓库（用户手动授权）

1. 把本目录（`vexlo/`）内容推到一个 GitHub 仓库**根目录**（公开或私有均可；私有仓库需在授权时选上它）
2. Vexlo 控制台 → New Application → 连接 GitHub 仓库（或填公开 Git URL）
3. 按提示授权：给 Vexlo 的 GitHub App 授权访问该仓库，选好仓库和分支
4. 构建方式选 **Dockerfile**（平台应自动识别根目录的 Dockerfile；如被忽略则走 `nixpacks.toml` 兜底，见下）

### 3. 新建应用

1. 区域默认印度 `in-mum-1`（孟买），**不要找海得拉巴**，也不要改区（跨区迁移是付费功能）
2. 确认「暴露端口」：平台反向代理把 443 流量转发到容器内端口（即环境变量 `PORT`）
3. 环境变量（控制台 Environment Variables 里填）：
   - `UUID`：本节点专用 UUID，**新生成一个**（例如本地跑 `uuidgen`），不要复用其他节点的 UUID
   - `WS_PATH`：默认 `/ray`，改了要同步改订阅链接里的 path；只用字母、数字、`/`、`-`、`_`，别带 `&`、`|` 等特殊字符
   - `PORT`：平台自动注入，**不用填**；本地默认 8080
4. 点 Deploy，等待构建完成
5. **Docker Hub 直填镜像名未确认**：官网没说能否直接填 Docker Hub 镜像名拉起，如控制台提供该入口请先小范围实测，不要假设能用；优先走上面的 GitHub + Dockerfile 路径

### 4. 拿到域名，拼订阅链接

部署成功后平台分配域名，形如 `<应用名>.vexlo.cloud`。VLESS 链接模板（标准 `vless://` 格式）：

```
vless://${UUID}@<host>:443?encryption=none&security=tls&sni=<host>&fp=chrome&type=ws&host=<host>&path=%2F<path>#Vexlo-Mum1
```

填法：把 `${UUID}` 换成第 3 步填的 UUID，`<host>` 换成分配到的域名，`<path>` 换成 WS_PATH 去掉开头的 `/`（如 WS_PATH 是 `/ray`，path 就填 `ray`，即 `path=%2Fray`）；`#Vexlo-Mum1` 是备注名。

示例（host 为 demo-abc123.vexlo.cloud、WS_PATH 为 /ray 时，UUID 处填你自己的）：

```
vless://11111111-2222-3333-4444-555555555555@demo-abc123.vexlo.cloud:443?encryption=none&security=tls&sni=demo-abc123.vexlo.cloud&fp=chrome&type=ws&host=demo-abc123.vexlo.cloud&path=%2Fray#Vexlo-Mum1
```

（示例里的 UUID 是假的，仅演示格式，不要直接用。）

### 5. 验收

1. 连通性测试连过 3 次
2. 查出口 IP（应在孟买，机房共享 IP）
3. 至少 3 个数据库交叉定性（归属、主机名、ASN、滥用评分全看，单库结论不认）
4. 轻量测速即可（0.5 vCPU / 512 MB，不要大流量压测）

## 必须用户手动做的事

- **邮箱验证**：在 163 邮箱（baobao88yee@163.com）里查到验证码后发给我们
- **GitHub 连接授权**：控制台连接仓库、授权 Vexlo 访问该仓库
- **控制台点部署**：确认暴露端口、填环境变量、点 Deploy
- **部署后把分配到的 `*.vexlo.cloud` 域名发给我们**，用于拼订阅链接

## 停手条件

- 任何步骤要求绑卡、验卡扣款、上传证件：立即停手
- 部署后被限速/停服：Fair Use 禁 open proxy，属预期内风险，不要反复重建绕过（多账号/多工作区绕 Starter 配额也被禁）

## 工作原理

- `config.json` 里是占位符（`${UUID}` / `${WS_PATH}` / `${PORT}`），容器启动时 `entrypoint.sh` 用 sed 把环境变量代入，生成 `/etc/xray/config.json` 再启动 `xray -config /etc/xray/config.json`。不要指望 xray 自己解析 `${...}`。
- fallback：非 WS 路径的 HTTP 请求由 xray 转给本容器内 127.0.0.1:8081 的伪装站（busybox httpd 跑 `fallback/index.html`）。
- **5 分钟健康检查**：平台自带 5 分钟 HTTP 健康检查，靠这个能回 200 的伪装站通过；伪装站挂了应用会被判不健康。
- TLS 由平台终结：xray inbound 的 `security` 是 `none`，443 由平台反代处理。
- 不要用原生 Shadowsocks（无公网 TCP/UDP 端口映射）。

## Nixpacks 备选说明

- 优先用 Dockerfile；`nixpacks.toml` 仅在平台忽略 Dockerfile、改走 Nixpacks 时作为兜底，**未实测**。
- 兜底原理：构建阶段下载 Xray-core 官方 release（latest），启动时跑同一个 `entrypoint.sh`（`XRAY_BIN=/app/bin/xray sh entrypoint.sh`）。
- 如平台强制走 Nixpacks，请把构建日志发给我们再调，不要自己改配置硬上。

## 本地验证

```bash
cd vexlo
docker compose up --build
# 浏览器打开 http://localhost:8080/ 应看到伪装站首页
# VLESS 客户端连 127.0.0.1:8080，UUID 用 docker-compose.yml 里的测试值，path /ray
docker compose down
```

说明：compose 文件里的 UUID 是仅供本地测试的假值，不要用于生产；生产 UUID 只在平台控制台填。

本地固定端口版 config：JSON 本身不支持注释。如需不依赖环境变量的版本，把 `config.json` 里的 `"port": "${PORT}"` 改成 `"port": 8080`，`"id": "${UUID}"` 改成固定 UUID，`"path": "${WS_PATH}"` 改成 `"/ray"`。

## 免费档注意事项

- Starter 不休眠（Always Awake 24/7），无 7 天暂停问题。
- 流量写的是 Fair Use 下的“不限量标准 Web 流量”，不是真的无限；持续占满带宽、open proxy、挖矿都在违规之列。
- 仅 1 个应用；无自定义域名、无容器终端（Pro 才有）。
- 平台很新（官网自称成立于 2025 年 12 月），长期稳定性、免费政策是否收紧均无历史可考。

## 未确认点（需控制台实测）

- Docker Hub 直填镜像名能否拉起（未确认）
- Dockerfile 在控制台的具体入口、构建日志位置
- Nixpacks 兜底路径是否能跑通（未实测）
- fallback 在当前 xray 版本下的实际表现
- 5 分钟健康检查对非根路径的实际判定方式
- 出口 IP 段 / ASN / 是否干净（部署后实测）
