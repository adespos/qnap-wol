#!/bin/sh
echo "Content-Type: text/plain"
echo ""

# === CONFIGURAZIONE ===
MAC_ADDRESS="58:47:CA:7C:BD:1B"    # <-- MODIFICA CON IL MAC DEL TUO PC
PC_IP="192.168.1.100"              # <-- MODIFICA CON L'IP DEL TUO PC
# ======================

ACTION=$(echo "$QUERY_STRING" | sed 's/action=//')

if [ "$ACTION" = "wake" ]; then
    # Prova diversi percorsi per ether-wake
    /usr/local/sbin/ether-wake "$MAC_ADDRESS" 2>/dev/null || \
    /usr/sbin/ether-wake "$MAC_ADDRESS" 2>/dev/null || \
    busybox ether-wake "$MAC_ADDRESS" 2>/dev/null || \
    /opt/sbin/ether-wake "$MAC_ADDRESS" 2>/dev/null
    echo "Magic packet inviato a $MAC_ADDRESS"
elif [ "$ACTION" = "status" ]; then
    if ping -c 1 -W 2 "$PC_IP" > /dev/null 2>&1; then
        echo "PC ACCESO (risponde al ping)"
    else
        echo "PC SPENTO (non risponde)"
    fi
else
    echo "Azione non valida"
fi
