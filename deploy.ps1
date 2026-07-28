# 观辰·StarLens 一键部署脚本 (Windows PowerShell)
# Usage: .\deploy.ps1 [-Port 3456] [-NoPM2]

param(
  [int]$Port = 3456,
  [switch]$NoPM2
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path

Write-Host "╔══════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║   观辰·StarLens 部署脚本        ║" -ForegroundColor Cyan
Write-Host "╚══════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

# 1. Install dependencies
Write-Host "[1/3] 安装依赖..." -ForegroundColor Yellow
Push-Location "$root\server"
npm install --production
Pop-Location

Push-Location "$root\client"
npm install
Pop-Location
Write-Host "  ✓ 依赖安装完成" -ForegroundColor Green

# 2. Build frontend
Write-Host "[2/3] 构建前端..." -ForegroundColor Yellow
Push-Location "$root\client"
npm run build
Pop-Location

node "$root\scripts\copy-build.js"
Write-Host "  ✓ 前端构建完成" -ForegroundColor Green

# 3. Start service
Write-Host "[3/3] 启动服务 (端口 $Port)..." -ForegroundColor Yellow
$env:PORT = $Port

if (-not $NoPM2 -and (Get-Command pm2 -ErrorAction SilentlyContinue)) {
  pm2 start "$root\ecosystem.config.js"
  pm2 save
  Write-Host "  ✓ PM2 已启动, 运行 'pm2 status' 查看状态" -ForegroundColor Green
}
else {
  Write-Host "  ⚠ PM2 未安装或已跳过，使用 node 直接启动" -ForegroundColor Yellow
  Write-Host "  建议: npm install -g pm2  (进程守护 + 开机自启)" -ForegroundColor Yellow
  Push-Location "$root\server"
  node index.js
}

Write-Host ""
Write-Host "═══════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "  访问: http://localhost:$Port" -ForegroundColor White
Write-Host "═══════════════════════════════════════════" -ForegroundColor Cyan
