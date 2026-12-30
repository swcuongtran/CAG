"""Reproducible downloader for official Cybersecurity benchmarks and MITRE ATT&CK STIX 2.1.

Downloads into `data/cyber/` (idempotent; skips already-downloaded files):
1. MITRE ATT&CK Enterprise STIX 2.1 JSON (`mitre/enterprise-attack.json`, ~55.7 MB)
   Source: https://github.com/mitre-attack/attack-stix-data
2. AIT Alert Data Set (`ait_ads/`, ~96.2 MB zip + labels.csv, Zenodo DOI: 10.5281/zenodo.8263181)
   8 multi-step enterprise attack networks (fox, harrison, russellmitchell, santos, shaw,
   wardbeck, wheeler, wilson) with Suricata, Wazuh, and AMiner alerts + ground-truth attack stages.
3. DistriNet Improved CIC-IDS2017 (`distrinet_cicids2017/`, ~333.8 MB zip)
   Official KU Leuven WTMC 2021 corrected CICFlowMeter flow dataset.
"""

from __future__ import annotations

import argparse
import shutil
import ssl
import urllib.request
import zipfile
from pathlib import Path

HEADERS = {"User-Agent": "Mozilla/5.0 (CA-DBN Reproducible Research Downloader)"}
CTX = ssl.create_default_context()

URLS = {
    "mitre_stix": (
        "https://raw.githubusercontent.com/mitre-attack/attack-stix-data/master/enterprise-attack/enterprise-attack.json",
        "mitre/enterprise-attack.json",
    ),
    "ait_labels": (
        "https://zenodo.org/records/8263181/files/labels.csv?download=1",
        "ait_ads/labels.csv",
    ),
    "ait_zip": (
        "https://zenodo.org/records/8263181/files/ait_ads.zip?download=1",
        "ait_ads/ait_ads.zip",
    ),
    "distrinet_zip": (
        "https://downloads.distrinet-research.be/WTMC2021/Dataset/dataset.zip",
        "distrinet_cicids2017/dataset.zip",
    ),
}


def download_file(url: str, dest: Path, min_bytes: int = 1000) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists() and dest.stat().st_size >= min_bytes:
        print(f"[SKIP] {dest} already exists ({dest.stat().st_size / 1e6:.2f} MB)")
        return
    tmp = dest.with_suffix(dest.suffix + ".part")
    print(f"[DOWN] {url} -> {dest}")
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=120, context=CTX) as resp, open(tmp, "wb") as out:
        total = int(resp.headers.get("Content-Length") or 0)
        copied = 0
        last_pct = -10
        while True:
            chunk = resp.read(1024 * 1024)
            if not chunk:
                break
            out.write(chunk)
            copied += len(chunk)
            if total > 0:
                pct = int(100 * copied / total)
                if pct >= last_pct + 20:
                    print(f"       {pct}% ({copied / 1e6:.1f} / {total / 1e6:.1f} MB)", flush=True)
                    last_pct = pct
    shutil.move(str(tmp), str(dest))
    print(f"[DONE] {dest} ({dest.stat().st_size / 1e6:.2f} MB)", flush=True)


def download_and_extract(key: str, root: Path, marker_name: str, min_bytes: int) -> None:
    """Skip both steps when the archive was already extracted, so the .zip can be deleted afterwards."""
    url, rel = URLS[key]
    zip_path = root / rel
    extract_dir = zip_path.parent / "extracted"
    if (extract_dir / marker_name).exists():
        print(f"[SKIP] {zip_path.name} already extracted in {extract_dir}")
        return
    download_file(url, zip_path, min_bytes=min_bytes)
    extract_zip(zip_path, extract_dir, marker_name)


def extract_zip(zip_path: Path, extract_dir: Path, marker_name: str) -> None:
    marker = extract_dir / marker_name
    if marker.exists():
        print(f"[SKIP] Already extracted {zip_path.name} -> {extract_dir}")
        return
    print(f"[UNZIP] Extracting {zip_path} -> {extract_dir} ...", flush=True)
    extract_dir.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(zip_path, "r") as zf:
        zf.extractall(extract_dir)
    marker.write_text("ok\n", encoding="utf-8")
    print(f"[DONE] Extracted {len(list(extract_dir.rglob('*')))} entries in {extract_dir}", flush=True)


def main() -> None:
    parser = argparse.ArgumentParser(description="Download official cybersecurity benchmarks & MITRE STIX 2.1")
    parser.add_argument("--data-dir", type=str, default="data/cyber", help="Target directory under workspace")
    parser.add_argument("--skip-distrinet", action="store_true", help="Skip 334MB DistriNet CIC-IDS2017 zip")
    args = parser.parse_args()

    root = Path(args.data_dir)
    download_file(URLS["mitre_stix"][0], root / URLS["mitre_stix"][1], min_bytes=10_000_000)
    download_file(URLS["ait_labels"][0], root / URLS["ait_labels"][1], min_bytes=500)
    download_and_extract("ait_zip", root, ".extracted_ok", min_bytes=50_000_000)

    if not args.skip_distrinet:
        download_and_extract("distrinet_zip", root, ".extracted_ok", min_bytes=100_000_000)


if __name__ == "__main__":
    main()
