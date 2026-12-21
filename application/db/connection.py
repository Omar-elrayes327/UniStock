import os
import random
import time
from typing import Callable, List, Optional, TypeVar

import psycopg
from dotenv import load_dotenv
from psycopg import errors

T = TypeVar("T")


class TransactionError(Exception):
    """Raised when a database transaction fails permanently."""


class DatabaseManager:
    """Manages multi-node CockroachDB connections and retryable transactions."""

    def __init__(self) -> None:
        load_dotenv()
        raw_hosts = os.getenv("CRDB_HOSTS", "localhost:26257")
        self.hosts: List[str] = [h.strip() for h in raw_hosts.split(",") if h.strip()]
        self.database: str = os.getenv("CRDB_DATABASE", "commercial_inventory")
        self.user: str = os.getenv("CRDB_USER", "root")
        self.password: str = os.getenv("CRDB_PASSWORD", "")
        self.sslmode: str = os.getenv("CRDB_SSLMODE", "disable")
        self.connect_timeout: int = int(os.getenv("CRDB_CONNECT_TIMEOUT", "5"))
        self.max_retries: int = int(os.getenv("CRDB_MAX_RETRIES", "5"))

    def _build_conninfo(self, host_port: str) -> str:
        host, _, port = host_port.partition(":")
        port = port or "26257"
        parts = [
            f"host={host}",
            f"port={port}",
            f"dbname={self.database}",
            f"user={self.user}",
            f"sslmode={self.sslmode}",
            f"connect_timeout={self.connect_timeout}",
        ]
        if self.password:
            parts.append(f"password={self.password}")
        return " ".join(parts)

    def get_connection(self) -> psycopg.Connection:
        """Connects to the first available CockroachDB node in CRDB_HOSTS."""
        last_err: Optional[Exception] = None
        for host_port in self.hosts:
            try:
                conn = psycopg.connect(self._build_conninfo(host_port))
                return conn
            except psycopg.OperationalError as exc:
                last_err = exc
        raise TransactionError(
            f"Unable to connect to any CockroachDB node ({', '.join(self.hosts)}): {last_err}"
        )

    def run_transaction(self, fn: Callable[[psycopg.Connection], T], idempotent: bool = True) -> T:
        """
        Executes `fn(conn)` inside a CockroachDB transaction.
        Retries on SQLSTATE 40001 (SerializationFailure).
        Only retries on OperationalError if `idempotent=True`.
        """
        conn = self.get_connection()
        try:
            for attempt in range(self.max_retries + 1):
                try:
                    with conn.transaction():
                        return fn(conn)
                except errors.SerializationFailure as exc:
                    if attempt >= self.max_retries:
                        raise TransactionError(
                            f"Transaction aborted after {self.max_retries} serialization retries: {exc}"
                        ) from exc
                    sleep_s = (0.05 * (2 ** attempt)) + random.uniform(0, 0.05)
                    time.sleep(sleep_s)
                except psycopg.OperationalError as exc:
                    if not idempotent or attempt >= self.max_retries:
                        raise TransactionError(f"Database connection error: {exc}") from exc
                    conn.close()
                    conn = self.get_connection()
                    time.sleep(0.1 * (2 ** attempt))
                except psycopg.Error as exc:
                    raise TransactionError(f"Database error [{exc.sqlstate}]: {exc}") from exc
            raise TransactionError("Transaction failed unexpectedly.")
        finally:
            try:
                conn.close()
            except Exception:
                pass
