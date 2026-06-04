"""Shared helpers for loading and validating `.env` configuration."""
from __future__ import annotations

import os
from pathlib import Path

from dotenv import load_dotenv


def load_dotenv_from_ml_model() -> None:
    root = Path(__file__).resolve().parent
    load_dotenv(root / ".env")


def require_env(*keys: str) -> dict[str, str]:
    """Exit with a clear message if any key is missing or empty."""
    missing = [k for k in keys if not os.environ.get(k, "").strip()]
    if missing:
        raise SystemExit(
            "Missing or empty required environment variables:\n  - "
            + "\n  - ".join(missing)
            + "\nCopy ml_model/.env.example to ml_model/.env and fill in values."
        )
    return {k: os.environ[k].strip() for k in keys}


def firebase_service_account_credentials():
    """Load `.env` and service account JSON (optional; used by legacy GCS helpers if present)."""
    load_dotenv_from_ml_model()
    cfg = require_env("FIREBASE_CREDENTIALS_PATH")
    path = cfg["FIREBASE_CREDENTIALS_PATH"]
    if not os.path.isfile(path):
        raise SystemExit(f"Credential file not found: {path}")
    from google.oauth2 import service_account

    return path, service_account.Credentials.from_service_account_file(path)
