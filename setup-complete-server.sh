#!/bin/bash

# Complete MikroTik VPN Server Setup (Like Your Friend's)
# This recreates the exact setup your friend has

echo "=== Complete MikroTik VPN Server Setup ==="
echo "Recreating your friend's exact setup..."
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo "Please run as root (use sudo)"
    exit 1
fi

# Get server IP
echo "Enter your server's public IP address:"
read SERVER_IP

if [ -z "$SERVER_IP" ]; then
    echo "Error: Server IP is required"
    exit 1
fi

echo "Setting up server with IP: $SERVER_IP"

# Update configuration files with server IP
echo "Updating configuration files..."
sed -i "s/YOUR_VPN_SERVER_IP/$SERVER_IP/g" docker-compose-complete.yml
sed -i "s/YOUR_VPN_SERVER_IP/$SERVER_IP/g" setup-ros6-bulletproof.rsc
sed -i "s/YOUR_VPN_SERVER_IP/$SERVER_IP/g" nginx-complete.conf

# Create directories
echo "Creating directories..."
mkdir -p clients/yourrouter
mkdir -p php-scripts
mkdir -p logs

# Generate certificates
echo "Generating certificates..."
if [ ! -d "openvpn-certs" ] || [ ! -f "openvpn-certs/ca.crt" ]; then
    chmod +x generate-keys.sh
    ./generate-keys.sh
fi

# Copy certificates to clients directory
echo "Setting up certificate downloads..."
cp openvpn-certs/ca.crt clients/yourrouter/
cp openvpn-certs/client1.crt clients/yourrouter/yourrouter.crt
cp openvpn-certs/client1.key clients/yourrouter/yourrouter.key

# Set permissions
chmod 644 clients/yourrouter/*
chmod 755 php-scripts/*.php

# Start services
echo "Starting services..."
docker-compose -f docker-compose-complete.yml up -d

# Wait for services
echo "Waiting for services to start..."
sleep 15

# Check if services are running
if docker-compose -f docker-compose-complete.yml ps | grep -q "Up"; then
    echo ""
    echo "=== Complete Setup Successful! ==="
    echo ""
    echo "Your MikroTik router can now connect using:"
    echo "- Server IP: $SERVER_IP"
    echo "- Port: 1194 (UDP)"
    echo "- Username: yourrouter"
    echo "- Password: (empty)"
    echo ""
    echo "Certificate download URLs:"
    echo "- CA: http://$SERVER_IP/clients/yourrouter/ca.crt"
    echo "- Client: http://$SERVER_IP/clients/yourrouter/yourrouter.crt"
    echo "- Key: http://$SERVER_IP/clients/yourrouter/yourrouter.key"
    echo ""
    echo "Remote access will be available at:"
    echo "- Winbox: $SERVER_IP:8280"
    echo "- WebFig: http://$SERVER_IP:8340"
    echo "- SSH: $SERVER_IP:22112"
    echo "- API: $SERVER_IP:9280"
    echo "- API-SSL: $SERVER_IP:9281"
    echo ""
    echo "Upload setup-ros6-bulletproof.rsc to your MikroTik router"
    echo "Then run: /import setup-ros6-bulletproof.rsc"
    echo ""
    echo "The script will:"
    echo "1. Download certificates automatically"
    echo "2. Create VPN connection"
    echo "3. Verify IP assignment (10.8.0.122)"
    echo "4. Configure services"
    echo "5. Clean up files"
    echo ""
    echo "Just like your friend's setup! 🎉"
    echo ""
    echo "To view logs: docker-compose -f docker-compose-complete.yml logs -f"
    echo "To stop services: docker-compose -f docker-compose-complete.yml down"
else
    echo "Error: Failed to start services"
    echo "Check logs with: docker-compose -f docker-compose-complete.yml logs"
    exit 1
fi
