#!/usr/bin/env bash
# Run once on the Nginx instance, after the Task 5 tests: sudo bash task6-setup.sh
set -euo pipefail
conf=/etc/nginx/nginx.conf
grep -q limit_req_zone "$conf" && { echo "Already applied"; exit 0; }
cp "$conf" "$conf.task5"
mkdir -p /usr/share/nginx/custom
for code in 404 502 503; do
  echo "<h1>Oops! Error $code</h1><p>Custom page for Assignment 02.</p>" > /usr/share/nginx/custom/$code.html
done
sed -i '/default_type application\/octet-stream;/a\    limit_req_zone $binary_remote_addr zone=per_ip:10m rate=5r/s;\n    limit_req_status 429;' "$conf"
sed -i '/proxy_pass http:\/\/backend_servers/a\            limit_req zone=per_ip burst=10 nodelay;' "$conf"
sed -i '/proxy_next_upstream_tries 3;/a\        proxy_intercept_errors on;\n        error_page 404 /404.html;\n        error_page 502 /502.html;\n        error_page 503 /503.html;\n        location ~ ^/(404|502|503)\\.html$ { root /usr/share/nginx/custom; internal; }' "$conf"
nginx -t
systemctl reload nginx
echo "Task 6 settings applied"
