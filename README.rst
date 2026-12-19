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


Pemasangan OpenVPN
------------------

Unduh aplikasi ini::

    cd
    git clone https://github.com/sugiana/webmin-openvpn

Pasang paket yang dibutuhkan::

    cd webmin-openvpn
    sh first.sh

Buat sertifikat untuk server::

    sudo sh build-server-cert.sh 10.8.41.0

Segment IP boleh yang lain:

1. Harus berakhiran nol.
2. Sebaiknya tetap berawalan ``10.8.``, contoh: ``10.8.42.0``


Pemasangan Aplikasi Web
-----------------------

Buat user database::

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

Aktifkan::

    sudo sh systemd.sh

Sesuaikan Nginx::

    sudo sh nginx.sh

Cobalah di web browser sesuai dengan IP publiknya.


Menjalankan Pengujian
---------------------

Ini dilakukan selama masa pembuatan, misalnya ada perubahan menu. Pasang
modul-modul terkait pengujian::

    ~/env/bin/pip install -e ".[testing]"

Buatlah file konfigurasinya::

    cp development.ini test.ini

Di file ``test.ini`` sesuaikan baris ``sqlalchemy.url``, lalu::

    ~/env/bin/pytest -v

Pastikan semua pengujian berakhiran ``PASSED``, tidak ada ``FAILED``.
