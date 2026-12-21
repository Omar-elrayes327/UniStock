import sys
from pathlib import Path

# Ensure application/ is on sys.path when invoked directly
sys.path.insert(0, str(Path(__file__).resolve().parent))

from cli import InventoryCLI
from db import DatabaseManager
from services import InventoryService


def main() -> None:
    db = DatabaseManager()
    service = InventoryService(db)
    cli = InventoryCLI(service)
    cli.run()


if __name__ == "__main__":
    main()
