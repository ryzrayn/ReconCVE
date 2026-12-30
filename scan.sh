#!/usr/bin/env bash

# ReconCVE - Network/Server + Web Application Scanner

NETWORK_TARGET=""
WEB_TARGET=""

# Help message

show_help() {
  cat << EOF
ReconCVE - Network/Server + Web Application Scanner

Usage:
  ./scan.sh [options]

Options:
  --network <ip>          Scan a network/server target (nmap + CVE lookup)
  --web <target>           Scan a web target. Accepts:
                             - a bare IP or domain     (checks port 80 AND 443)
                             - ip:port or domain:port  (e.g. 192.168.1.5:3000)
                             - a full URL              (e.g. https://example.com)
  -h, --help                Show this help message and exit

Examples:
  ./scan.sh --network 192.168.56.102
  ./scan.sh --web 192.168.56.103
  ./scan.sh --web 192.168.122.1:3000
  ./scan.sh --web https://example.com

Notes:
  - At least one of --network or --web must be given.
  - Results are saved in results/results-<date>_<time>/
  - For lab use only. Only scan machines you own or have permission to test.
EOF
}

# Parse arguments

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

# Make one results folder for this run

mkdir -p results
OUTDIR="results/results-$(date +%F_%H%M)"
mkdir -p "$OUTDIR"
echo "Results will be saved in: $OUTDIR"
echo ""

# NETWORK / SERVER SCAN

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

# WEB TARGET SCAN

if [ -n "$WEB_TARGET" ]; then

  RAW_TARGET="$WEB_TARGET"
  SCHEME="http"
  SCHEME_GIVEN=false

  # Strip a URL scheme if present (http:// or https://)
  if [[ "$RAW_TARGET" == https://* ]]; then
    SCHEME="https"
    SCHEME_GIVEN=true
    RAW_TARGET="${RAW_TARGET#https://}"
  elif [[ "$RAW_TARGET" == http://* ]]; then
    SCHEME="http"
    SCHEME_GIVEN=true
    RAW_TARGET="${RAW_TARGET#http://}"
  fi

  # Strip any trailing path (e.g. example.com/login -> example.com)
  RAW_TARGET="${RAW_TARGET%%/*}"

  # Split host[:port].
  # - If a port is given, use it.
  # - Else if a scheme was given (http/https), use that scheme's default port.
  # - Else (nothing given at all), check both 80 and 443.
  PORT_GIVEN=true
  if [[ "$RAW_TARGET" == *:* ]]; then
    WEB_HOST="${RAW_TARGET%%:*}"
    WEB_PORT="${RAW_TARGET##*:}"
  else
    WEB_HOST="$RAW_TARGET"
    if [[ "$SCHEME_GIVEN" == "true" ]]; then
      if [[ "$SCHEME" == "https" ]]; then
        WEB_PORT="443"
      else
        WEB_PORT="80"
      fi
    else
      PORT_GIVEN=false
      WEB_PORT="80,443"
    fi
  fi

  echo "=== Web target scan: $WEB_HOST (port $WEB_PORT) ==="
  mkdir -p "$OUTDIR/web"

  echo "Step 1: Finding the web server version on port(s) $WEB_PORT..."
  nmap -sV -sC -p "$WEB_PORT" -oN "$OUTDIR/web/scan_results.txt" "$WEB_HOST"

  if [[ "$PORT_GIVEN" == "false" ]]; then
    echo "Step 2: Scanning http://$WEB_HOST:80 with nikto..."
    nikto -h "http://$WEB_HOST:80" -o "$OUTDIR/web/nikto_results_80.txt" || true

    echo "Step 2: Scanning https://$WEB_HOST:443 with nikto..."
    nikto -h "https://$WEB_HOST:443" -o "$OUTDIR/web/nikto_results_443.txt" || true
  else
    echo "Step 2: Scanning $SCHEME://$WEB_HOST:$WEB_PORT with nikto..."
    nikto -h "$SCHEME://$WEB_HOST:$WEB_PORT" -o "$OUTDIR/web/nikto_results.txt"
  fi

  echo "Web scan done. See $OUTDIR/web/"
  echo ""
fi

echo "All finished! Results saved in: $OUTDIR"