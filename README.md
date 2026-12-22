# linux-server-hardening

A practical hardening checklist for a new Linux web server, plus **`audit.sh`, a read-only script** that reports what is already done and what is missing. It changes nothing on the server.

Works on Ubuntu/Debian and RHEL-family systems (AlmaLinux, Rocky).

## Run the audit

```bash
curl -O https://raw.githubusercontent.com/Arootinshahbazian/linux-server-hardening/main/audit.sh
less audit.sh          # always read a script before running it as root
sudo bash audit.sh
```

It checks SSH settings, the firewall, fail2ban, pending security updates, UID-0 and empty-password accounts, listening services, world-writable files and time sync.

## The checklist

Do these in order, and keep a second SSH session open while changing SSH or the firewall so you can't lock yourself out.

1. **Updates first**: install pending updates and enable automatic security updates.
   → [unattended-upgrades on Ubuntu and Debian](https://arootinshahbazi.com/en/automatic-security-updates-unattended-upgrades-ubuntu-debian/)
2. **A named admin user** with sudo; don't work as root.
   → [Linux users and groups, safely](https://arootinshahbazi.com/en/linux-users-groups-create-lock-remove-safely/)
3. **Key-only SSH**: `PasswordAuthentication no`, `PermitRootLogin prohibit-password` or `no`, `MaxAuthTries 3`.
   → [Key-Only SSH Login: Harden sshd_config Without Locking Yourself Out](https://arootinshahbazi.com/en/key-only-ssh-login-harden-sshd-config/)
4. **Default-deny firewall**: allow only SSH, HTTP/HTTPS and what you really need.
   → [nftables basics](https://arootinshahbazi.com/en/nftables-basics/) · [reviewing iptables rules](https://arootinshahbazi.com/en/iptables-list-rules-counters-en/)
5. **fail2ban** for SSH and web logins.
6. **Check from outside** what is actually open.
   → [Checking your own server's open ports with nmap](https://arootinshahbazi.com/en/nmap-open-ports-own-server-audit-en/)
7. **Web file permissions**: no `777`; files 644, folders 755, owned by the site user.
   → [chmod, chown and umask without 777](https://arootinshahbazi.com/en/linux-web-directory-permissions-chmod-chown-umask/)
8. **PHP hardening**: `display_errors Off`, `open_basedir`, `disable_functions`.
   → [PHP hardening settings](https://arootinshahbazi.com/en/php-hardening-display-errors-open-basedir-disable-functions/)
9. **Watch sensitive files** with auditd.
   → [auditd file watch rules](https://arootinshahbazi.com/en/linux-auditd-file-watch-rules/)
10. **Off-site, tested backups.**
    → [rclone-offsite-backup](https://github.com/Arootinshahbazian/rclone-offsite-backup)
11. **A full audit** with Lynis, then fix by priority.
    → [Linux Server Security Audit With Lynis](https://arootinshahbazi.com/en/lynis-security-audit/)

## License

MIT. Need a server hardened or audited? [arootinshahbazi.com/en/services](https://arootinshahbazi.com/en/services/)
