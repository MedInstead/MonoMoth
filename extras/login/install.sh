#!/bin/bash
# Run as root by install.sh: puts the helper in place. install.sh <user>
set -e; H=$(cd "$(dirname "$0")" && pwd); [[ $1 =~ ^[a-z_][a-z0-9_-]*$ ]] && id "$1" >/dev/null || exit 1
install -D -o root -g root -m 755 "$H/rice-login" /usr/local/libexec/rice-login
[ -f /etc/rice-login.conf ] || install -o root -g root -m 644 /dev/null /etc/rice-login.conf
for l in "halo Gothic-Sigil 32" "aero Aero-Glass 32"; do grep -qxF "$l" /etc/rice-login.conf || echo "$l" >> /etc/rice-login.conf; done
t=$(mktemp); echo "$1 ALL=(root) NOPASSWD: /usr/local/libexec/rice-login" > "$t"; visudo -cqf "$t"; install -o root -g root -m 440 "$t" /etc/sudoers.d/rice-login; rm "$t"
