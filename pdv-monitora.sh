#!/bin/bash
# Monitorar o PDV durante o dia, para verificar porque fica lentyo ou travando

# nohup bash -c 'while true; do
#  { date; cat /proc/loadavg; free -m | sed -n 2p
#    echo "lnx_receb fds=$(ls /proc/"$(ps -eo pid,comm | grep lnx_receb | awk '{print $1}')"/fd | wc -l) threads=$(ls /proc/"$(ps -eo pid,comm | grep lnx_receb | awk '{print $1}')"/task | wc -l)"
#    ss -tan | awk "NR>1{c[\$1]++} END{for(s in c) printf \"%s=%d \", s, c[s]; print \"\"}"
#    ps -eo state,pid,wchan:24,pcpu,pmem,comm --sort=-pcpu | head -6
#    curl -s -o /dev/null -m 15 -w "manager %{http_code} %{time_total}s\n" http://192.168.0.30/manager/manager_webservices.php5
#    echo ---; } >> /root/monit.log
#  sleep 60; done' >/dev/null 2>&1 &
 
pkill -f 'while true; do' 2>/dev/null   # encerra o loop anterior, se ainda estiver rodando
nohup bash -c 'while true; do
 P=$(pidof lnx_receb.xz64)
 { date; cat /proc/loadavg; free -m | sed -n 2p
   echo "lnx_receb pid=$P fds=$(ls /proc/$P/fd | wc -l) threads=$(ls /proc/$P/task | wc -l)"
   ss -tan | awk "NR>1{c[\$1]++} END{for(s in c) printf \"%s=%d \", s, c[s]; print \"\"}"
   ss -tln | awk "\$4 ~ /:(8877|8899|8901|8920|19199|19499|19755)\$/"
   ps -eo state,pid,wchan:24,pcpu,pmem,comm --sort=-pcpu | head -6
   curl -s -o /dev/null -m 15 -w "manager %{http_code} %{time_total}s\n" http://192.168.0.30/manager/manager_webservices.php5
   echo ---; } >> /root/monit.log
 sleep 60; done' >/dev/null 2>&1 &
 
