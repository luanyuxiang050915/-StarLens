module.exports = {
  apps: [{
    name: 'starlens',
    script: './server/index.js',
    cwd: __dirname,
    env: {
      NODE_ENV: 'production',
      PORT: 3456,
    },
    // 自动重启
    autorestart: true,
    watch: false,
    max_memory_restart: '500M',
    // 日志
    error_file: './logs/pm2-error.log',
    out_file: './logs/pm2-out.log',
    log_date_format: 'YYYY-MM-DD HH:mm:ss',
    // 优雅退出
    kill_timeout: 5000,
  }],
};
