Webmin OpenVPN Management Portal
================================

Aplikasi web manajemen OpenVPN berbasis `Pyramid Framework <https://trypyramid.com/>`_,
template `Chameleon <https://pypi.org/project/Chameleon>`_,
antarmuka `Bootstrap 5 <https://getbootstrap.com/>`_,
ORM `SQLAlchemy <https://pypi.org/project/SQLAlchemy/>`_,
tabel hak akses `Ziggurat-Foundations <https://pypi.org/project/ziggurat-foundations/>`_,
dan database `PostgreSQL <https://postgresql.org>`_.


Fitur Utama
-----------

1. Menu

   - Menjalankan perintah sistem untuk membuat sertifikat VPN client: ``build-client-cert [username] proxy login adduser pass=[password]``.
   - Mengunduh sertifikat
   - Mengubah password user Linux

2. Keamanan & Database

   - Password di database dienkripsi menggunakan standar password hashing aman (``PBKDF2-SHA256` / `Bcrypt``) via Ziggurat Foundations.
   - Autentikasi berbasis cookie tiket aman (``pyramid.authentication.AuthTktCookieHelper``).
   - Kontrol hak akses berbasis peran (*Role-Based Access Control* / ACL) dengan pemisahan prefix ``/admin`` untuk grup ``admin`` dan root ``/`` untuk grup ``publik``.


Penyesuaian Debian
------------------

Dokumentasi ini sudah dicoba dengan Debian 13. Sesuaikan zona waktu::

    sudo dpkg-reconfigure tzdata

Tambahkan locale ``id_ID.UTF-8``::

    sudo dpkg-reconfigure locales

Pasang paket yang dibutuhkan::

    sudo apt update
    sudo apt upgrade
    sudo apt install openvpn iptables iptables-persistent ipset-persistent postgresql nginx git python3-venv


Pemasangan OpenVPN
------------------

Unduh aplikasi ini::

    git clone https://github.com/sugiana/webmin-openvpn

Siapkan passphrase yaitu password untuk membuat sertifikat, boleh sama dengan
password SSH. Lalu buat sertifikatnya::

    cd webmin-openvpn
    sudo sh build-server-cert.sh 10.8.41.0

Segment IP boleh yang lain:

1. Harus berakhiran nol.
2. Sebaiknya tetap berawalan ``10.8.``, contoh: ``10.8.42.0``

Setelah selesai simpan passphrase tadi di ``/etc/openvpn/server/passphrase.txt``. Pastikan hanya bisa dibaca pemiliknya::

    sudo chmod 600 /etc/openvpn/server/passphrase.txt

File ini akan digunakan oleh aplikasi web saat pembuatan sertifikat client.

Buat file ``/etc/sysctl.d/ip_forward.conf``::

    net.ipv4.ip_forward=1

Ini agar PC dapat diakses dari Internet.

Siapkan direktori untuk script yang akan dijalankan saat VPN client aktif::

    sudo mkdir /etc/openvpn/server/script
    sudo cp check-auth client-up /etc/openvpn/server/script


Pemasangan Aplikasi Web
-----------------------

Salin script yang digunakan oleh web::

    sudo cp build-client-cert firewall revoke-user /usr/local/bin
 
Buat usernya::

    sudo su - postgres
    createuser -P sugiana 

Buat database::

    createdb -O sugiana openvpn
    exit

Buat Python virtual environment::

    python3 -m venv ~/env

Pasang::

    cd
    ~/env/bin/pip install webmin-openvpn/

Salin contoh file konfigurasi::

    cp webmin-openvpn/production.ini .

Di ``production.ini`` ubah baris ``sqlalchemy.url`` sesuai dengan user,
password, dan nama database yang tadi dibuat. Bila perlu sesuaikan juga baris
``auth.secret`` dan ``session.secret`` dengan rangkaian kalimat acak yang Anda
anggap aman. Lalu buat tabel-tabelnya::

    ~/env/bin/initialize_webmin_openvpn_db production.ini 

Default akun administrator yang dibuat:

- **Username**: ``admin``
- **Password**: ``admin``

Buat file ``/etc/systemd/system/webmin-openvpn.service``::

    [Unit]
    After=postgreql.service

    [Service]
    ExecStart=/home/sugiana/env/bin/pserve /home/sugiana/production.ini

    [Install]
    WantedBy=multi-user.target

Sesuaikan direktorinya. Jalankan server::

    sudo systemctl enable --now webmin-openvpn.service

Aplikasi akan berjalan di: ``http://localhost:6543``.

Buat file ``/etc/systemd/system/vpn-check.service``::

    [Unit]
    After=postgreql.service

    [Service]
    ExecStart=/home/sugiana/env/bin/vpn_check /home/sugiana/production.ini

    [Install]
    WantedBy=multi-user.target

Sesuaikan direktorinya. Jalankan pemantau konektivitas client ini::

    sudo systemctl enable --now vpn-check.service


Pengaturan Nginx
----------------

Aplikasi itu akan diakses oleh Nginx sebagai web server utama. Buatlah sertifikat SSL-nya::

    sudo openssl req -x509 -nodes -days 3650 -newkey rsa:2048 -keyout /etc/ssl/private/nginx-selfsigned.key -out /etc/ssl/certs/nginx-selfsigned.crt

Sesuaikan file ``/etc/nginx/sites-available/default`` menjadi::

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
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Forwarded-Host $host;
            proxy_set_header X-Forwarded-Port $server_port;
            proxy_set_header Connection "";
            proxy_redirect off;
            proxy_connect_timeout 60s;
            proxy_read_timeout 1800s;
            proxy_send_timeout 1800s;
            proxy_request_buffering off;
            proxy_buffering off;
        }
        location /static/ {
            root /home/sugiana/webmin-openvpn/webmin_openvpn;
        }
    }

Sesuaikan direktorinya. Daftarkan user ``www-data`` ke grup user itu agar ia
bisa membaca *static files*::

    sudo adduser www-data sugiana

Sesuaikan hak akses::

    sudo chmod 750 /home/sugiana

Restart Nginx::

    sudo systemctl restart nginx

Cobalah di Chrome sesuai dengan IP publiknya.


Menjalankan Pengujian
---------------------

Ini dilakukan selama masa uji coba. Untuk menjalankan rangkaian pengujian otomatis::

    cd webmin-openvpn

Pasang modul-modul terkait pengujian::

    ~/env/bin/pip install -e ".[testing]"

Buatlah file konfigurasinya::

    cp development.ini test.ini

Di file ``test.ini`` sesuaikan baris ``sqlalchemy.url``, lalu::

    ~/env/bin/pytest -v

Pastikan semua pengujian berakhiran ``PASSED``, tidak ada ``FAILED``.
