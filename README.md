# ReconCVE

A Bash tool that scans lab machines and web applications for open
services and checks them against known CVEs (Common Vulnerabilities
and Exposures). Supports two scan modes — a **network/server** target
(e.g. Metasploitable2) and a **web** target (e.g. DVWA, Juice Shop, or
any web app/domain) — which can be run separately or together in one
pass.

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
Accepts a flexible target:
- a bare IP or domain (checks **both** port 80 and 443)
- `ip:port` or `domain:port` (e.g. `192.168.1.5:3000`)
- a full URL (e.g. `https://example.com`, uses that scheme's port)

For each target:
1. Scans the resolved port(s) and the web server's version with `nmap -sV -sC`.
2. Runs `nikto` against the web app to find outdated software,
   dangerous files, and common misconfigurations.

Each run saves all output into one timestamped folder under `results/`,
split into `network/` and `web/` subfolders as applicable.

## Requirements

- Linux (tested on Kali/Ubuntu)
- [`nmap`](https://nmap.org/)
- [`nikto`](https://cirt.net/Nikto2)
- The `vulners` NSE script, for CVE lookups:

```bash
sudo apt install nmap nikto
git clone https://github.com/vulnersCom/nmap-vulners ~/.nmap/scripts/
nmap --script-updatedb
```

- One or more lab VMs or containers to scan (Metasploitable2, DVWA,
  Juice Shop, etc.), reachable from your attacker machine.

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

| Option           | Description                                     |
|------------------|---------------------------------------------------|
| `--network <ip>` | Scan a network/server target (nmap + CVE)          |
| `--web <target>` | Scan a web target (nmap + nikto); see formats above |
| `-h`, `--help`   | Show usage help and exit                            |

### Examples

```bash
./scan.sh --network 192.168.56.102
./scan.sh --web 192.168.56.103                  # checks port 80 and 443
./scan.sh --web 192.168.122.1:3000              # e.g. Juice Shop
./scan.sh --web 127.0.0.1:4280                  # e.g. DVWA
./scan.sh --web https://example.com             # scans port 443 only
./scan.sh --network 192.168.56.102 --web 192.168.122.1:3000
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

For Docker-based labs (DVWA, Juice Shop), use `docker ps` to confirm
the container is running and check its port mapping.

## Output

Each run creates `results/results-YYYY-MM-DD_HHMM/` containing:

| Path                            | Contents                                   |
|----------------------------------|---------------------------------------------|
| `network/scan_results.txt`       | Open ports, services, version numbers        |
| `network/cve_results.txt`        | Matching CVEs and severity scores            |
| `web/scan_results.txt`           | Web server port(s) and version                |
| `web/nikto_results.txt`          | Web app vulnerability findings                |

(When no port is given for `--web`, nikto results are split into
`nikto_results_80.txt` and `nikto_results_443.txt`.)

## Example workflow

1. Start your lab VM(s)/container(s) and note their IPs and ports.
2. Run `./scan.sh --network <ip> --web <ip:port>` from your attacker machine.
3. Open the results folder and review `cve_results.txt` and
   `nikto_results*.txt`.
4. Research the listed CVEs/findings further (e.g. with `searchsploit`
   or Metasploit) for your write-up in `docs/report.md`.

## Notes

- This tool only performs **scanning and identification** — it does
  not exploit anything. It's meant as the recon stage of a larger
  assessment.
- If `vulners` returns nothing, confirm it's installed in
  `~/.nmap/scripts/` and that `nmap --script-updatedb` has been run.

## License

For educational use as part of coursework.
