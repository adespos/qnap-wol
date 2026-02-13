#!/bin/sh
# WOL Server - Avvia thttpd per Wake-on-LAN
# Questo file va nella flash del QNAP: /tmp/nasconfig_tmp/autorun.sh

sleep 15
/usr/local/sbin/_thttpd_ -p 9090 -d /share/CACHEDEV1_DATA/wol -c '**.cgi' -nor -u admin &
