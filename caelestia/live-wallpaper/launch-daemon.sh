#!/bin/bash
# Quick launcher for live wallpaper daemon (for testing)

cd "$(dirname "$0")"

# Set up Python path
export PYTHONPATH="/usr/lib/python3.14/site-packages:$PYTHONPATH"

# Run daemon
exec python3 live-wallpaper-daemon.py