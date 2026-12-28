#!/usr/bin/env bash

# ===================================================
# ReconCVE - Network/Server + Web Lab Scanner
# For use only on lab machines (e.g. Metasploitable2, DVWA)
# ===================================================

NETWORK_TARGET=""
WEB_TARGET=""

# -------------------------------
# Help message
# -------------------------------
show_help() {
  cat << EOF
ReconCVE - Network/Server + Web Lab Scanner

Usage:
  ./scan.sh [options]

Options:
  --network <ip>    Scan a network/server target (nmap + CVE lookup)
  --web <ip>        Scan a web lab target (nmap + nikto)
  -h, --help        Show this help message and exit

Examples:
  ./scan.sh --network 192.168.56.102
  ./scan.sh --web 192.168.56.103
  ./scan.sh --network 192.168.56.102 --web 192.168.56.103

Notes:
  - At least one of --network or --web must be given.
  - Results are saved in results/results-<date>_<time>/
  - For lab use only. Only scan machines you own or have permission to test.
EOF
}

# -------------------------------
# Parse arguments
# -------------------------------
while [[ $# -gt 0 ]]; do
  case "$1" in
    --network)
      NETWORK_TARGET="$2"
      shift 2
      ;;
    --web)
      WEB_TARGET="$2"
      shift 2
      ;;
    -h|--help)
      show_help
      exit 0
      ;;
    *)
      echo "Unknown option: $1"
      echo ""
      show_help
      exit 1
      ;;
  esac
done

if [ -z "$NETWORK_TARGET" ] && [ -z "$WEB_TARGET" ]; then
  echo "You must give at least one target."
  echo ""
  show_help
  exit 1
fi

# -------------------------------
# Make one results folder for this run
# -------------------------------
mkdir -p results
OUTDIR="results/results-$(date +%F_%H%M)"
mkdir -p "$OUTDIR"
echo "Results will be saved in: $OUTDIR"
echo ""

# ===================================================
# NETWORK / SERVER SCAN
# ===================================================
if [ -n "$NETWORK_TARGET" ]; then
  echo "=== Network/Server scan: $NETWORK_TARGET ==="
  mkdir -p "$OUTDIR/network"

  echo "Step 1: Finding open ports and services..."
  nmap -sV -sC -oN "$OUTDIR/network/scan_results.txt" "$NETWORK_TARGET"

  echo "Step 2: Checking services against known CVEs..."
  nmap -sV --script vulners -oN "$OUTDIR/network/cve_results.txt" "$NETWORK_TARGET"

  echo "Network scan done. See $OUTDIR/network/"
  echo ""
fi

# ===================================================
# WEB LAB SCAN
# ===================================================
if [ -n "$WEB_TARGET" ]; then
  echo "=== Web lab scan: $WEB_TARGET ==="
  mkdir -p "$OUTDIR/web"

  echo "Step 1: Finding open ports and the web server version..."
  nmap -sV -sC -p 80,443 -oN "$OUTDIR/web/scan_results.txt" "$WEB_TARGET"

  if command -v nikto &>/dev/null; then
    echo "Step 2: Scanning the web app with nikto..."
    nikto -h "$WEB_TARGET" -o "$OUTDIR/web/nikto_results.txt"
  else
    echo "nikto not installed - skipping (sudo apt install nikto)"
  fi

  echo "Web scan done. See $OUTDIR/web/"
  echo ""
fi

# ===================================================
# Done
# ===================================================
echo "All finished! Results saved in: $OUTDIR"