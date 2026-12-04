#!/usr/bin/env python3
"""TGD-WEBAPP-EXEC - Telegram bot entrypoint.

The exploit core lives in poc.py; this wrapper is the operator-facing
entrypoint used by setup.bat.

Usage:
    python bot.py
"""

from poc import main

if __name__ == "__main__":
    main()
