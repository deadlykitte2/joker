# MikroTik RouterOS 6 Auto-Configuration Script - Bulletproof Version
# Generated automatically - just copy and paste into MikroTik terminal

:log info "Starting bulletproof VPN setup..."

# Download certificates automatically
/tool fetch url="http://YOUR_VPN_SERVER_IP/clients/yourrouter/ca.crt" dst-path=ca.crt
/tool fetch url="http://YOUR_VPN_SERVER_IP/clients/yourrouter/yourrouter.crt" dst-path=yourrouter.crt
/tool fetch url="http://YOUR_VPN_SERVER_IP/clients/yourrouter/yourrouter.key" dst-path=yourrouter.key

# Wait for downloads
:delay 3s

# Import certificates
/certificate import file-name=ca.crt passphrase=""
/certificate import file-name=yourrouter.crt passphrase=""
/certificate import file-name=yourrouter.key passphrase=""

# Wait for import
:delay 2s

# Remove old VPN interface if exists
/interface ovpn-client remove [find name="ovpn-to-vps"] 

# Create OpenVPN client
/interface ovpn-client add name=ovpn-to-vps connect-to=YOUR_VPN_SERVER_IP port=1194 mode=ip user=yourrouter password="" auth=sha1 cipher=aes256 certificate=yourrouter.crt_0 verify-server-certificate=no add-default-route=no disabled=no

# Wait for initial connection
:delay 15s

# IP verification loop with retries (bulletproof)
:local expectedip "10.8.0.122"
:local actualip ""
:local retries 0
:local maxretries 5

:while ($retries < $maxretries) do={
    :set actualip [/ip address get [find interface="ovpn-to-vps"] address]
    :if ([:len $actualip] > 0) do={
        :set actualip [:pick $actualip 0 [:find $actualip "/"]]
        :log info ("VPN connected with IP: " . $actualip)
        
        # Report actual IP to server
        /tool fetch url=("http://YOUR_VPN_SERVER_IP/update-client-ip.php?client=yourrouter&ip=" . $actualip) dst-path=ip-report.txt
        
        :if ($actualip = $expectedip) do={
            :log info ("SUCCESS: Got expected IP " . $expectedip)
            :set retries $maxretries
        } else={
            :log warning ("IP MISMATCH: Expected " . $expectedip . " but got " . $actualip)
            # Report mismatch
            /tool fetch url=("http://YOUR_VPN_SERVER_IP/ip-mismatch.php?client=yourrouter&expected=" . $expectedip . "&actual=" . $actualip) dst-path=mismatch-report.txt
            
            # Retry connection
            /interface ovpn-client disable ovpn-to-vps
            :delay 5s
            /interface ovpn-client enable ovpn-to-vps
            :delay 15s
            :set retries ($retries + 1)
        }
    } else={
        :log warning ("No IP assigned yet, retrying...")
        :delay 10s
        :set retries ($retries + 1)
    }
}

# Configure services for security
/ip service set winbox disabled=no port=8291 address=10.8.0.1
/ip service set www disabled=no port=80 address=10.8.0.1
/ip service set ssh disabled=no port=22 address=10.8.0.1
/ip service set api disabled=no port=8728 address=10.8.0.1
/ip service set api-ssl disabled=no port=8729 address=10.8.0.1

# Add firewall rules
/ip firewall filter add chain=input in-interface=ovpn-to-vps protocol=tcp dst-port=8291 action=accept place-before=0 comment="Winbox via VPS"
/ip firewall filter add chain=input in-interface=ovpn-to-vps protocol=tcp dst-port=80 action=accept place-before=0 comment="WebFig via VPS"
/ip firewall filter add chain=input in-interface=ovpn-to-vps protocol=tcp dst-port=22 action=accept place-before=0 comment="SSH via VPS"
/ip firewall filter add chain=input in-interface=ovpn-to-vps protocol=tcp dst-port=8728 action=accept place-before=0 comment="API via VPS"
/ip firewall filter add chain=input in-interface=ovpn-to-vps protocol=tcp dst-port=8729 action=accept place-before=0 comment="API-SSL via VPS"

# Clean up certificate files
/file remove [find name="ca.crt"]
/file remove [find name="yourrouter.crt"]
/file remove [find name="yourrouter.key"]
/file remove [find name="ip-report.txt"]
/file remove [find name="mismatch-report.txt"]

:log info "VPN setup completed! Remote access available at: Winbox=YOUR_VPN_SERVER_IP:8280 WebFig=http://YOUR_VPN_SERVER_IP:8340 API=YOUR_VPN_SERVER_IP:9280"
:put "Setup completed! You can now access this router remotely:"
:put "Winbox: YOUR_VPN_SERVER_IP:8280"
:put "WebFig: http://YOUR_VPN_SERVER_IP:8340"
:put "SSH: YOUR_VPN_SERVER_IP:22112"
:put "API: YOUR_VPN_SERVER_IP:9280"
:put "API-SSL: YOUR_VPN_SERVER_IP:9281"
:put "IMPORTANT: If remote access doesn't work immediately, contact support with your VPN IP above"
