PRIVATE_FILE=/etc/ssl/private/nginx-selfsigned.key
PUBLIC_FILE=/etc/ssl/certs/nginx-selfsigned.crt
DEFAULT_FILE=/etc/nginx/sites-available/default
BAK_FILE="${DEFAULT_FILE}.bak"

if [ ! -f $PRIVATE_FILE ]; then
    openssl req -x509 -nodes -days 3650 -newkey rsa:2048 -keyout $PRIVATE_FILE -out $PUBLIC_FILE || exit 1
fi

if [ ! -f $BAK_FILE ]; then
    cp -va $DEFAULT_FILE $BAK_FILE || exit 1
fi

WEB_DIR=$(pwd)
WEB_DIR="${WEB_DIR}/webmin_openvpn"
echo $WEB_DIR

cat << EOF > $DEFAULT_FILE
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    return 301 https://$host$request_uri;
}
server {
    listen 443 ssl;
    ssl_certificate /etc/ssl/certs/nginx-selfsigned.crt;
    ssl_certificate_key /etc/ssl/private/nginx-selfsigned.key;
    client_max_body_size 100M;
    client_body_timeout 1800s;
    client_header_timeout 60s;
    send_timeout 1800s;
    keepalive_timeout 65s;
    location / {
        proxy_pass http://127.0.0.1:6543;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_set_header X-Forwarded-Host \$host;
        proxy_set_header X-Forwarded-Port \$server_port;
        proxy_set_header Connection "";
        proxy_redirect off;
        proxy_connect_timeout 60s;
        proxy_read_timeout 1800s;
        proxy_send_timeout 1800s;
        proxy_request_buffering off;
        proxy_buffering off;
    }
    location /static/ {
        root ${WEB_DIR};
    }
}
EOF

echo "$DEFAULT_FILE sudah disesuaikan."

group=$(stat -c '%G' $WEB_DIR)
cmd="adduser www-data $group"
echo $cmd
eval $cmd

user=$(stat -c '%U' $WEB_DIR)
home_dir=$(getent passwd "$user" | cut -d: -f6)
cmd="chmod 750 $home_dir"
echo $cmd
eval $cmd

cmd="systemctl restart nginx"
echo $cmd
eval $cmd
