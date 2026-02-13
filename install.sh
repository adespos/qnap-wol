#!/bin/sh
# Script di installazione per QNAP WOL Server
# Eseguire via SSH sul NAS QNAP

echo "=== QNAP Wake-on-LAN Server Installer ==="
echo ""

# Configurazione - MODIFICA QUESTI VALORI
MAC_ADDRESS="58:47:CA:7C:BD:1B"
PC_IP="192.168.1.100"
WOL_PORT="9090"
WOL_DIR="/share/CACHEDEV1_DATA/wol"

echo "Configurazione:"
echo "  MAC PC: $MAC_ADDRESS"
echo "  IP PC: $PC_IP"
echo "  Porta: $WOL_PORT"
echo "  Directory: $WOL_DIR"
echo ""

# Crea directory
echo "[1/5] Creazione directory..."
mkdir -p "$WOL_DIR/cgi-bin"

# Crea index.html
echo "[2/5] Creazione index.html..."
cat > "$WOL_DIR/index.html" << 'HTMLEOF'
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Wake on LAN</title>
    <style>
        body { font-family: Arial; text-align: center; padding: 50px; background: #1a1a2e; color: white; }
        button { font-size: 24px; padding: 20px 40px; margin: 10px; border-radius: 10px; cursor: pointer; border: none; }
        .wake { background: #4CAF50; color: white; }
        .wake:hover { background: #45a049; }
        .status { background: #2196F3; color: white; }
        .status:hover { background: #1976D2; }
        #result { margin-top: 30px; padding: 20px; border-radius: 10px; font-size: 18px; }
        .success { background: #4CAF50; }
        .error { background: #f44336; }
        .info { background: #2196F3; }
        h1 { font-size: 36px; }
    </style>
</head>
<body>
    <h1>🖥️ Wake on LAN</h1>
    <p>Accendi il PC da remoto</p>
    <button class="wake" onclick="wakePC()">⚡ Accendi PC</button>
    <button class="status" onclick="checkStatus()">📡 Verifica Stato</button>
    <div id="result"></div>
    <script>
        function wakePC() {
            document.getElementById('result').innerHTML = '<div class="info">Invio magic packet...</div>';
            fetch('/cgi-bin/wake.cgi?action=wake')
                .then(r => r.text())
                .then(data => {
                    document.getElementById('result').innerHTML = '<div class="success">' + data + '</div>';
                })
                .catch(e => {
                    document.getElementById('result').innerHTML = '<div class="error">Errore: ' + e + '</div>';
                });
        }
        function checkStatus() {
            document.getElementById('result').innerHTML = '<div class="info">Verifico stato PC...</div>';
            fetch('/cgi-bin/wake.cgi?action=status')
                .then(r => r.text())
                .then(data => {
                    const isOn = data.includes('ACCESO');
                    document.getElementById('result').innerHTML = '<div class="' + (isOn ? 'success' : 'error') + '">' + data + '</div>';
                })
                .catch(e => {
                    document.getElementById('result').innerHTML = '<div class="error">Errore: ' + e + '</div>';
                });
        }
    </script>
</body>
</html>
HTMLEOF

# Crea wake.cgi
echo "[3/5] Creazione wake.cgi..."
cat > "$WOL_DIR/cgi-bin/wake.cgi" << CGIEOF
#!/bin/sh
echo "Content-Type: text/plain"
echo ""

MAC_ADDRESS="$MAC_ADDRESS"
PC_IP="$PC_IP"

ACTION=\$(echo "\$QUERY_STRING" | sed 's/action=//')

if [ "\$ACTION" = "wake" ]; then
    /usr/local/sbin/ether-wake "\$MAC_ADDRESS" 2>/dev/null || \\
    /usr/sbin/ether-wake "\$MAC_ADDRESS" 2>/dev/null || \\
    busybox ether-wake "\$MAC_ADDRESS" 2>/dev/null || \\
    /opt/sbin/ether-wake "\$MAC_ADDRESS" 2>/dev/null
    echo "Magic packet inviato a \$MAC_ADDRESS"
elif [ "\$ACTION" = "status" ]; then
    if ping -c 1 -W 2 "\$PC_IP" > /dev/null 2>&1; then
        echo "PC ACCESO (risponde al ping)"
    else
        echo "PC SPENTO (non risponde)"
    fi
else
    echo "Azione non valida"
fi
CGIEOF

chmod +x "$WOL_DIR/cgi-bin/wake.cgi"

# Configura autorun
echo "[4/5] Configurazione autorun.sh..."
/etc/init.d/init_disk.sh mount_flash_config

cat > /tmp/nasconfig_tmp/autorun.sh << AUTOEOF
#!/bin/sh
sleep 15
/usr/local/sbin/_thttpd_ -p $WOL_PORT -d $WOL_DIR -c '**.cgi' -nor -u admin &
AUTOEOF

chmod +x /tmp/nasconfig_tmp/autorun.sh
/etc/init.d/init_disk.sh umount_flash_config

# Avvia server
echo "[5/5] Avvio server..."
/usr/local/sbin/_thttpd_ -p $WOL_PORT -d $WOL_DIR -c '**.cgi' -nor -u admin &

echo ""
echo "=== Installazione completata! ==="
echo ""
echo "Accedi a: http://$(hostname -i | awk '{print $1}'):$WOL_PORT"
echo ""
echo "IMPORTANTE: Abilita 'Run user defined startup processes' nel pannello QNAP:"
echo "Control Panel -> Hardware -> General"
echo ""
