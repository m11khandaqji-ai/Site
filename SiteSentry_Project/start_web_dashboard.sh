#!/bin/bash

# 📊 Simple Web Dashboard Starter
cd /home/fablab5/Desktop/SiteSentry_Project

echo ""
echo "╔══════════════════════════════════════════════════════╗"
echo "║                                                      ║"
echo "║     📊 SiteSentry Web Dashboard (Standalone) 📊      ║"
echo "║                                                      ║"
echo "╚══════════════════════════════════════════════════════╝"
echo ""
echo "✅ Starting web server..."
echo "🌐 Open your browser and go to:"
echo ""
echo "   👉 http://localhost:8080/web_dashboard.html"
echo ""
echo "Press Ctrl+C to stop"
echo ""

python3 -m http.server 8080
