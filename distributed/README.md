# UniStock — Distributed CockroachDB v23.1 (8-Node Cluster)

This directory contains the Docker Compose orchestration, configuration, automation scripts, and failure/persistence tests for the **Commercial Store Inventory System (UniStock)** 8-node CockroachDB v23.1 cluster.

## 1. Prerequisites

- **Docker Desktop** (tested on Docker `29.10.2` / Docker Compose `v5.8.1`)
- **PowerShell 5.1+** (Windows)
- **Recommended Docker Resources**: At least 12 GB RAM and 8+ vCPUs allocated to Docker Desktop (tested with 12 CPUs and 15.5 GiB RAM).

## 2. Cluster Architecture

The cluster runs **8 independent CockroachDB v23.1.28 nodes** on a shared Docker bridge network (`unistock-crdb-net`), each backed by its own named persistent volume (`crdb-data-1` through `crdb-data-8`).

```mermaid
flowchart TB
    Client["Application / SQL Client"]
    Client -->|"SQL 26257..26264"| Net["unistock-crdb-net (Docker Bridge)"]
    subgraph Cluster["8-Node CockroachDB v23.1 Cluster"]
        N1["crdb-node1 (Seed)\nSQL: 26257 | UI: 8080"]
        N2["crdb-node2 (Seed)\nSQL: 26258 | UI: 8081"]
        N3["crdb-node3 (Seed)\nSQL: 26259 | UI: 8082"]
        N4["crdb-node4\nSQL: 26260 | UI: 8083"]
        N5["crdb-node5\nSQL: 26261 | UI: 8084"]
        N6["crdb-node6\nSQL: 26262 | UI: 8085"]
        N7["crdb-node7\nSQL: 26263 | UI: 8086"]
        N8["crdb-node8\nSQL: 26264 | UI: 8087"]
    end
    Net --- N1 & N2 & N3 & N4 & N5 & N6 & N7 & N8
```

### Node Roles & Ports

Every node in CockroachDB is symmetric (capable of serving SQL queries and storing Raft-replicated ranges). Nodes 1–3 additionally act as `--join` seed hosts for cluster discovery.

| Service | Hostname | SQL Port (Host:Container) | DB Console (Host:Container) | Persistent Volume |
| :--- | :--- | :--- | :--- | :--- |
| `crdb-node1` | `crdb-node1` | `26257:26257` | `8080:8080` | `crdb-data-1` |
| `crdb-node2` | `crdb-node2` | `26258:26257` | `8081:8080` | `crdb-data-2` |
| `crdb-node3` | `crdb-node3` | `26259:26257` | `8082:8080` | `crdb-data-3` |
| `crdb-node4` | `crdb-node4` | `26260:26257` | `8083:8080` | `crdb-data-4` |
| `crdb-node5` | `crdb-node5` | `26261:26257` | `8084:8080` | `crdb-data-5` |
| `crdb-node6` | `crdb-node6` | `26262:26257` | `8085:8080` | `crdb-data-6` |
| `crdb-node7` | `crdb-node7` | `26263:26257` | `8086:8080` | `crdb-data-7` |
| `crdb-node8` | `crdb-node8` | `26264:26257` | `8087:8080` | `crdb-data-8` |

## 3. Security Note (`--insecure` Mode)

This local development cluster runs with `--insecure` for ease of local orchestration and testing without TLS certificate distribution.
- **Limitations**: No TLS encryption in transit, no node-to-node or client certificate authentication, and any local process reaching ports `26257–26264` or `8080–8087` can connect as `root`.
- **Production**: Must use `--certs-dir` with CA-signed node and client certificates.

## 4. Quick Start & Cluster Management

Run all scripts from the repository root (`c:\Users\Omar-Elrayes\Downloads\unistock project`):

1. **Pull image and start all 8 nodes**:
   ```powershell
   powershell -ExecutionPolicy Bypass -File "distributed\scripts\start-cluster.ps1" -Pull
   ```
2. **Initialize the cluster (idempotent — safe to re-run)**:
   ```powershell
   powershell -ExecutionPolicy Bypass -File "distributed\scripts\initialize-cluster.ps1"
   ```
