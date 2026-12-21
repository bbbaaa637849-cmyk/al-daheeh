from __future__ import annotations

from pathlib import Path

from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey

REPOSITORY_ROOT = Path(__file__).resolve().parents[3]
KEY_DIRECTORY = REPOSITORY_ROOT / ".tools/keys"
PRIVATE_KEY_PATH = KEY_DIRECTORY / "jwt-private.pem"
PUBLIC_KEY_PATH = KEY_DIRECTORY / "jwt-public.pem"


def main() -> None:
    if PRIVATE_KEY_PATH.exists() and PUBLIC_KEY_PATH.exists():
        print("Development JWT keys already exist.")
        return

    KEY_DIRECTORY.mkdir(parents=True, exist_ok=True)
    private_key = Ed25519PrivateKey.generate()
    private_bytes = private_key.private_bytes(
        encoding=serialization.Encoding.PEM,
        format=serialization.PrivateFormat.PKCS8,
        encryption_algorithm=serialization.NoEncryption(),
    )
    public_bytes = private_key.public_key().public_bytes(
        encoding=serialization.Encoding.PEM,
        format=serialization.PublicFormat.SubjectPublicKeyInfo,
    )
    PRIVATE_KEY_PATH.write_bytes(private_bytes)
    PUBLIC_KEY_PATH.write_bytes(public_bytes)
    print(f"Created local development JWT keys below {KEY_DIRECTORY}.")


if __name__ == "__main__":
    main()
