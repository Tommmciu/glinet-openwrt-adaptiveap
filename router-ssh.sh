#!/bin/bash
# Helper script to SSH into router using credentials from .env

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Load environment variables
if [ -f "$SCRIPT_DIR/.env" ]; then
    source "$SCRIPT_DIR/.env"
else
    echo "Error: .env file not found!"
    exit 1
fi

# Check if command is provided
COMMAND="$@"
if [ -z "$COMMAND" ]; then
    echo "Usage: $0 <command>"
    echo "Example: $0 \"uname -a\""
    exit 1
fi

# Use expect to handle SSH with password
expect << EOF
set timeout 10
spawn ssh -o StrictHostKeyChecking=no ${ROUTER_USER}@${ROUTER_IP} $COMMAND
expect {
    "password:" {
        send "${ROUTER_PASS}\r"
        expect eof
    }
    timeout {
        puts "Connection timeout"
        exit 1
    }
    eof
}
EOF
