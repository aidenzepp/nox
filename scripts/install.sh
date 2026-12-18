#!/bin/sh
# Installs Nox (menu app and programs), then turns on the schedule.
set -e
cd "$(dirname "$0")/.."
mkdir -p "$HOME/Library/LaunchAgents"
./menubar/build.sh
"$HOME/Library/Application Support/nox/bin/nox" install
