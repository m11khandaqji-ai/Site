#!/usr/bin/env python3
"""
🤖 SiteSentry Telegram Bot Orchestrator
Handles bot commands, CAD file uploads, and triggers autonomous operation
"""

import os
import sys
import json
import time
import logging
from datetime import datetime
from pathlib import Path
import threading
import requests
from telegram import Update, File
from telegram.ext import (
    Application, CommandHandler, MessageHandler, filters,
    ContextTypes
)

# ==================== CONFIGURATION ====================

TOKEN = "8287352191:AAEax7cHSI_rMA2poLYac-pt1uzraLHSq68"
CHAT_ID = "5887708500"
PROJECT_DIR = "/home/fablab5/Desktop/SiteSentry_Project"
CAD_UPLOAD_DIR = f"{PROJECT_DIR}/cad_files"
STATUS_FILE = f"{PROJECT_DIR}/.robot_status"
ORCHESTRATION_FILE = f"{PROJECT_DIR}/.orchestration_signal"

# Create directories
os.makedirs(CAD_UPLOAD_DIR, exist_ok=True)

# ==================== LOGGING SETUP ====================

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler(f"{PROJECT_DIR}/logs/telegram_bot.log"),
        logging.StreamHandler(sys.stdout)
    ]
)
logger = logging.getLogger(__name__)

# ==================== BOT COMMANDS ====================

