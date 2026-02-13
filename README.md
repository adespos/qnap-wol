# QNAP Wake-on-LAN Server

Server web minimale per accendere un PC via Wake-on-LAN direttamente da un NAS QNAP, senza Docker o Python.

## 🎯 Funzionalità

- Pagina web con bottone "Accendi PC"
- Verifica stato PC (ping)
- Funziona da qualsiasi dispositivo in rete (telefono, tablet, altro PC)
- Si avvia automaticamente al boot del NAS

## 📋 Requisiti

- NAS QNAP con QTS
- Accesso SSH al NAS
- PC con Wake-on-LAN abilitato nel BIOS/UEFI
- PC collegato via cavo Ethernet (WOL non funziona via WiFi)

## 🚀 Installazione

### 1. Prepara i file sul NAS

```bash
# Connettiti via SSH
ssh admin@192.168.1.2

# Crea la cartella
mkdir -p /share/CACHEDEV1_DATA/wol/cgi-bin

# Copia i file (o creali con vi/nano)
```

### 2. Crea index.html

```bash
cat > /share/CACHEDEV1_DATA/wol/index.html << 'EOF'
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
EOF
```

### 3. Crea wake.cgi

**IMPORTANTE**: Modifica `MAC_ADDRESS` con il MAC del tuo PC e `PC_IP` con l'IP del tuo PC.

```bash
cat > /share/CACHEDEV1_DATA/wol/cgi-bin/wake.cgi << 'EOF'
#!/bin/sh
echo "Content-Type: text/plain"
echo ""

# === CONFIGURAZIONE ===
MAC_ADDRESS="58:47:CA:7C:BD:1B"    # <-- MODIFICA CON IL MAC DEL TUO PC
PC_IP="192.168.1.100"              # <-- MODIFICA CON L'IP DEL TUO PC
# ======================

ACTION=$(echo "$QUERY_STRING" | sed 's/action=//')

if [ "$ACTION" = "wake" ]; then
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
EOF

chmod +x /share/CACHEDEV1_DATA/wol/cgi-bin/wake.cgi
```

### 4. Configura autorun.sh

```bash
# Monta la partizione flash
/etc/init.d/init_disk.sh mount_flash_config

# Crea autorun.sh
cat > /tmp/nasconfig_tmp/autorun.sh << 'EOF'
#!/bin/sh
# WOL Server - Avvia thttpd per Wake-on-LAN
sleep 15
/usr/local/sbin/_thttpd_ -p 9090 -d /share/CACHEDEV1_DATA/wol -c '**.cgi' -nor -u admin &
EOF

# Rendi eseguibile
chmod +x /tmp/nasconfig_tmp/autorun.sh

# Smonta (salva le modifiche)
/etc/init.d/init_disk.sh umount_flash_config
```

### 5. Abilita autorun nel pannello QNAP

1. Vai in **Control Panel** → **Hardware** → **General**
2. Abilita **"Run user defined startup processes (autorun.sh)"**
3. Salva

### 6. Avvia il server (o riavvia il NAS)

```bash
# Avvio manuale (per test)
/usr/local/sbin/_thttpd_ -p 9090 -d /share/CACHEDEV1_DATA/wol -c '**.cgi' -nor -u admin &
```

## 🌐 Utilizzo

Apri nel browser (da qualsiasi dispositivo in rete):

```
http://IP_DEL_NAS:9090
```

Esempio: `http://192.168.1.2:9090`

## 🔧 Troubleshooting

### Il PC non si accende

1. **Verifica WOL nel BIOS**: Deve essere abilitato (Wake on LAN / Wake on PCI-E)
2. **Usa cavo Ethernet**: WOL non funziona via WiFi
3. **Verifica MAC address**: Controlla con `ipconfig /all` su Windows
4. **Driver scheda di rete**: In Gestione dispositivi → Scheda di rete → Proprietà → Risparmio energia → abilita "Consenti al dispositivo di riattivare il computer"

### ether-wake non trovato

Su alcune versioni QTS, `ether-wake` potrebbe essere rimosso. Alternative:
- Cerca in `/opt/sbin/ether-wake` (se hai Entware)
- Installa Entware: `opkg install ether-wake`

### thttpd non si avvia

Verifica che il percorso sia corretto:
```bash
ls -la /usr/local/sbin/_thttpd_
```

Se non esiste, cerca alternative:
```bash
find / -name "*thttpd*" 2>/dev/null
find / -name "*httpd*" -type f 2>/dev/null
```

## 📁 Struttura File sul NAS

```
/share/CACHEDEV1_DATA/wol/
├── index.html          # Pagina web
└── cgi-bin/
    └── wake.cgi        # Script CGI

/tmp/nasconfig_tmp/autorun.sh   # Script avvio automatico (nella flash)
```

## 🔒 Sicurezza

Questo server è pensato per uso **interno alla LAN**. Non esporre la porta 9090 su Internet senza protezione.

## 📄 Licenza

MIT License
