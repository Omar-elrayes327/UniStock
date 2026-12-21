# UniStock — Commercial Store Inventory System

A distributed Commercial Store Inventory System built with **Python 3.11**, **CockroachDB v23.1.28 (8-node Docker Compose cluster)**, and a terminal-based CLI application.

## Repository Structure

- [database/](file:///c:/Users/Omar-Elrayes/Downloads/unistock%20project/database/README.md) — Approved SQL schema, constraints, indexes, seed data, and deployment verification.
- [distributed/](file:///c:/Users/Omar-Elrayes/Downloads/unistock%20project/distributed/README.md) — 8-node CockroachDB v23.1.28 Docker Compose cluster, PowerShell management scripts, and failure/persistence tests.
- [application/](file:///c:/Users/Omar-Elrayes/Downloads/unistock%20project/application/README.md) — Modular Python CLI application (`cli/`, `services/`, `db/`, `utils/`).
- `tests/` — Functional, constraint, concurrency, and stress tests.
- [docs/FINAL_REPORT.md](file:///c:/Users/Omar-Elrayes/Downloads/unistock%20project/docs/FINAL_REPORT.md) — Comprehensive project report (also available as `docs/FINAL_REPORT.pdf`).

## Quick Start

1. **Start & Initialize the 8-Node Cluster**:
   ```powershell
   powershell -ExecutionPolicy Bypass -File "distributed\scripts\start-cluster.ps1" -Pull
   powershell -ExecutionPolicy Bypass -File "distributed\scripts\initialize-cluster.ps1"
   ```
2. **Install Python Dependencies**:
   ```powershell
   pip install -r application\requirements.txt
   copy application\.env.example application\.env
   ```
3. **Run the CLI Application**:
   ```powershell
   python application\main.py
   ```
4. **Run Tests**:
   ```powershell
   python tests\test_functional.py
   python tests\test_concurrency_stress.py
   ```
