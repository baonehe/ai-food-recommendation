#!/usr/bin/env python3
"""
Start one or more servers, wait for them to be ready, run a command, then clean up.
Each server's output goes to a log file under .webapp-check/ in the working
directory, and its path is printed at start.

Usage:
    # Single server
    python3 scripts/with_server.py --server "npm run dev" --port 5173 -- python3 automation.py
    python3 scripts/with_server.py --server "npm start" --port 3000 -- python3 test.py

    # Multiple servers
    python3 scripts/with_server.py \
      --server "cd backend && python3 server.py" --port 3000 \
      --server "cd frontend && npm run dev" --port 5173 \
      -- python3 test.py
"""

import argparse
import os
import signal
import socket
import subprocess
import sys
import tempfile
import time

def is_server_ready(port, timeout=30):
    """Wait for server to be ready by polling the port."""
    start_time = time.time()
    while time.time() - start_time < timeout:
        try:
            with socket.create_connection(('localhost', port), timeout=1):
                return True
        except (socket.error, ConnectionRefusedError):
            time.sleep(0.5)
    return False


def stop(process):
    # The shell and every child it started share one process group, so signal the group.
    try:
        os.killpg(process.pid, signal.SIGTERM)
        process.wait(timeout=5)
    except subprocess.TimeoutExpired:
        os.killpg(process.pid, signal.SIGKILL)
        process.wait()
    except ProcessLookupError:
        pass


def main():
    parser = argparse.ArgumentParser(description='Run command with one or more servers')
    parser.add_argument('--server', action='append', dest='servers', required=True, help='Server command (can be repeated)')
    parser.add_argument('--port', action='append', dest='ports', type=int, required=True, help='Port for each server (must match --server count)')
    parser.add_argument('--timeout', type=int, default=30, help='Timeout in seconds per server (default: 30)')
    parser.add_argument('command', nargs=argparse.REMAINDER, help='Command to run after server(s) ready')

    args = parser.parse_args()

    # Remove the '--' separator if present
    if args.command and args.command[0] == '--':
        args.command = args.command[1:]

    if not args.command:
        print("Error: No command specified to run")
        sys.exit(1)

    # Parse server configurations
    if len(args.servers) != len(args.ports):
        print("Error: Number of --server and --port arguments must match")
        sys.exit(1)

    servers = []
    for cmd, port in zip(args.servers, args.ports):
        servers.append({'cmd': cmd, 'port': port})

    server_processes = []
    os.makedirs('.webapp-check', exist_ok=True)
    log_dir = os.path.abspath(tempfile.mkdtemp(prefix='logs-', dir='.webapp-check'))

    try:
        # Start all servers
        for i, server in enumerate(servers):
            print(f"Starting server {i+1}/{len(servers)}: {server['cmd']}")
            log_path = os.path.join(log_dir, f"server-{i+1}.log")
            print(f"Server output: {log_path}")

            # A server blocks once its unread output fills the OS buffer, so the output goes to a file.
            with open(log_path, 'wb') as log:
                # Use shell=True to support commands with cd and &&
                process = subprocess.Popen(
                    server['cmd'],
                    shell=True,
                    stdout=log,
                    stderr=subprocess.STDOUT,
                    start_new_session=True
                )
            server_processes.append(process)

            # Wait for this server to be ready
            print(f"Waiting for server on port {server['port']}...")
            if not is_server_ready(server['port'], timeout=args.timeout):
                raise RuntimeError(f"Server failed to start on port {server['port']} within {args.timeout}s, see {log_path}")

            print(f"Server ready on port {server['port']}")

        print(f"\nAll {len(servers)} server(s) ready")

        # Run the command
        print(f"Running: {' '.join(args.command)}\n")
        result = subprocess.run(args.command)
        sys.exit(result.returncode)

    finally:
        # Clean up all servers
        print(f"\nStopping {len(server_processes)} server(s)...")
        for i, process in enumerate(server_processes):
            stop(process)
            print(f"Server {i+1} stopped")
        print("All servers stopped")


if __name__ == '__main__':
    main()
