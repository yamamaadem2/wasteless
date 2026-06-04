#!/usr/bin/env python3
"""Shorthand for: rebuild_business_cookie_sales_logs.py --business crumble"""
from __future__ import annotations

import subprocess
import sys

if __name__ == "__main__":
    cmd = [
        sys.executable,
        "rebuild_business_cookie_sales_logs.py",
        "--business",
        "crumble",
        *sys.argv[1:],
    ]
    raise SystemExit(subprocess.call(cmd))
