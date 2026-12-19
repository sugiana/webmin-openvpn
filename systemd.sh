WEBMIN_SERVICE=webmin-openvpn.service
WEBMIN_SERVICE_FILE=/etc/systemd/system/$WEBMIN_SERVICE

CHECK_SERVICE=vpn-check.service
CHECK_SERVICE_FILE=/etc/systemd/system/$CHECK_SERVICE

user=$(stat -c '%U' .)
home_dir=$(getent passwd "$user" | cut -d: -f6)
env_dir=${home_dir}/env
pserve_bin=${env_dir}/bin/pserve
check_bin=${env_dir}/bin/vpn_check
conf_file=${home_dir}/production.ini

if [ ! -f $pserve_bin ]; then
    echo "$pserve_bin tidak ada"
    exit 1
fi

if [ ! -f $check_bin ]; then
    echo "$check_bin tidak ada"
    exit 1
fi

if [ ! -f $conf_file ]; then
    echo "$conf_file tidak ada"
    exit 1
fi

if [ ! -f $WEBMIN_SERVICE_FILE ]; then
    cat << EOF > $WEBMIN_SERVICE_FILE
[Unit]
After=postgreql.service

[Service]
ExecStart=${pserve_bin} $conf_file

[Install]
WantedBy=multi-user.target
EOF
    systemctl enable --now $WEBMIN_SERVICE || exit 1
fi

if [ ! -f $CHECK_SERVICE_FILE ]; then
    cat << EOF > $CHECK_SERVICE_FILE
[Unit]
After=postgreql.service

[Service]
ExecStart=${check_bin} $conf_file

[Install]
WantedBy=multi-user.target
EOF
    systemctl enable --now $CHECK_SERVICE
fi
