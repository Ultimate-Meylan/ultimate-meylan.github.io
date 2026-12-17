#!/usr/bin/env bash
# First hardening of a fresh Debian server. Safe to run again.
#
# Usage, as root:  bash harden.sh <admin-user>
#
# - creates <admin-user> with passwordless sudo and root's current SSH keys
# - SSH: keys only, no root login
# - firewall: only SSH, HTTP and HTTPS come in
# - fail2ban on SSH, automatic security updates (reboots at 04:30 if needed)
#
# Keep your current session open until you have logged in as <admin-user>.
set -euo pipefail

die() { echo "ERROR: $*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "run as root"
[[ $# -eq 1 ]] || die "usage: $0 <admin-user>"
admin=$1
[[ $admin =~ ^[a-z][a-z0-9-]{0,31}$ && $admin != root ]] || die "invalid user name: $admin"
# shellcheck source=/dev/null
. /etc/os-release
[[ $ID == debian ]] || die "Debian only (found $ID)"

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get -y upgrade
apt-get -y install sudo openssh-server ufw fail2ban python3-systemd unattended-upgrades

echo "== Admin user"
if ! id "$admin" &>/dev/null; then
    adduser --disabled-password --gecos "" "$admin"
fi
usermod -aG sudo "$admin"
home=$(getent passwd "$admin" | cut -d: -f6)
keys=$home/.ssh/authorized_keys
if [[ ! -s $keys ]]; then
    [[ -s /root/.ssh/authorized_keys ]] || die "no SSH key in /root/.ssh/authorized_keys"
    install -d -m 700 -o "$admin" -g "$admin" "$home/.ssh"
    install -m 600 -o "$admin" -g "$admin" /root/.ssh/authorized_keys "$keys"
fi
# Never close root and password login without a usable key for the admin.
ssh-keygen -l -f "$keys" >/dev/null || die "no valid SSH key in $keys"

# The account has no password, so sudo must not ask for one.
echo "$admin ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/90-$admin"
chmod 440 "/etc/sudoers.d/90-$admin"
visudo -cf "/etc/sudoers.d/90-$admin"

echo "== Firewall"
# Ports published by Docker bypass ufw: only Caddy may publish ports.
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443
ufw --force enable

echo "== SSH"
# sshd keeps the first value it reads, hence the 00- prefix.
conf=/etc/ssh/sshd_config.d/00-hardening.conf
cat > "$conf" <<'CONF'
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
X11Forwarding no
MaxAuthTries 4
CONF
mkdir -p /run/sshd
if ! sshd -t; then
    rm -f "$conf"
    die "invalid sshd configuration, SSH left unchanged"
fi
effective=$(sshd -T)
for setting in "permitrootlogin no" "passwordauthentication no"; do
    if ! grep -qx "$setting" <<< "$effective"; then
        rm -f "$conf"
        die "'$setting' is overridden elsewhere, SSH left unchanged"
    fi
done
systemctl reload ssh

echo "== fail2ban"
cat > /etc/fail2ban/jail.local <<'CONF'
[sshd]
enabled = true
backend = systemd
maxretry = 5
bantime = 1h
CONF
systemctl enable fail2ban
systemctl restart fail2ban

echo "== Automatic security updates"
cat > /etc/apt/apt.conf.d/20auto-upgrades <<'CONF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
CONF
cat > /etc/apt/apt.conf.d/52unattended-upgrades-local <<'CONF'
Unattended-Upgrade::Automatic-Reboot "true";
Unattended-Upgrade::Automatic-Reboot-Time "04:30";
CONF
systemctl enable --now unattended-upgrades

echo
echo "Done. Before closing this session, check from another terminal:"
echo "  ssh $admin@<server> sudo true"
