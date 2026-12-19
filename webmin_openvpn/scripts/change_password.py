import argparse
import getpass
import sys

from pyramid.paster import bootstrap, setup_logging
from sqlalchemy.exc import OperationalError

from ..models import User


def parse_args(argv):
    parser = argparse.ArgumentParser(
        description="Ubah password user",
    )
    parser.add_argument(
        "config_uri",
        help="File konfigurasi INI, contoh: development.ini",
    )
    parser.add_argument(
        "username",
        nargs="?",
        help=(
            "Username yang akan diubah password-nya (opsional, akan "
            "ditanyakan bila kosong)"),
    )
    parser.add_argument(
        "-p",
        "--password",
        dest="password",
        help=(
            "Password baru (opsional, akan ditanyakan secara aman bila "
            "kosong)"),
    )
    return parser.parse_args(argv[1:])


def _prompt_password():
    new_password = getpass.getpass("Password baru: ")
    if not new_password:
        print("Password baru tidak boleh kosong.", file=sys.stderr)
        sys.exit(1)
    confirm_password = getpass.getpass("Ulangi password baru: ")
    if new_password != confirm_password:
        print("Konfirmasi password tidak cocok.", file=sys.stderr)
        sys.exit(1)
    return new_password


def main(argv=sys.argv):
    args = parse_args(argv)
    setup_logging(args.config_uri)

    username = (args.username or "").strip()
    if not username:
        try:
            username = input("Username: ").strip()
        except (EOFError, KeyboardInterrupt):
            print("\nDibatalkan.", file=sys.stderr)
            sys.exit(1)

    if not username:
        print("Username tidak boleh kosong.", file=sys.stderr)
        sys.exit(1)

    env = bootstrap(args.config_uri)
    try:
        with env["request"].tm:
            dbsession = env["request"].dbsession
            user = (
                dbsession.query(User)
                .filter(User.user_name == username)
                .first()
            )
            if user is None:
                print(
                    f"User '{username}' tidak ditemukan di database.",
                    file=sys.stderr,
                )
                sys.exit(1)

            if args.password is not None:
                new_password = args.password
                if not new_password:
                    print(
                        "Password baru tidak boleh kosong.",
                        file=sys.stderr,
                    )
                    sys.exit(1)
            else:
                try:
                    new_password = _prompt_password()
                except (EOFError, KeyboardInterrupt):
                    print("\nDibatalkan.", file=sys.stderr)
                    sys.exit(1)

            user.set_password(new_password)

        print(f"Password untuk user '{username}' berhasil diubah.")
    except OperationalError:
        print(
            "Gagal terhubung ke database PostgreSQL. "
            "Pastikan server PostgreSQL aktif dan konfigurasi "
            "sqlalchemy.url benar.",
            file=sys.stderr,
        )
        sys.exit(1)
    finally:
        env["closer"]()