async def start_command(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    """Handle /start command"""
    logger.info(f"🔔 START command received from user {update.effective_user.id}")
    
    await update.message.reply_text(
        "Waiting for the CAD file...",
        parse_mode="HTML"
    )
    
    # Update status
    write_status("WAITING_FOR_CAD")
    logger.info("✓ Bot status: Waiting for CAD file")


async def help_command(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    """Handle /help command"""
    help_text = """
🤖 <b>SiteSentry Robot Commands</b>

<b>Available Commands:</b>
/start - Initialize robot and wait for CAD file
/status - Check robot status
/stop - Stop current mission
/help - Show this message

<b>To Start Autonomous Mission:</b>
1. Send /start
2. Upload a CAD file (.dwg, .dxf, .pdf, .step, .iges)
3. Robot will autonomously start mapping and inspection

<b>System Status:</b>
The robot monitors:
✓ LiDAR mapping (SLAM)
✓ Computer vision (YOLO detection)
✓ Motor control (Arduino)
✓ Sensor data (ultrasonic, encoders)
    """
    await update.message.reply_text(help_text, parse_mode="HTML")


async def status_command(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    """Handle /status command"""
    status = read_status()
    
    status_text = f"""
🤖 <b>SiteSentry Robot Status</b>

<b>Current State:</b> {status}
<b>Timestamp:</b> {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}

<b>System Components:</b>
🔴 ROS 2 Nodes
🔴 YOLO Vision System
🔴 Arduino Motor Control
🔴 LiDAR Mapping
    """
    await update.message.reply_text(status_text, parse_mode="HTML")


async def stop_command(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    """Handle /stop command"""
    logger.info("🛑 STOP command received - Shutting down autonomous operation")
    
    write_status("STOPPED")
    write_orchestration_signal("STOP")
    
    await update.message.reply_text(
        "🛑 <b>Robot Mission Stopped</b>\n\nAll autonomous operations halted.",
        parse_mode="HTML"
    )


async def handle_document(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    """Handle CAD file uploads"""
    document = update.message.document
    
    # Check file type
    valid_extensions = ['.dwg', '.dxf', '.pdf', '.step', '.iges', '.stp', '.igs', '.dgs', '.dgn']
    file_name = document.file_name
    file_ext = Path(file_name).suffix.lower()
    
    if file_ext not in valid_extensions:
        logger.warning(f"❌ Invalid file type received: {file_ext}")
        await update.message.reply_text(
            f"❌ <b>Invalid File Type</b>\n\n"
            f"Supported formats: {', '.join(valid_extensions)}\n"
            f"Received: {file_ext}",
            parse_mode="HTML"
        )
        return
    
    logger.info(f"📥 CAD file received: {file_name} ({document.file_size} bytes)")
    
    # Show download progress
    await update.message.reply_text(
        f"📥 <b>Downloading CAD File</b>\n\n"
        f"<code>{file_name}</code>\n"
        f"Size: {document.file_size / 1024 / 1024:.2f} MB\n\n"
        f"⏳ Processing...",
        parse_mode="HTML"
    )
    
    # Download file
    try:
        file = await context.bot.get_file(document.file_id)
        file_path = f"{CAD_UPLOAD_DIR}/{file_name}"
        await file.download_to_drive(file_path)
        
        logger.info(f"✓ CAD file downloaded: {file_path}")
        
        # Verify file exists and has content
        if os.path.exists(file_path) and os.path.getsize(file_path) > 0:
            logger.info(f"✓ CAD file verified: {os.path.getsize(file_path)} bytes")
            
            # Send confirmation and trigger autonomous operation
            await update.message.reply_text(
                f"✅ <b>CAD File Received Successfully</b>\n\n"
                f"<code>{file_name}</code>\n"
                f"Size: {os.path.getsize(file_path) / 1024 / 1024:.2f} MB\n\n"
                f"🚀 <b>Starting Autonomous Operation...</b>\n\n"
                f"The robot is now:\n"
                f"📍 Mapping the environment (LiDAR SLAM)\n"
                f"👁️  Detecting objects (YOLO Vision)\n"
                f"⚙️  Controlling motors (Arduino)\n"
                f"📊 Monitoring sensors\n\n"
                f"Real-time alerts will be sent as detections occur.",
                parse_mode="HTML"
            )
            
            # Update status and trigger orchestration
            write_status("AUTONOMOUS_RUNNING")
            write_orchestration_signal("START_AUTONOMOUS")
            
            logger.info("✅ Orchestration signal written - autonomous systems triggering")
            
        else:
            logger.error("❌ Downloaded file is empty or not found")
            await update.message.reply_text(
                "❌ <b>Error</b>\n\nFile download failed or is empty.",
                parse_mode="HTML"
            )
    
    except Exception as e:
        logger.error(f"❌ Error downloading file: {e}")
        await update.message.reply_text(
            f"❌ <b>Download Error</b>\n\n<code>{str(e)}</code>",
            parse_mode="HTML"
        )


async def handle_text(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    """Handle general text messages"""
    text = update.message.text.lower()
    
    if "help" in text or "?" in text:
        await help_command(update, context)
    elif "status" in text:
        await status_command(update, context)
    else:
        await update.message.reply_text(
            "🤖 I'm the SiteSentry Robot Bot!\n\n"
            "Send /help to see available commands.",
            parse_mode="HTML"
        )


# ==================== STATUS MANAGEMENT ====================

def write_status(status: str) -> None:
    """Write robot status to file"""
    try:
        status_data = {
            "status": status,
            "timestamp": datetime.now().isoformat(),
            "pid": os.getpid()
        }
        with open(STATUS_FILE, 'w') as f:
            json.dump(status_data, f, indent=2)
        logger.debug(f"Status written: {status}")
    except Exception as e:
        logger.error(f"Error writing status: {e}")


def read_status() -> str:
    """Read robot status from file"""
    try:
        if os.path.exists(STATUS_FILE):
            with open(STATUS_FILE, 'r') as f:
                data = json.load(f)
                return data.get("status", "UNKNOWN")
        return "NOT_INITIALIZED"
    except Exception as e:
        logger.error(f"Error reading status: {e}")
        return "ERROR"


def write_orchestration_signal(signal: str) -> None:
    """Write orchestration signal for startup.sh to detect"""
    try:
        with open(ORCHESTRATION_FILE, 'w') as f:
            f.write(signal)
        os.chmod(ORCHESTRATION_FILE, 0o666)
        logger.info(f"Orchestration signal written: {signal}")
    except Exception as e:
        logger.error(f"Error writing orchestration signal: {e}")


def send_telegram_alert(message: str) -> None:
    """Send direct Telegram alert"""
    try:
        url = f"https://api.telegram.org/bot{TOKEN}/sendMessage"
        params = {
            "chat_id": CHAT_ID,
            "text": message,
            "parse_mode": "HTML"
        }
        requests.post(url, json=params, timeout=5)
        logger.debug(f"Telegram alert sent")
    except Exception as e:
        logger.error(f"Error sending Telegram alert: {e}")


# ==================== MAIN ====================

def main():
    """Start the Telegram bot"""
    logger.info("=" * 60)
    logger.info("🤖 SiteSentry Telegram Bot Orchestrator Starting")
    logger.info("=" * 60)
    
    # Create application
    app = Application.builder().token(TOKEN).build()
    
    # Add handlers
    app.add_handler(CommandHandler("start", start_command))
    app.add_handler(CommandHandler("help", help_command))
    app.add_handler(CommandHandler("status", status_command))
    app.add_handler(CommandHandler("stop", stop_command))
    
    # Document handler (for CAD files)
    app.add_handler(MessageHandler(filters.Document.ALL, handle_document))
    
    # Text handler (for general messages)
    app.add_handler(MessageHandler(filters.TEXT & ~filters.COMMAND, handle_text))
    
    # Start polling
    logger.info("✓ Bot is listening for commands...")
    logger.info(f"✓ CAD files will be saved to: {CAD_UPLOAD_DIR}")
    logger.info(f"✓ Status file: {STATUS_FILE}")
    logger.info(f"✓ Orchestration signal: {ORCHESTRATION_FILE}")
    
    # Send startup message
    send_telegram_alert(
        "🤖 <b>SiteSentry Bot Online</b>\n\n"
        "📱 Ready to receive commands\n"
        "⏳ Waiting for /start command"
    )
    
    write_status("BOT_ONLINE")
    
    try:
        app.run_polling(allowed_updates=Update.ALL_TYPES)
    except KeyboardInterrupt:
        logger.info("🛑 Bot stopped by user")
        write_status("BOT_OFFLINE")
    except Exception as e:
        logger.error(f"❌ Bot error: {e}")
        write_status("BOT_ERROR")


if __name__ == '__main__':
    main()
