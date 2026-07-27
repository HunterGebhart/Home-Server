#!/bin/bash

# Check for root privileges
if [ "$EUID" -ne 0 ]; then
    echo "This script must be run as root. Use sudo."
    exit 1
fi

#Generate report and check system health & stats
REPORT="/home/grekk/logs/$(date +%F).txt"
echo -e "Now executing daily maintenance for $(date)...\n"
echo -e "[DAILY MAINTENANCE FOR $(date)]\n" > $REPORT

echo -e "\n--- [MEMORY USAGE] ---\n" >> $REPORT
echo -e "[ ! ]Checking memory usage with [free]...\n"
free -h >> $REPORT

echo -e "\n--- [DISK USAGE] ---\n" >> $REPORT
echo -e "[ ! ] Checking disk usage with [df]...\n"
df -h >> $REPORT

echo -e "\n--- [UPTIME] ---\n" >> $REPORT
echo -e "[ ! ] Checking uptime with [uptime]...\n"
uptime >> $REPORT

echo -e "\n--- [CPU & PROCESSES] ---\n" >> $REPORT
echo -e "[ ! ] Checking CPU & Processes with [top]...\n"
top -bn1 | head -12 >> $REPORT

#antivirus and rootkit scan
echo -e "\n--- [FAIL2BAN] ---\n" >> $REPORT
echo -e "[ ! ] Checking fail2ban status...\n"
fail2ban-client status  sshd >> $REPORT
echo -e "[ ! ] Running Lynis audit...\n"
lynis audit system --cronjob -q
echo -e "\n--- [CLAMAV] ---\n" >> $REPORT
echo -e "[ ! ] Performing clamAV scan...\n"
clamscan -r /home | tail -n 12 >> $REPORT

#Update and clean system
echo -e "[ ! ] Checking for system updates...\n"
apt update
apt upgrade -y
echo -e "[ ! ] Cleaning file system...\n"
apt autoremove -y
apt autoclean
echo -e "[ ! ] Restarting outdated services...\n"
needrestart -r a
find /var/log -name "*.log" -mtime +30 -delete

#mail to server owner and print to stdout
echo -e "[ ! ] Emailing report...\n"
printf "Subject: Daily Maintenance Report\nTo: huntergebhart@icloud.com\nDate: %s\n\n%s" "$(date -R)" "$(cat $REPORT)" | msmtp huntergebhart@icloud.com
echo $?
echo -e "Generating report in 5 seconds...\n"
sleep 5
cat $REPORT
