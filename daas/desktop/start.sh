#!/usr/bin/env bash
set -euo pipefail

# Start minimal services needed for Xfce + xrdp
if [ -x /etc/init.d/dbus ]; then
  /etc/init.d/dbus start || true
fi

# Ensure permissions
chown guac:guac /home/guac/.xsession || true

# Start xrdp session manager in background
/usr/sbin/xrdp-sesman --nodaemon &

# Start xrdp in foreground (so container keeps running)
/usr/sbin/xrdp --nodaemon
