#!/bin/bash
# Monitorar o PDV durante o dia, para verificar porque fica lento ou travando, foco no chromium

nohup bash -c 'while true; do
 { date +%T
   ss -tnp | grep -E "8899" 
   ps -eo pid,state,rss,nlwp,pcpu,wchan:20,args --sort=-rss | grep -E "chromium.*renderer" | grep -v grep | cut -c1-90 | head -3
   echo ---; } >> /root/monit8899.log
 sleep 10; done' >/dev/null 2>&1 &
