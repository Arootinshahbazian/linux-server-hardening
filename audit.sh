#!/usr/bin/env bash
# Read-only security audit for a Linux server. It changes nothing; it only reports.
# Usage: sudo ./audit.sh
set -u

PASS=0; WARN=0
ok()   { printf '  \e[32m[OK]\e[0m   %s\n' "$*"; PASS=$((PASS+1)); }
warn() { printf '  \e[33m[WARN]\e[0m %s\n' "$*"; WARN=$((WARN+1)); }
hdr()  { printf '\n\e[1m%s\e[0m\n' "$*"; }

[ "$(id -u)" -eq 0 ] || { echo "Run as root (sudo) so all checks can read their files."; exit 1; }

sshd_val() { sshd -T 2>/dev/null | awk -v k="$1" '$1==k{print $2; exit}'; }

hdr "SSH"
[ "$(sshd_val permitrootlogin)" = "no" ] || [ "$(sshd_val permitrootlogin)" = "prohibit-password" ] \
  && ok "Root login: $(sshd_val permitrootlogin)" || warn "PermitRootLogin is '$(sshd_val permitrootlogin)'"
[ "$(sshd_val passwordauthentication)" = "no" ] \
  && ok "Password authentication disabled" || warn "PasswordAuthentication is enabled (use keys only)"
[ "$(sshd_val maxauthtries)" -le 4 ] 2>/dev/null \
  && ok "MaxAuthTries $(sshd_val maxauthtries)" || warn "MaxAuthTries is $(sshd_val maxauthtries) (4 or less recommended)"

hdr "Firewall"
if command -v nft >/dev/null && nft list ruleset 2>/dev/null | grep -q 'policy drop'; then
  ok "nftables has a default-drop policy"
elif command -v ufw >/dev/null && ufw status | grep -q 'Status: active'; then
  ok "ufw is active"
elif command -v firewall-cmd >/dev/null && firewall-cmd --state 2>/dev/null | grep -q running; then
  ok "firewalld is running"
elif iptables -S 2>/dev/null | grep -q -- '-P INPUT DROP'; then
  ok "iptables INPUT policy is DROP"
else
  warn "No active firewall with a default-deny policy found"
fi

hdr "Brute-force protection"
if systemctl is-active --quiet fail2ban 2>/dev/null; then
  ok "fail2ban is running ($(fail2ban-client status 2>/dev/null | awk -F: '/Jail list/{gsub(/^[ \t]+/,"",$2);print $2}'))"
else
  warn "fail2ban is not running"
fi

hdr "Updates"
if [ -f /etc/debian_version ]; then
  dpkg -l unattended-upgrades 2>/dev/null | grep -q '^ii' \
    && ok "unattended-upgrades installed" || warn "unattended-upgrades not installed"
  [ -f /var/run/reboot-required ] && warn "Reboot required after updates" || ok "No pending reboot"
  n=$(apt list --upgradable 2>/dev/null | grep -c security || true)
  [ "$n" -eq 0 ] && ok "No pending security updates" || warn "$n security updates pending"
elif command -v dnf >/dev/null; then
  systemctl is-enabled --quiet dnf-automatic.timer 2>/dev/null \
    && ok "dnf-automatic enabled" || warn "dnf-automatic not enabled"
  n=$(dnf -q updateinfo list --security 2>/dev/null | wc -l)
  [ "$n" -eq 0 ] && ok "No pending security updates" || warn "$n security updates pending"
fi

hdr "Accounts"
uid0=$(awk -F: '$3==0{print $1}' /etc/passwd | tr '\n' ' ')
[ "$uid0" = "root " ] && ok "Only root has UID 0" || warn "Accounts with UID 0: $uid0"
empty=$(awk -F: '$2==""{print $1}' /etc/shadow | tr '\n' ' ')
[ -z "$empty" ] && ok "No accounts with empty passwords" || warn "Empty passwords: $empty"

hdr "Listening services (check each one is expected)"
ss -tulpnH 2>/dev/null | awk '{print "  " $1, $5, $7}' | sed 's/users:((//; s/,pid.*//' | sort -u

hdr "File permissions"
ww=$(find /var/www /home -xdev -type f -perm -0002 2>/dev/null | head -n 5)
[ -z "$ww" ] && ok "No world-writable files under /var/www or /home" || warn "World-writable files (first 5):
$ww"
[ "$(stat -c %a /etc/shadow)" -le 640 ] && ok "/etc/shadow mode $(stat -c %a /etc/shadow)" || warn "/etc/shadow mode is $(stat -c %a /etc/shadow)"

hdr "Time sync"
timedatectl show -p NTPSynchronized --value 2>/dev/null | grep -q yes \
  && ok "Clock is NTP-synchronized" || warn "Clock is not NTP-synchronized"

printf '\n\e[1mResult:\e[0m %d OK, %d warnings\n' "$PASS" "$WARN"
