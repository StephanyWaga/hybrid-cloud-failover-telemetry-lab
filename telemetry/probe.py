#!/usr/bin/env python3
import argparse
import json
import socket
import time
from datetime import datetime, timezone


def check_tcp(host: str, port: int, timeout: float) -> dict:
    start = time.monotonic()
    timestamp = datetime.now(timezone.utc).isoformat()
    try:
        with socket.create_connection((host, port), timeout=timeout):
            latency_ms = round((time.monotonic() - start) * 1000, 2)
            return {
                "timestamp": timestamp,
                "target": f"{host}:{port}",
                "status": "UP",
                "latency_ms": latency_ms,
                "alert": False,
            }
    except OSError as exc:
        latency_ms = round((time.monotonic() - start) * 1000, 2)
        return {
            "timestamp": timestamp,
            "target": f"{host}:{port}",
            "status": "DOWN",
            "latency_ms": latency_ms,
            "alert": True,
            "reason": str(exc),
        }


def main() -> None:
    parser = argparse.ArgumentParser(description="TCP reachability telemetry probe")
    parser.add_argument("--host", required=True, help="Target IP or hostname")
    parser.add_argument("--port", type=int, default=80, help="Target TCP port")
    parser.add_argument("--timeout", type=float, default=3.0, help="Socket timeout (s)")
    parser.add_argument("--count", type=int, default=3, help="Number of probes")
    parser.add_argument("--interval", type=float, default=1.0, help="Delay between probes (s)")
    parser.add_argument("--output", help="Optional JSONL log file path")
    args = parser.parse_args()

    out_fh = open(args.output, "a", encoding="utf-8") if args.output else None
    try:
        for i in range(args.count):
            record = check_tcp(args.host, args.port, args.timeout)
            line = json.dumps(record)
            print(line)
            if out_fh:
                out_fh.write(line + "\n")
            if i < args.count - 1:
                time.sleep(args.interval)
    finally:
        if out_fh:
            out_fh.close()


if __name__ == "__main__":
    main()
    