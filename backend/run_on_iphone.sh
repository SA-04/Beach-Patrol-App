#!/bin/bash
set -e

cd /Users/sajidalam/Desktop/ENGR489/Artifact/beach_patrol_app

echo "🔍 Auto-detecting Mac IP address..."
MAC_IP=$(ipconfig getifaddr en0)

if [ -z "$MAC_IP" ]; then
    echo "❌ Could not detect IP. Are you connected to WiFi?"
    exit 1
fi

echo "✅ Detected IP: $MAC_IP"
echo "🚀 Deploying to iPhone with IP: $MAC_IP"

flutter install -d 00008030-001D34DC1120802E --dart-define=API_HOST=$MAC_IP

echo ""
echo "✅ Deployment complete!"
echo "📱 Open Beach Patrol app on your iPhone"
echo "🌐 Server: http://$MAC_IP:8000"

