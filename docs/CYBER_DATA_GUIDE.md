# Hướng Dẫn Tải & Chuẩn Bị Dữ Liệu Cybersecurity (CA-DBN / MC-CD-DBN)

Tài liệu này hướng dẫn đầy đủ cách tải, giải nén, kiểm tra, tiền xử lý và nạp kho tri thức vào Neo4j cho **2 bộ dataset an ninh mạng thực tế** cùng **bộ MITRE ATT&CK Enterprise STIX 2.1** được sử dụng trong project CA-DBN.

---

## 1. Tổng quan các nguồn dữ liệu

| STT | Bộ dữ liệu | Nguồn chính thức | File tải về | Dung lượng nén / tải | Dung lượng sau giải nén | Vai trò trong CA-DBN |
| :---: | :--- | :--- | :--- | :---: | :---: | :--- |
| 1 | **MITRE ATT&CK Enterprise STIX 2.1** | [mitre-attack/attack-stix-data](https://github.com/mitre-attack/attack-stix-data) | `enterprise-attack.json` | ~53.1 MiB (~55.7 MB) | ~53.1 MiB | Kho tri thức RAG & đối sách (`M1xxx`), kỹ thuật/tiểu kỹ thuật (`Txxxx`) nhúng vector `bge-m3` 1024 chiều |
| 2 | **AIT Alert Data Set (AIT-ADS)** | [Zenodo DOI: 10.5281/zenodo.8263181](https://zenodo.org/records/8263181) | `labels.csv` + `ait_ads.zip` | ~91.8 MiB (~96.2 MB) | ~2.76 GiB (16 file JSON) | Dữ liệu chính: 8 mạng doanh nghiệp tấn công đa giai đoạn (Wazuh HIDS, Suricata NIDS, AMiner) |
| 3 | **DistriNet Improved CIC-IDS2017** | [KU Leuven WTMC 2021](https://downloads.distrinet-research.be/WTMC2021/tools_datasets.html) | `dataset.zip` | ~318.4 MiB (~333.8 MB) | ~1.07 GiB (5 file CSV) | Dữ liệu đối chứng: lưu lượng mạng đã sửa lỗi CICFlowMeter (5 ngày Monday–Friday) |

Tổng dung lượng thô sau khi tải và giải nén đầy đủ: **~4.3 GiB** (chỉ tính riêng `data/cyber/`).

---

## 2. Yêu cầu trước khi tải

- **Python** 3.10+ đã cài các gói trong `requirements.txt` (cần có `pandas`, `numpy`, `pyarrow`, `scikit-learn`, `scipy`, `torch`, `requests`, `neo4j`).
- **Dung lượng ổ đĩa trống tối thiểu:** `6 GB` (để chứa file `.zip`, file giải nén, `.parquet` trung gian và cache vector).
- **Ollama** (tùy chọn nếu chỉ tải data; **bắt buộc** khi tạo vector embedding `bge-m3` hoặc chạy đánh giá LLM `llama3.1:8b`):
  ```powershell
  ollama pull bge-m3
  ollama pull llama3.1:8b
  ```
- **Neo4j Desktop / Docker / AuraDB** (tùy chọn, chỉ cần nếu muốn đẩy trực tiếp đồ thị & vector index lên server qua `--push`).

---

## 3. Cách 1 (Khuyến nghị): Tải tự động bằng script

Script [download_cyber_data.py](file:///c:/Users/Admin/Desktop/CA-DBN/scripts/download_cyber_data.py) hỗ trợ tải lại an toàn (**idempotent** — tự động bỏ qua file đã tải đủ dung lượng và chỉ giải nén một lần nhờ file đánh dấu `.extracted_ok`). Sau khi giải nén có thể xóa 2 file `.zip` (~410 MiB); script sẽ không tải lại.

### Tải trọn bộ cả 3 nguồn dữ liệu
```powershell
python scripts/download_cyber_data.py
```

### Tùy chọn hữu ích
- **Chỉ tải MITRE STIX 2.1 + AIT-ADS** (bỏ qua `dataset.zip` ~318 MiB của DistriNet CIC-IDS2017):
  ```powershell
  python scripts/download_cyber_data.py --skip-distrinet
  ```
- **Tải vào thư mục khác** (mặc định là `data/cyber`):
  ```powershell
  python scripts/download_cyber_data.py --data-dir D:\datasets\cyber
  ```

---

## 4. Cách 2: Tải thủ công bằng trình duyệt hoặc `curl`

Nếu mạng bị gián đoạn hoặc bạn muốn tự tải từng file, hãy tải theo đúng URL dưới đây và đặt vào đúng vị trí trong project:

| Nguồn | URL tải trực tiếp | Đường dẫn lưu trong project |
| :--- | :--- | :--- |
| MITRE STIX 2.1 | `https://raw.githubusercontent.com/mitre-attack/attack-stix-data/master/enterprise-attack/enterprise-attack.json` | `data/cyber/mitre/enterprise-attack.json` |
| AIT-ADS labels | `https://zenodo.org/records/8263181/files/labels.csv?download=1` | `data/cyber/ait_ads/labels.csv` |
| AIT-ADS archive | `https://zenodo.org/records/8263181/files/ait_ads.zip?download=1` | `data/cyber/ait_ads/ait_ads.zip` |
| DistriNet CIC-IDS2017 | `https://downloads.distrinet-research.be/WTMC2021/Dataset/dataset.zip` | `data/cyber/distrinet_cicids2017/dataset.zip` |

Sau đó giải nén vào thư mục `extracted/` tương ứng:

```powershell
# Tạo thư mục đích
New-Item -ItemType Directory -Force data\cyber\ait_ads\extracted, data\cyber\distrinet_cicids2017\extracted | Out-Null

# Giải nén AIT-ADS và DistriNet CIC-IDS2017
Expand-Archive -Path data\cyber\ait_ads\ait_ads.zip -DestinationPath data\cyber\ait_ads\extracted -Force
Expand-Archive -Path data\cyber\distrinet_cicids2017\dataset.zip -DestinationPath data\cyber\distrinet_cicids2017\extracted -Force

# Tạo file đánh dấu để script download_cyber_data.py nhận biết đã giải nén xong
"ok" | Set-Content data\cyber\ait_ads\extracted\.extracted_ok
"ok" | Set-Content data\cyber\distrinet_cicids2017\extracted\.extracted_ok
```

> **Mẹo trên PowerShell với `curl.exe`:** Dùng `curl.exe -L -o <dest> "<url>"` (gõ rõ `curl.exe` để tránh alias `Invoke-WebRequest` của Windows PowerShell 5.1).

---

## 5. Cấu trúc thư mục chuẩn sau khi tải và giải nén

```text
data/cyber/
├── mitre/
│   └── enterprise-attack.json                 (~53.09 MiB)
├── ait_ads/
│   ├── labels.csv                             (< 0.01 MiB)
│   ├── ait_ads.zip                            (~91.75 MiB)
│   ├── ait_ads_windows_v2_30s.parquet         (~0.04 MiB — tạo ở Bước 6)
│   └── extracted/
│       ├── .extracted_ok
│       ├── fox_aminer.json                    (~8.47 MiB)
│       ├── fox_wazuh.json                     (~468.65 MiB)
│       ├── harrison_aminer.json               (~8.29 MiB)
│       ├── harrison_wazuh.json                (~603.59 MiB)
│       ├── russellmitchell_aminer.json        (~3.25 MiB)
│       ├── russellmitchell_wazuh.json         (~43.18 MiB)
│       ├── santos_aminer.json                 (~3.47 MiB)
│       ├── santos_wazuh.json                  (~138.70 MiB)
│       ├── shaw_aminer.json                   (~1.85 MiB)
│       ├── shaw_wazuh.json                    (~71.29 MiB)
│       ├── wardbeck_aminer.json               (~2.46 MiB)
│       ├── wardbeck_wazuh.json                (~92.09 MiB)
│       ├── wheeler_aminer.json                (~9.75 MiB)
│       ├── wheeler_wazuh.json                 (~620.54 MiB)
│       ├── wilson_aminer.json                 (~7.22 MiB)
│       └── wilson_wazuh.json                  (~642.51 MiB)
└── distrinet_cicids2017/
    ├── dataset.zip                            (~318.38 MiB)
    ├── cicids_soc_v2_train_20s.parquet        (~0.05 MiB — tạo ở Bước 6)
    ├── cicids_soc_v2_val_20s.parquet          (~0.03 MiB — tạo ở Bước 6)
    ├── cicids_soc_v2_test_20s.parquet         (~0.03 MiB — tạo ở Bước 6)
    └── extracted/
        ├── .extracted_ok
        ├── Monday-WorkingHours.csv            (~198.60 MiB)
        ├── Tuesday-WorkingHours.csv           (~170.19 MiB)
        ├── Wednesday-WorkingHours.csv         (~278.02 MiB)
        ├── Thursday-WorkingHours.csv          (~179.01 MiB)
        └── Friday-WorkingHours.csv            (~269.52 MiB)
```

---

## 6. Tiền xử lý & tạo tập chia Train/Val/Test

Chạy script [prepare_cyber_splits.py](file:///c:/Users/Admin/Desktop/CA-DBN/scripts/prepare_cyber_splits.py) để gom cửa sổ chuỗi thời gian và lưu cache `.parquet`:

```powershell
python scripts/prepare_cyber_splits.py
```

Kết quả chuẩn cần thấy:
- **AIT-ADS (Cross-Organization Split, cửa sổ 30s):**
  - `Train` (5 tổ chức: `fox`, `harrison`, `russellmitchell`, `santos`, `shaw`): `2,336` dòng (`35` episodes)
  - `Val` (1 tổ chức: `wardbeck`): `395` dòng (`7` episodes)
  - `Test` (2 tổ chức chưa từng thấy: `wheeler`, `wilson`): `774` dòng (`15` episodes)
  - File cache sinh ra: `data/cyber/ait_ads/ait_ads_windows_v2_30s.parquet`
- **AIT-ADS dạng dòng thời gian liên tục (cửa sổ 30s, nên dùng bản này):**
  - `115,047` cửa sổ (khoảng 40 ngày, 8 tổ chức), `113,967` cửa sổ được tính điểm, `953` cửa sổ tấn công
  - Tạo tự động khi chạy `run_ait_stream_benchmark.py`, cache: `data/cyber/ait_ads/ait_ads_stream_v1_30s.parquet`

> **Hai lỗi của bản cắt episode ở trên:** (1) mọi episode lành tính dài đúng 30 cửa sổ, nên vị trí cửa sổ tiết lộ nhãn; (2) nhãn `dnsteal` đánh dấu khoảng thời gian **sau khi** việc tuồn dữ liệu đã dừng, không phải lúc đang diễn ra. Bản dòng thời gian không tính điểm các cửa sổ `dnsteal`/`service_stop` và bỏ giai đoạn exfiltration.
- **DistriNet Improved CIC-IDS2017 (Protected-Host Chronological Split, cửa sổ 20s):**
  - `Train`: `2,820` dòng (`188` episodes)
  - `Val`: `915` dòng (`61` episodes)
  - `Test`: `915` dòng (`61` episodes)
  - File cache sinh ra: `data/cyber/distrinet_cicids2017/cicids_soc_v2_{train,val,test}_20s.parquet`

> Lưu ý: các file `.parquet` không nằm trong repo (`data/` bị gitignore). Nếu bạn chép chúng và `labels.csv` từ máy khác sang, benchmark chạy được mà không cần ~3.9 GiB log thô.
>
> CIC-IDS2017 không có khoảng đệm giữa các tập: 8/61 episode test nằm ngay cạnh một episode train/val của cùng máy (3/26 episode có tấn công).

---

## 7. Nạp kho tri thức MITRE ATT&CK STIX 2.1 vào Neo4j & Vector Cache

Đảm bảo **Ollama** đang chạy (`http://localhost:11434`) và đã pull model `bge-m3`:

### Chỉ tạo vector cache `bge-m3` (1024d) + file `.cypher` (không cần Neo4j chạy)
```powershell
python scripts/ingest_cyber_to_neo4j.py
```
File sinh ra:
- `outputs/kg_cache/cyber_ait_ads_mitre_kg_*.jsonl` (`470` đơn vị: `5` playbook + `465` kỹ thuật MITRE)
- `outputs/kg_cache/cyber_cicids_mitre_kg_*.jsonl` (`287` đơn vị: `6` playbook + `281` kỹ thuật MITRE)
- `outputs/neo4j/cyber_ait_ads_mitre_kg.cypher`
- `outputs/neo4j/cyber_cicids_mitre_kg.cypher`

### Đẩy trực tiếp lên Neo4j đang chạy (kèm Dual HNSW Vector Index)
```powershell
$env:NEO4J_PASSWORD="your_neo4j_password"
python scripts/ingest_cyber_to_neo4j.py --push --uri bolt://localhost:7687 --user neo4j
```

---

## 8. Kiểm tra tính toàn vẹn & chạy benchmark

```powershell
# 1. Unit test lõi DBN, Định lý 1 (MC-CD-DBN) và luật chặn Contradict trên MITRE playbook
python -m unittest tests.test_cadbn_suite.TestCoreDBNProperties tests.test_cadbn_suite.TestMCCDDBNAndCyberDomains

# 2. Benchmark đầy đủ (AIT-ADS + DistriNet CIC-IDS2017 + 8-Fold LOOO CV + Ablation)
#    Tự động lưu checkpoint vào outputs/cyber_full_benchmark.json. File này đã có sẵn kết quả trong repo nên lệnh
#    dưới sẽ KHÔNG chạy lại; muốn chạy lại từ đầu thì đổi tên file đó trước.
python -u scripts/run_cyber_full_benchmark.py

# 3. Đánh giá live LLM (Llama-3.1-8B) trên 60 ca phân tầng
python -u scripts/run_cyber_llm_eval.py

# 4. Dòng thời gian liên tục: huấn luyện, bảng kết quả, đánh giá LLM
python -u scripts/run_ait_stream_benchmark.py
python scripts/run_ait_stream_report.py
python -u scripts/run_ait_stream_llm_eval.py
```

---

## 9. Lưu ý khi push dataset lên GitHub

Hiện tại [.gitignore](file:///c:/Users/Admin/Desktop/CA-DBN/.gitignore) đang **chặn toàn bộ thư mục `data/`** để repo GitHub luôn gọn nhẹ và không vướng giới hạn `100 MiB/file` của GitHub (có 11 file thô lớn hơn 100 MiB):
- `wilson_wazuh.json` (`642.51 MiB`), `wheeler_wazuh.json` (`620.54 MiB`), `harrison_wazuh.json` (`603.59 MiB`), `fox_wazuh.json` (`468.65 MiB`), `santos_wazuh.json` (`138.70 MiB`)
- `dataset.zip` (`318.38 MiB`)
- 5 file CSV gốc `*-WorkingHours.csv` (`170.19 – 278.02 MiB` mỗi file)

**Hai lựa chọn khi đẩy lên GitHub:**
1. **Dùng Git LFS** (lưu ý gói GitHub Free chỉ có `1 GB` dung lượng + `1 GB/tháng` băng thông LFS, nên trọn bộ ~3.9 GiB cần gói LFS trả phí hoặc host riêng):
   ```powershell
   git lfs install
   git lfs track "data/cyber/**/*.zip" "data/cyber/**/*.csv" "data/cyber/**/*_wazuh.json"
   git add .gitattributes .gitignore data/cyber
   ```
2. **Chỉ push bản nhỏ (< 100 MiB, khuyên dùng cho GitHub thường):** Chỉ track `enterprise-attack.json` (`53.09 MiB`, GitHub cảnh báo vàng nhưng cho phép push), `labels.csv`, các file `.parquet` (`~0.15 MiB`), `outputs/kg_cache/cyber_*`, `outputs/neo4j/*.cypher`, `outputs/cyber_full_benchmark.json` và hướng dẫn người clone chạy `python scripts/download_cyber_data.py` khi cần log thô.

---

## 10. Xử lý lỗi thường gặp

| Triệu chứng | Nguyên nhân & Cách khắc phục |
| :--- | :--- |
| `TimeoutError` khi tải từ Zenodo | Máy chủ Zenodo thỉnh thoảng phản hồi chậm. Chạy lại `python scripts/download_cyber_data.py` (file đã tải xong sẽ tự được `[SKIP]`). |
| Còn file `*.part` trong `data/cyber/` | Lần tải trước bị ngắt giữa chừng. Xóa file `.part` đó rồi chạy lại script tải. |
| `ModuleNotFoundError: No module named 'pyarrow'` | Chạy `pip install pyarrow` để đọc/ghi cache `.parquet`. |
| `emb_dim=0` khi chạy `ingest_cyber_to_neo4j.py` | Ollama chưa chạy hoặc chưa tải `bge-m3`. Khởi động Ollama và chạy `ollama pull bge-m3`, sau đó chạy lại script. |
| `ConnectionRefusedError` ở cổng `7687` | Neo4j Desktop/Docker chưa start DBMS. Khởi động database trước khi truyền cờ `--push`. |
| `FileNotFoundError` khi chạy `prepare_cyber_splits.py` | Thiếu thư mục `extracted/` hoặc thiếu file `labels.csv`. Chạy lại `python scripts/download_cyber_data.py`. |
| Push GitHub báo `exceeds GitHub's file size limit of 100.00 MB` | Chưa cấu hình Git LFS cho các file > 100 MiB hoặc chưa ignore lại thư mục `extracted/` và `dataset.zip` (xem Mục 9). |
