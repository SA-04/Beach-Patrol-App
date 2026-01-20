#!/bin/bash

# Get Mac's current IP address on WiFi
MAC_IP=$(ipconfig getifaddr en0)

if [ -z "$MAC_IP" ]; then
  echo "❌ Error: Could not detect Mac IP address"
  echo "Make sure you're connected to WiFi"
  exit 1
fi

echo "✅ Detected Mac IP: $MAC_IP"
echo "🚀 Running app on iPhone with API: http://$MAC_IP:8000/api/v1"
echo ""

# Run Flutter with the IP address as a build-time constant
flutter run -d 00008030-001D34DC1120802E --dart-define=API_HOST=$MAC_IP
