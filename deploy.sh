#!/bin/bash
# ============================================================
#  观辰·StarLens — 全自动部署脚本
#  自动适配 CentOS / RHEL / Debian / Ubuntu / Fedora
#  Usage: chmod +x deploy.sh && sudo ./deploy.sh
# ============================================================
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PORT="${PORT:-3456}"
INSTALL_DIR="/opt/starlens"
SERVICE_NAME="starlens"

# ── Colors ─────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
info()  { echo -e "${CYAN}[INFO]${NC}  $1"; }
ok()    { echo -e "${GREEN}[OK]${NC}    $1"; }
warn()  { echo -e "${YELLOW}[WARN]${NC}  $1"; }
err()   { echo -e "${RED}[ERR]${NC}   $1"; }

echo ""
echo -e "${CYAN}╔══════════════════════════════════╗${NC}"
echo -e "${CYAN}║  观辰·StarLens — 全自动部署     ║${NC}"
echo -e "${CYAN}╚══════════════════════════════════╝${NC}"
echo ""

# ── Check root ────────────────────────────────────────
if [ "$EUID" -ne 0 ]; then
  err "请用 root 运行: sudo ./deploy.sh"
  exit 1
fi

# ── Detect OS ─────────────────────────────────────────
info "检测系统类型..."
OS_ID="unknown"
OS_LIKE=""
if [ -f /etc/os-release ]; then
  . /etc/os-release
  OS_ID="$ID"
  OS_LIKE="$ID_LIKE"
fi

is_debian() {
  [[ "$OS_ID" =~ ^(debian|ubuntu|mint|kali|raspbian)$ ]] || \
  [[ "$OS_LIKE" =~ debian ]]
}

is_rhel() {
  [[ "$OS_ID" =~ ^(centos|rhel|fedora|rocky|almalinux|ol|amzn)$ ]] || \
  [[ "$OS_LIKE" =~ (rhel|fedora|centos) ]]
}

is_arch() {
  [[ "$OS_ID" == "arch" ]] || [[ "$OS_LIKE" == "arch" ]]
}

info "检测到: $OS_ID $VERSION_ID"

# ── 1. Install Node.js ────────────────────────────────
info "检查 Node.js..."
if ! command -v node &> /dev/null; then
  warn "Node.js 未安装，正在自动安装..."

  if is_debian; then
    info "Debian 系 → 使用 apt + NodeSource"
    # 避免 needrestart 弹窗打扰
    export NEEDRESTART_MODE=l
    apt-get update -qq
    apt-get install -y -qq ca-certificates curl gnupg
    mkdir -p /etc/apt/keyrings
    curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | \
      gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg
    echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_20.x nodistro main" \
      > /etc/apt/sources.list.d/nodesource.list
    apt-get update -qq
    apt-get install -y -qq nodejs

  elif is_rhel; then
    info "RHEL 系 → 使用 dnf/yum + NodeSource"
    if command -v dnf &> /dev/null; then
      dnf install -y https://rpm.nodesource.com/setup_20.x 2>/dev/null || \
      curl -fsSL https://rpm.nodesource.com/setup_20.x | bash -
      dnf install -y nodejs
    else
      curl -fsSL https://rpm.nodesource.com/setup_20.x | bash -
      yum install -y nodejs
    fi

  elif is_arch; then
    info "Arch 系 → 使用 pacman"
    pacman -Sy --noconfirm nodejs npm

  else
    err "未知系统 $OS_ID，请手动安装 Node.js 后重试"
    err "参考: https://nodejs.org/en/download/package-manager"
    exit 1
  fi
fi
ok "Node.js $(node -v) / npm $(npm -v)"

# ── 2. Copy project to install dir ────────────────────
info "部署到 ${INSTALL_DIR}..."
if [ "$SCRIPT_DIR" != "$INSTALL_DIR" ]; then
  rm -rf "$INSTALL_DIR"
  cp -r "$SCRIPT_DIR" "$INSTALL_DIR"
fi
cd "$INSTALL_DIR"

# ── 3. Install dependencies ──────────────────────────
info "安装服务端依赖..."
cd "$INSTALL_DIR/server"
npm install --production
ok "服务端依赖安装完成"

info "安装前端依赖 + 构建..."
cd "$INSTALL_DIR/client"
npm install
# cp -r 可能丢执行权限，补上
chmod -R +x node_modules/.bin/
npm run build
ok "前端构建完成"

# ── 4. Copy frontend to server ───────────────────────
node "$INSTALL_DIR/scripts/copy-build.js"

# ── 5. Create systemd service ────────────────────────
info "配置 systemd 开机自启..."

cat > /etc/systemd/system/${SERVICE_NAME}.service << EOF
[Unit]
Description=观辰·StarLens — 服务器实时监控面板
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=${INSTALL_DIR}/server
Environment=NODE_ENV=production
Environment=PORT=${PORT}
ExecStart=$(which node) ${INSTALL_DIR}/server/index.js
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal
SyslogIdentifier=${SERVICE_NAME}

NoNewPrivileges=yes
PrivateTmp=yes

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable ${SERVICE_NAME}
ok "systemd 服务配置完成"

# ── 6. Firewall ───────────────────────────────────────
info "配置防火墙..."
if command -v ufw &> /dev/null; then
  ufw allow ${PORT}/tcp 2>/dev/null || true
  ufw reload 2>/dev/null || true
  ok "ufw 已放行端口 ${PORT}"
elif command -v firewall-cmd &> /dev/null; then
  firewall-cmd --permanent --add-port=${PORT}/tcp 2>/dev/null || true
  firewall-cmd --reload 2>/dev/null || true
  ok "firewalld 已放行端口 ${PORT}"
elif command -v iptables &> /dev/null; then
  iptables -I INPUT -p tcp --dport ${PORT} -j ACCEPT 2>/dev/null || true
  ok "iptables 已放行端口 ${PORT}"
fi

# ── 7. Start service ─────────────────────────────────
info "启动服务..."
systemctl restart ${SERVICE_NAME}
sleep 2

if systemctl is-active --quiet ${SERVICE_NAME}; then
  ok "服务启动成功!"
else
  err "服务启动失败，查看日志: journalctl -u ${SERVICE_NAME} -f"
  exit 1
fi

# ── Done ─────────────────────────────────────────────
echo ""
echo -e "${GREEN}╔══════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  部署完成!                          ║${NC}"
echo -e "${GREEN}╠══════════════════════════════════════╣${NC}"
echo -e "${GREEN}║  系统: $(cat /etc/os-release 2>/dev/null | grep PRETTY_NAME | cut -d= -f2 | tr -d '\"')${NC}"
echo -e "${GREEN}║  访问: http://$(hostname -I | awk '{print $1}'):${PORT}${NC}"
echo -e "${GREEN}║  状态: systemctl status ${SERVICE_NAME}${NC}"
echo -e "${GREEN}║  日志: journalctl -u ${SERVICE_NAME} -f${NC}"
echo -e "${GREEN}║  重启: systemctl restart ${SERVICE_NAME}${NC}"
echo -e "${GREEN}╚══════════════════════════════════════╝${NC}"
echo ""
