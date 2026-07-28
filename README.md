# 观辰 · StarLens — 服务器实时监控面板

> **观辰** — 观测星辰如观服务器，洞察一切异常于未然。
> 英文名 **StarLens** — 星辰之镜。

## 🚀 Linux 部署（推荐）

脚本自动适配 **CentOS / RHEL / Debian / Ubuntu / Fedora / Arch** 等主流发行版。

```bash
# 1. 上传项目到服务器
scp -r 观辰-StarLens/ root@你的服务器IP:/opt/

# 2. SSH 进去执行
ssh root@你的服务器IP
cd /opt/观辰-StarLens
chmod +x deploy.sh
sudo ./deploy.sh

# 3. 打开浏览器访问
# http://你的服务器IP:3456
```

脚本自动完成：
检测系统类型 → 安装 Node.js → 复制项目到 `/opt/starlens` → 安装依赖（服务端 + 前端）→ 构建前端 → 配置 systemd 开机自启（含安全沙箱）→ 配置防火墙（ufw / firewalld / iptables 自适应）→ 启动服务并验证

> 自定义端口：`sudo PORT=8080 ./deploy.sh`

## 🪟 Windows 部署

支持 PowerShell 一键部署，可选 PM2 进程守护。

```powershell
# 默认端口 3456
.\deploy.ps1

# 自定义端口 + 跳过 PM2
.\deploy.ps1 -Port 8080 -NoPM2
```

## 🔧 日常管理

### systemd（Linux 部署默认）
```bash
systemctl status starlens      # 查看状态
systemctl restart starlens     # 重启
systemctl stop starlens        # 停止
journalctl -u starlens -f      # 实时日志
```

### PM2（Windows 部署可选）
```bash
pm2 status              # 查看状态
pm2 restart starlens    # 重启
pm2 stop starlens       # 停止
pm2 logs starlens       # 实时日志
```

## 💻 本地开发

```bash
npm run dev:server   # 启动后端 (端口 3456, Node.js 内置 --watch 热重载)
npm run dev:client   # 启动前端 (端口 5173, Vite HMR)
```

前端开发服务器已配置代理，`/api` 和 `/socket.io` 请求自动转发到后端。

### 构建前端（生产环境）
```bash
npm run build
# 构建产物自动从 client/dist 复制到 server/public/
# 之后可直接 npm start 或 node server/index.js 运行
```

## 🛠️ 修改端口

### 安装后修改（Linux systemd）
```bash
# 编辑 /etc/systemd/system/starlens.service
# 修改 Environment=PORT=3456 为想要的端口
sudo systemctl daemon-reload
sudo systemctl restart starlens
```

### 安装时指定
```bash
# Linux
sudo PORT=8080 ./deploy.sh

# Windows
.\deploy.ps1 -Port 8080
```
