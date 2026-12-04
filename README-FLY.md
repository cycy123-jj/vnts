# VNTS 1.2.12 — Fly.io 部署

本分支从官方 v1.2.12 提交建立，兼容 VNT 1.x，不修改 master。默认 iad（美国弗吉尼亚），共享 1 核 / 256 MB，原生 TCP 和 UDP 29872，不启用 HTTP 反向代理。UDP 绑定 fly-global-services；普通 Linux 环境不设置 VNT_UDP_BIND 时保留原始监听行为。默认不编译 Web 管理模块，不需要数据库或持久卷。

## 首次部署（Fly.io 网页）

1. 在 Launch from GitHub 选择 cycy123-jj/vnts、fly-v1，应用名 cyvnts（若重名，先同步修改 fly.toml 的 app）。Region iad，Internal port 29872，shared-cpu-1x，256MB，数据库不选，Working directory 留空或 .，Config path fly.toml。
2. 通过 Fly Secrets 注入 VNT_TOKEN（自行生成至少 16 字符的随机强令牌）；不要提交到公开仓库。若页面不能安全设置 secret，先创建应用，再通过 CLI 设置 secret，最后部署。
3. 确认部署使用仓库 fly.toml，而不是默认 HTTP 8080 配置。如果网页不能保留 TCP/UDP 服务配置或限制为单台 Machine，使用下方 CLI 方式。
4. Networking 中确认独立公网 IPv4，UDP 需要独立 IPv4，且对外端口与内部端口均为 29872。检查 Machines 只有一台、没有自动休眠。若多于一台，立即缩容。部署后再开启 Fly GitHub 集成自动部署；不要同时启用下方 GitHub Actions 的部署任务。

## CLI 备用方式（在 Windows PowerShell 安装 flyctl 后执行）

```powershell
git clone -b fly-v1 https://github.com/cycy123-jj/vnts.git
cd vnts
fly auth login
fly apps create cyvnts
fly ips allocate-v4 -a cyvnts
fly secrets set "VNT_TOKEN=替换为自己的随机强令牌" -a cyvnts
fly deploy --remote-only --ha=false -a cyvnts
fly scale count 1 -a cyvnts
fly status -a cyvnts
fly ips list -a cyvnts
fly logs -a cyvnts
```

应用已创建时跳过 apps create；已有独立 IPv4 时跳过 allocate-v4。不要重复分配 IP。应用名变更时同步替换命令及 fly.toml。独立 IPv4 会计费，部署前确认额度与预算。

## 客户端

两端均使用 VNT 1.x，服务器地址 TCP 模式 tcp://独立IPv4:29872，UDP 模式 独立IPv4:29872；组网编号填写同一 VNT_TOKEN；客户端之间加密密码保持一致，并启用服务端加密（核对服务端密钥指纹）。网段默认 10.28.0.0/24，请先确认与现有 VNT、现场网络无冲突。设备 ID 和虚拟 IP 不重复。保留现有远程通道，分别测试 TCP、UDP、中继与实际远程桌面。

## 密钥与日志

不设置 VNT_TOKEN 或长度不足时拒绝启动。默认服务端 RSA 密钥在容器可写目录生成；Machine 重建时可能变更，客户端需要核验新指纹并重新连接。若需要跨重建固定指纹，可将自己生成的 PKCS#8 RSA 2048 私钥文件 base64 编码，通过 Fly Secrets 设置 VNT_RSA_PRIVATE_KEY_B64，禁止提交私钥。日志默认只输出错误到 stderr，另有版本、监听地址和指纹的启动信息。

## 自动部署

每次推送 fly-v1 或手动触发 Actions，会构建 Docker 镜像并检查版本、缺少令牌时拒绝启动、TCP 监听和 IPv4 映射 UDP 绑定。该检查不代表真实 VNT 协议或 Fly 公网 UDP 已测试。

默认只构建验证，不主动部署产生费用。如选择 GitHub Actions 自动发布：先创建 Fly 应用并配置密钥、独立 IPv4，然后创建应用专用部署 token（fly tokens create deploy -a cyvnts），在 GitHub Settings > Secrets and variables > Actions 添加 FLY_API_TOKEN secret 和 ENABLE_FLY_DEPLOY=true variable。后续推送才会自动发布，使用 --ha=false，避免首次部署自动创建高可用副本。关闭 Fly.io 自带自动部署，防止重复发布。

## 费用及限制

每月 $5 免费用量（以实际账户计划为准），超出后可能自动计费，不是硬上限。单台机器、256 MB、无数据库、无持久卷；独立 IPv4、流量和构建等可能计费。测试结束可删除 Fly app（含机器），并检查独立 IP 是否已释放。仅停止机器仍可能产生费用。Fly UDP 不支持公开 IPv6，且路径 MTU 可能更小。建议从 1280 MTU 进行对比测试（如客户端支持），不是强制设置。公网通信质量必须在两端实测。

## 网页部署出现 HTTPS 检查失败
Fly Launch from GitHub 可能自动创建 flyio-new-files 分支并插入 [http_service]，不要合并该分支。VNTS 不提供 HTTP 首页；请使用 fly-v1 分支现有 fly.toml，通过 `fly deploy -a cyvnts --remote-only --ha=false` 更新已创建的应用，不要重复创建应用。先查看 `fly status -a cyvnts`、`fly logs -a cyvnts`、`fly ips list -a cyvnts`、`fly secrets list -a cyvnts`，确认机器、密钥和独立 IPv4 后，再用 VNT 客户端测试 29872。
