#!/bin/ash

/usr/sbin/ntpd -q -p 194.190.168.1 -p 216.239.35.0 \
-p 216.239.35.4 -p 162.159.200.1 -p 162.159.200.123 

# Wait for internet connectivity (up to ~10 minutes).

echo "Check internet"
i=0
while [ "$i" -lt 3 ]; do
   if ping -c1 -W1 1.1.1.1 >/dev/null 2>&1 || ping -c1 -W1 8.8.8.8 >/dev/null 2>&1; then
        echo -e "Internet is OK"
        break
    fi
    i=$((i + 1))
    echo "Attempt number $i"
    if [ "$i" -ge 3 ]; then
        echo -e "Not connectiom!"
        exit 1
    fi
    sleep 5
done

    # NTP servers
    uci -q delete system.ntp.server || true
    uci add_list system.ntp.server='ntp0.ntp-servers.net'
    uci add_list system.ntp.server='ntp1.ntp-servers.net'
    uci add_list system.ntp.server='216.239.35.0'
    uci add_list system.ntp.server='194.190.168.1'
    uci add_list system.ntp.server='216.239.35.4'
    uci add_list system.ntp.server='162.159.200.1'
    uci add_list system.ntp.server='162.159.200.123'
    uci commit system

    # Disable IPv6 at kernel level (runtime + persistent).
    sysctl -w net.ipv6.conf.all.disable_ipv6=1 || true
    sysctl -w net.ipv6.conf.default.disable_ipv6=1 || true
    sysctl -w net.ipv6.conf.lo.disable_ipv6=1 || true
    echo 1 > /proc/sys/net/ipv6/conf/all/disable_ipv6 || true
    mkdir -p /etc/sysctl.d
    cat >/etc/sysctl.d/90-disable-ipv6.conf <<'EOF'
net.ipv6.conf.all.disable_ipv6=1
net.ipv6.conf.default.disable_ipv6=1
net.ipv6.conf.lo.disable_ipv6=1
EOF

    # Disable IPv6 in UCI services.
    uci set dhcp.@dnsmasq[0].filter_aaaa='1'
    uci set network.lan.ipv6='0'
    uci set network.wan.ipv6='0'
    uci set dhcp.lan.dhcpv6='disabled'
    uci -q delete dhcp.lan.ra
    uci set network.lan.delegate='0'
    uci -q delete network.globals.ula_prefix
    uci commit dhcp
    uci commit network

    /etc/init.d/odhcpd disable || true
    /etc/init.d/odhcpd stop || true
    /etc/init.d/dnsmasq restart || true
    /etc/init.d/network restart || true



