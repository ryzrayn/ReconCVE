# ReconCVE

A Bash tool that scans lab machines for open services and checks them
against known CVEs (Common Vulnerabilities and Exposures). Supports two
scan modes — a **network/server** target (e.g. Metasploitable2) and a
**web lab** target (e.g. DVWA, bWAPP) — which can be run separately or
together in one pass.

Built for a cybersecurity coursework assignment.

> ⚠️ **For lab use only.** Only run this against machines you own or
> have explicit permission to test, such as a Metasploitable2 VM or a
> web lab provided by your course. Scanning systems without permission
> is illegal in most places.

## What it does

### Network/Server mode (`--network`)
1. Scans open ports and service versions with `nmap -sV -sC`.
2. Checks those versions against known CVEs with `nmap --script vulners`.

### Web mode (`--web`)
1. Scans the web server's port(s) and version with `nmap -sV -sC -p 80,443`.
2. Runs `nikto` against the web app to find outdated software,
   dangerous files, and common misconfigurations.

Each run saves all output into one timestamped folder under `results/`,
split into `network/` and `web/` subfolders as applicable.

## Requirements

- Linux (tested on Kali/Ubuntu)
- [`nmap`](https://nmap.org/)
- [`nikto`](https://cirt.net/Nikto2) (for web mode)
- The `vulners` NSE script, for CVE lookups:

```bash
sudo apt install nmap nikto
git clone https://github.com/vulnersCom/nmap-vulners ~/.nmap/scripts/
nmap --script-updatedb
```

- One or more lab VMs to scan (Metasploitable2, DVWA, bWAPP, etc.),
  reachable on the same network as your attacker machine (e.g. same
  VirtualBox Host-only or Internal Network).

## Setup

```bash
git clone https://github.com/ryzrayn/ReconCVE.git
cd ReconCVE
chmod +x scan.sh
```

## Usage

```bash
./scan.sh [options]
```

| Option           | Description                                  |
|------------------|-----------------------------------------------|
| `--network <ip>` | Scan a network/server target (nmap + CVE)     |
| `--web <ip>`     | Scan a web lab target (nmap + nikto)          |
| `-h`, `--help`   | Show usage help and exit                       |

### Examples

```bash
./scan.sh --network 192.168.56.102
./scan.sh --web 192.168.56.103
./scan.sh --network 192.168.56.102 --web 192.168.56.103
./scan.sh --help
```

## Finding your target IPs

Inside each lab VM:

```bash
ifconfig
# or, on minimal installs:
ip addr show
```

Look for the IP under the active network interface (often `eth0`),
usually something like `192.168.56.x` or `10.0.2.x` depending on your
VM network mode. Test connectivity first with:

```bash
ping <target-ip>
```

## Output

Each run creates `results/results-YYYY-MM-DD_HHMM/` containing:

| Path                        | Contents                                 |
|-----------------------------|---------------------------------------------|
| `network/scan_results.txt`  | Open ports, services, version numbers        |
| `network/cve_results.txt`   | Matching CVEs and severity scores            |
| `web/scan_results.txt`      | Web server port(s) and version               |
| `web/nikto_results.txt`     | Web app vulnerability findings                |

## Example workflow

1. Start your lab VM(s) and note their IPs (`ifconfig`).
2. Run `./scan.sh --network <ip> --web <ip>` from your attacker machine.
3. Open the results folder and review `cve_results.txt` and
   `nikto_results.txt`.
4. Research the listed CVEs/findings further (e.g. with `searchsploit`
   or Metasploit) for your write-up in `docs/report.md`.

## Notes

- This tool only performs **scanning and identification** — it does
  not exploit anything. It's meant as the recon stage of a larger
  assessment.
- If `vulners` returns nothing, confirm it's installed in
  `~/.nmap/scripts/` and that `nmap --script-updatedb` has been run.
- If `nikto` isn't installed, the web scan step is skipped with a
  warning rather than failing the whole script.

## License

For educational use as part of coursework.