3. **Verify connectivity & SQL across all 8 nodes**:
   ```powershell
   powershell -ExecutionPolicy Bypass -File "distributed\scripts\check-cluster.ps1"
   ```
4. **Verify replication & range distribution**:
   ```powershell
   powershell -ExecutionPolicy Bypass -File "distributed\scripts\check-replication.ps1"
   ```
5. **Stop / Restart cluster (preserves volumes)**:
   ```powershell
   powershell -ExecutionPolicy Bypass -File "distributed\scripts\stop-cluster.ps1"
   powershell -ExecutionPolicy Bypass -File "distributed\scripts\restart-cluster.ps1"
   ```

## 5. Connecting via SQL Shell & DB Console

- **SQL Shell (via Docker)**:
  ```powershell
  docker exec -it crdb-node1 cockroach sql --insecure --host=crdb-node1:26257
  ```
- **DB Console (Web UI)**:
  Open `http://localhost:8080` (or `8081`–`8087` for nodes 2–8) in your browser.

## 6. Replication, Raft Consensus, and Quorum

- **Replication Factor (`num_replicas = 3`)**: By default, CockroachDB splits data into 512 MiB ranges and maintains **3 replicas** of every range across different nodes.
- **Raft Consensus**: Each range is a Raft consensus group. One replica holds the **lease** (the leaseholder) and serves consistent reads and coordinates writes. Writes are committed only after a **quorum** of replicas acknowledges them.
- **Quorum Formula**: $\text{Quorum} = \lfloor \frac{N}{2} \rfloor + 1$. With $N = 3$, quorum is **2 replicas**.
- **Fault Tolerance**:
  - **Guaranteed**: **1 node failure** ($\lfloor (3-1)/2 \rfloor = 1$) is always tolerated without losing quorum on any range.
  - **2+ node failures**: With 8 nodes and RF=3, losing 2 nodes leaves 6 nodes up; ranges with $\le 1$ replica on the failed nodes remain available, while any range that happened to place 2 of its 3 replicas on the 2 failed nodes temporarily loses quorum until one of those nodes returns.

## 7. Failure & Persistence Tests

Run the automated test suites:
```powershell
powershell -ExecutionPolicy Bypass -File "distributed\tests\node-failure-test.ps1"
powershell -ExecutionPolicy Bypass -File "distributed\tests\persistence-test.ps1"
```

### Observed Verification Results

- **Cluster Initialization & Connectivity**: All 8 nodes (`crdb-node1` through `crdb-node8`) registered as `is_available = true`, `is_live = true` on `v23.1.28`, and SQL queries succeeded on all 8 nodes.
- **Replication**: `num_replicas = 3`, `63/63` ranges healthy (`0` under-replicated), with replicas distributed across all 8 nodes (37–40 replicas per node).
- **Test A (Single Node Failure)**: Stopped `crdb-node4`; surviving nodes (`crdb-node2`) served reads and writes (`INSERT 0 1`); restarted `crdb-node4` and confirmed it rejoined and served the newly inserted row.
- **Test B (Multiple Node Failure)**: Stopped `crdb-node7` and `crdb-node8`; surviving nodes (`crdb-node3`) served reads and writes; restarted both nodes and confirmed all 8 nodes returned to `is_live = true` with 4/4 test rows intact.
- **Test C (Data Persistence)**: Inserted `PERSIST_CHECK_V1`, stopped all 8 containers (`docker compose stop`), restarted all 8 containers (`docker compose start`), and verified `PERSIST_CHECK_V1` remained readable from `crdb-node5`.

## 8. Known Limitations (Single Physical Machine)

- **Shared Hardware Failure Domain**: All 8 containers share one host OS, CPU, RAM, and disk; a host crash or disk failure affects all 8 nodes simultaneously.
- **Resource Contention**: Running 8 CockroachDB instances on one machine requires capping `--cache=256MiB`, `--max-sql-memory=256MiB`, `mem_limit=1536m`, and `cpus=1.0` per node to avoid OOM/CPU starvation.
- **Network Latency**: Docker bridge networking has sub-millisecond latency, which does not simulate cross-AZ or cross-region WAN latency.
