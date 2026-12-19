apt update || exit 1
apt upgrade || exit 1
apt install -y openvpn iptables iptables-persistent ipset-persistent postgresql nginx git python3-venv || exit 1

echo "net.ipv4.ip_forward=1" > /etc/sysctl.d/ip_forward.conf
sysctl -p /etc/sysctl.d/ip_forward.conf

cp -v build-client-cert firewall revoke-user /usr/local/bin

mkdir -p /etc/openvpn/server/script
cp -v check-auth client-up /etc/openvpn/server/script
