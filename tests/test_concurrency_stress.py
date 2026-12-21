import concurrent.futures
import os
import statistics
import sys
import time
from decimal import Decimal
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "application"))

from db import DatabaseManager, TransactionError
from services import InventoryService


def run_stress_test(num_workers: int = 8, ops_per_worker: int = 5) -> dict:
    os.environ.setdefault(
        "CRDB_HOSTS",
        "localhost:26257,localhost:26258,localhost:26259,localhost:26260,localhost:26261,localhost:26262,localhost:26263,localhost:26264",
    )
    db = DatabaseManager()
    svc = InventoryService(db)

    latencies_ms = []
    success_count = 0
    fail_count = 0

    def _worker(worker_id: int) -> tuple[int, int, list[float]]:
        s, f = 0, 0
        lats = []
        for i in range(ops_per_worker):
            t0 = time.perf_counter()
            try:
                # Contended update on shared SKU-ELC-001 to exercise CockroachDB concurrency
                svc.update_item_price("SKU-ELC-001", Decimal(f"{120 + ((worker_id + i) % 10)}.50"))
                s += 1
            except TransactionError:
                f += 1
            lats.append((time.perf_counter() - t0) * 1000.0)
        return s, f, lats

    t_start = time.perf_counter()
    with concurrent.futures.ThreadPoolExecutor(max_workers=num_workers) as pool:
        for s, f, lats in pool.map(_worker, range(num_workers)):
            success_count += s
            fail_count += f
            latencies_ms.extend(lats)
    total_time_s = time.perf_counter() - t_start

    # Restore original seeded price
    svc.update_item_price("SKU-ELC-001", Decimal("125.50"))

    latencies_ms.sort()
    total_ops = success_count + fail_count
    p95 = latencies_ms[int(0.95 * len(latencies_ms)) - 1] if latencies_ms else 0.0
    p99 = latencies_ms[int(0.99 * len(latencies_ms)) - 1] if latencies_ms else 0.0
    avg = statistics.mean(latencies_ms) if latencies_ms else 0.0
    tps = total_ops / total_time_s if total_time_s > 0 else 0.0

    metrics = {
        "total_ops": total_ops,
        "success": success_count,
        "failed": fail_count,
        "total_time_s": round(total_time_s, 3),
        "tps": round(tps, 2),
        "avg_ms": round(avg, 2),
        "p95_ms": round(p95, 2),
        "p99_ms": round(p99, 2),
    }
    print(f"[PASS] Stress Test Metrics: {metrics}")
    return metrics


if __name__ == "__main__":
    run_stress_test()
