#!/usr/bin/env bash
# Run on the Nginx instance: sudo ./health-check.sh WEB1_IP WEB2_IP WEB3_IP
set -uo pipefail
[[ $# -eq 3 ]] || { echo "Usage: $0 web1_ip web2_ip web3_ip"; exit 1; }
log=/var/log/backend-health.log
while true; do
  i=1
  for ip in "$@"; do
    if curl -fsS --max-time 5 -o /dev/null "http://$ip/"; then
      status="OK"
    else
      status="ALERT: DOWN"
      logger -t backend-health "web-$i ($ip) is DOWN"
    fi
    echo "$(date '+%F %T') web-$i $ip $status" | tee -a "$log"
    i=$((i+1))
  done
  sleep 30
done
