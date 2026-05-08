#!/bin/bash

# 🤖 Simple Telegram Bot Starter
cd /home/fablab5/Desktop/SiteSentry_Project

echo ""
echo "╔══════════════════════════════════════════════════════╗"
echo "║                                                      ║"
echo "║     🤖 SiteSentry Telegram Bot (Standalone) 🤖       ║"
echo "║                                                      ║"
echo "╚══════════════════════════════════════════════════════╝"
echo ""
echo "✅ Starting Telegram bot..."
echo "📱 Messages will appear on your Telegram phone"
echo "⏰ Status reports: Every 5 minutes"
echo "🎯 Detection alerts: Random intervals (for demo)"
echo ""
echo "Press Ctrl+C to stop"
echo ""

python3 telegram_bot_standalone.py
