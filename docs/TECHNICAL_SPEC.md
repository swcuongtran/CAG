# CAG-DBN (CA-DBN) — Bản Đặc Tả Toán Học, Chốt Dataset Ba Miền & Tiến Độ Triển Khai

> **Phiên bản:** 1.4 (Cập nhật ngày 19/12/2026)  
> **Mục tiêu:** Chuẩn hóa toàn bộ hình thức toán học, cơ chế suy luận xác suất có giới hạn, định nghĩa trọng số cạnh/đường đi, 3 Domain Plugin (gồm **dữ liệu bệnh viện thật `MEDdataset`**), bảng định vị với công trình SOTA, và theo dõi tiến độ triển khai thực tế.

---

## PHẦN A. ĐẶC TẢ TOÁN HỌC CHÍNH THỨC (DOMAIN-AGNOSTIC CORE)

### 1. Biểu diễn Mạng Bayes Động 2 lát cắt (2T-DBN)

Với mỗi thực thể $u$ (một động cơ hoặc một host/phiên mạng) theo dõi theo chuỗi thời gian rời rạc $t = 1, 2, \dots, T$, tập biến tại lát cắt $t$ được phân hoạch thành 3 nhóm rời nhau:

$$\mathcal{V}_t = \mathcal{S}_t \cup \mathcal{O}_t \cup \mathcal{M}_t$$

- **Biến trạng thái suy luận ẩn** $\mathcal{S}_t = \{S_{1,t}, \dots, S_{m,t}\}$: rời rạc (nhị phân $\{0,1\}$ hoặc phân bậc $\{\text{Normal}, \text{Elevated}, \text{Critical}\}$), gồm:
  - Nguyên nhân gốc / giả thuyết $\mathcal{S}_t^{\text{root}}$ (vd: lỗi bộ phận động cơ, chiến thuật tấn công),
  - Trạng thái cơ chế trung gian $\mathcal{S}_t^{\text{mid}}$,
  - Trạng thái đích $\mathcal{S}_t^{\text{target}}$ (vd: `Health_Stage`, `Threat_State`).
- **Biến quan sát động** $\mathcal{O}_t = \{O_{1,t}, \dots, O_{p,t}\}$: giá trị rời rạc hóa từ cảm biến/log hiện tại và xu hướng trượt (slopes, deltas).
- **Biến ngữ cảnh / chế độ / yếu tố nhiễu cạnh tranh** $\mathcal{M}_t = \{M_{1,t}, \dots, M_{q,t}\}$: chế độ vận hành, khung giờ, cờ bảo trì/vá lỗi. Đây là các nút cha cạnh tranh tạo ra cấu trúc **collider** ($A \to O \leftarrow M$) để kích hoạt cơ chế *Explaining Away*.

**Ngữ cảnh có cấu trúc** tại bước $t$ là phép gán bằng chứng:
$$C_t = (\mathbf{o}_t, \mathbf{m}_t), \qquad C_{1:t} = (C_1, \dots, C_t)$$

**Đồ thị nền bất biến (Base Prior 2T-DBN)** $G_0 = (B_0, B_\to, \Theta_0)$:
- $B_0 = (\mathcal{V}_0, E_{\text{intra}})$: đồ thị DAG nội lát cắt ($|\mathcal{V}_0| \in [12, 20]$ nút) xác định phân phối tiên nghiệm $P_0(\mathcal{S}_0 \mid \mathbf{m}_0)$.
- $B_\to = (\mathcal{V}_{t-1} \cup \mathcal{V}_t, E_{\text{intra}} \cup E_{\text{inter}})$: chứa các cạnh chuyển trạng thái liên lát cắt $E_{\text{inter}} \subseteq \mathcal{S}_{t-1} \times \mathcal{S}_t$ theo tính chất Markov bậc 1 (gồm tự duy trì trạng thái $S_{i,t-1} \to S_{i,t}$ và leo thang nhân quả $S_{i,t-1} \to S_{j,t}$).
- $\Theta_0 = \{P(X \mid \text{Pa}(X))\}$: bộ bảng xác suất có điều kiện (CPT) ước lượng bằng **MAP với tiên nghiệm Dirichlet** (làm mượt Laplace/Dirichlet với siêu tham số $\alpha > 0$) **chỉ trên tập huấn luyện**, cố định hoàn toàn trong lúc suy luận (**Tính cô lập — Isolation**).

---

### 2. Suy luận Lọc Bayes Có Giới Hạn (KL-Bounded Tempered Filtering)

> **Giải quyết mâu thuẫn giữa Chống nhiễu (Stability) và Hiệu chuẩn (Calibration):**  
> Thay vì nội suy tuyến tính thủ công trên trọng số cạnh sau khi suy luận (dễ làm phá vỡ tính nhất quán xác suất và làm xấu Brier/ECE), ta kiểm soát biến động trực tiếp trong bước cập nhật Bayes bằng **nhiệt độ hợp lý (likelihood tempering)** có ràng buộc miền tin cậy KL-divergence.

Tại bước thời gian $t$:

1. **Bước Dự báo (Predict / Time Update):**
   $$P_{\text{pred}}(\mathcal{S}_t \mid C_{1:t-1}, \mathbf{m}_t) = \sum_{\mathcal{S}_{t-1}} P(\mathcal{S}_t \mid \mathcal{S}_{t-1}, \mathbf{m}_t) \, P(\mathcal{S}_{t-1} \mid C_{1:t-1})$$

2. **Bước Cập nhật Quan sát Có Giảm Chấn (Tempered Measurement Update):**
   $$P_{\gamma_t}(\mathcal{S}_t \mid C_{1:t}) = \frac{1}{Z_t(\gamma_t)} \, P(\mathbf{o}_t \mid \mathcal{S}_t, \mathbf{m}_t)^{\gamma_t} \, P_{\text{pred}}(\mathcal{S}_t \mid C_{1:t-1}, \mathbf{m}_t)$$
   trong đó $Z_t(\gamma_t) = \sum_{\mathcal{S}_t} P(\mathbf{o}_t \mid \mathcal{S}_t, \mathbf{m}_t)^{\gamma_t} \, P_{\text{pred}}(\mathcal{S}_t \mid C_{1:t-1}, \mathbf{m}_t)$ và $\gamma_t \in (0, \gamma_{\max}] \subseteq (0, 1]$.

3. **Ràng buộc Miền Tin Cậy KL-Divergence (Trust-Region Bound):**
   Chọn $\gamma_t$ là giá trị lớn nhất trong $(0, \gamma_{\max}]$ thỏa mãn:
   $$D_{\text{KL}}\!\left(P_{\gamma_t}(\mathcal{S}_t \mid C_{1:t}) \,\Big\|\, P_{\text{pred}}(\mathcal{S}_t \mid C_{1:t-1}, \mathbf{m}_t)\right) \le \varepsilon_{\max}$$

**Tính chất toán học của Mệnh đề 1 (và ranh giới với tính chất thực nghiệm):**
- Đặt $\ell(\mathcal{S}_t) = \log P(\mathbf{o}_t \mid \mathcal{S}_t, \mathbf{m}_t)$ và $g(\gamma) = D_{\text{KL}}(P_\gamma \| P_{\text{pred}})$. Do $P_\gamma$ là họ mũ nghiêng (exponential tilting) từ $P_{\text{pred}}$, ta có đẳng thức giải tích chính xác:
  $$\frac{d}{d\gamma} g(\gamma) = \gamma \, \operatorname{Var}_{P_\gamma}\!\big(\ell(\mathcal{S}_t)\big) \ge 0$$
- **Phân tách trường hợp đơn điệu nghiêm ngặt và trường hợp suy biến:**
  1. Nếu $\ell$ không phải hằng số trên $\operatorname{supp}(P_{\text{pred}})$ ($\operatorname{Var}_{P_{\text{pred}}}(\ell) > 0$), thì $\operatorname{Var}_{P_\gamma}(\ell) > 0$ nên $g(\gamma)$ **tăng nghiêm ngặt** trên $[0, \gamma_{\max}]$.
  2. Nếu $\ell$ là hằng số trên $\operatorname{supp}(P_{\text{pred}})$ (ví dụ bước $t$ bị khuyết toàn bộ biến quan sát nên $\ell \equiv 0$), thì $P_\gamma \equiv P_{\text{pred}}$ và $g(\gamma) \equiv 0 \le \varepsilon_{\max}$ với mọi $\gamma$.
  Trong cả hai trường hợp, với mọi $\varepsilon_{\max} > 0$, tập khả thi $\{\gamma \in [0, \gamma_{\max}] : g(\gamma) \le \varepsilon_{\max}\}$ luôn là một đoạn đóng $[0, \gamma_t^*]$ có cận trên cực đại khả thi $\gamma_t^*$ xác định duy nhất ($\gamma_t^* = \gamma_{\max}$ nếu $g(\gamma_{\max}) \le \varepsilon_{\max}$, ngược lại là nghiệm duy nhất của $g(\gamma_t^*) = \varepsilon_{\max}$ tìm bằng chia đôi 32 bước), đồng thời chặn độ dịch chuyển xác suất biên theo bất đẳng thức Pinsker: $|P_{\gamma_t^*}(E) - P_{\text{pred}}(E)| \le \sqrt{\varepsilon_{\max}/2}$.
- **Phạm vi định lý:** Mệnh đề 1 chỉ chứng minh tính xác định của bài toán tối ưu, hội tụ tất định của tìm kiếm nhị phân, bảo toàn chuẩn hóa phân phối hậu nghiệm và cận trên độ dịch chuyển 1 bước; mệnh đề **không** tự động chứng minh ECE/Brier luôn giảm trên mọi phân phối dữ liệu, không cấm lật nhãn $\arg\max$ khi $P_{\text{pred}}$ nằm sát biên quyết định, và không chứng minh LLM không bao giờ ảo giác (các tính chất hệ thống này phải được kiểm chứng thực nghiệm ở Phần E).
- Hai siêu tham số $(\gamma_{\max}, \varepsilon_{\max})$ đảm nhiệm **hai vai trò trực giao** (cùng với chuyển tiếp Markov):
  1. **Chuyển tiếp Markov $T(\mathbf{m}_t)$:** Đóng góp chính vào cải thiện phân loại chuỗi thời gian và giữ trạng thái qua các ngày khuyết xét nghiệm (`Macro-F1: 0.641 -> 0.723`).
  2. **Giảm chấn hàm hợp lý toàn cục ($\gamma_{\max} < 1$):** Khử hiện tượng đếm trùng bằng chứng giữa các kênh quan sát tương quan có điều kiện, đóng góp chính vào **hiệu chuẩn xác suất (Calibration)** trên dữ liệu sạch (`ECE: 0.060 -> 0.045 -> 0.025`).
  3. **Ràng buộc vùng tin cậy KL ($\varepsilon_{\max}$):** Đóng vai trò **cầu chì an toàn phần đuôi (tail-spike circuit breaker)** chống nhiễu đột biến đa kênh 1 ngày (`Spike Brier: 1.067 -> 0.833 -> 0.755`). Ngưỡng vừa phải $\varepsilon_{\max}=1.50$ chỉ kích hoạt ở `1.9%` số bước sạch để không gây trễ chuyển pha, trong khi ngưỡng quá chặt ($\varepsilon_{\max} \le 0.50$, kẹp `20.7%–62.8%` số bước) tạo ra đánh đổi **quán tính chuyển trạng thái (transition inertia)** làm giảm độ nhạy khởi phát biến chứng cấp tính (`Acute Onset: 85.3% -> 81.0% -> 80.6%`, `Clean Macro-F1: 0.723 -> 0.708 -> 0.687`).

#### Bộ nhớ thời gian (tùy chọn theo miền; đang bật cho `med_dengue`)
Miền nào không khai báo các bảng dưới đây thì dùng đúng công thức bậc 1 ở trên.

1. **Chuyển tiếp bậc 2 cho một số nút ẩn:** bảng chuyển tiếp có thêm cha `X_prev2`, tức $P(X_t \mid X_{t-1}, X_{t-2}, \mathbf{m}_t)$. Vector niềm tin mang theo $X_{t-1}$ nên phép lọc vẫn chính xác. $G_0$ không có thêm nút. Trước ngày đầu tiên, $X$ được coi là không hoạt động.
2. **Tiên nghiệm riêng cho ngày quan sát đầu tiên:** $P_1(\mathcal{S}_1 \mid \mathbf{m}_1)$ học từ ngày đầu của mỗi bệnh nhân. Mô hình tĩnh B4 vẫn dùng tiên nghiệm gộp mọi ngày.
3. **Thay đổi ngữ cảnh là bằng chứng về hôm qua:** với nút ngữ cảnh ghi lại việc đã xảy ra, niềm tin hôm qua được cập nhật trước bước dự báo:
   $$P(\mathcal{S}_{t-1} \mid C_{1:t-1}, \mathbf{m}_t) \propto P(\mathbf{m}_t \mid \mathcal{S}_{t-1}, \mathbf{m}_{t-1}) \, P(\mathcal{S}_{t-1} \mid C_{1:t-1})$$
   Cập nhật này nằm trong $P_{\text{pred}}$, nên không bị $\gamma_t$ và $\varepsilon_{\max}$ giới hạn. Phản thực tế *explaining away* giữ nguyên bằng chứng này và chỉ đổi giá trị của ngày $t$.

#### Lớp cảnh báo đỏ (tùy chọn theo miền; đang có cho `med_dengue`)
`DomainPlugin.safety_alerts` so số đo trong ngày với ngưỡng của QĐ 3848 và trả về danh sách `SafetyAlert`. Mỗi cảnh báo có ngưỡng, số trang, cờ "mới hôm nay" và cờ "mâu thuẫn" khi mô hình đang báo ổn định.

- **Một chiều:** cảnh báo đọc kết quả của DBN, nhưng DBN, truy xuất, baseline và LLM không đọc cảnh báo. Đầu vào nằm riêng trong `StructuredContext.safety_signals`.
- **Không qua LLM:** `render_safety_alerts` in cảnh báo bằng mẫu cố định, nên LLM không thể bỏ sót hay viết lại.
- **Theo dõi sốc (`SHOCK_WATCH`):** bật khi bệnh nhân chưa từng sốc, mô hình không báo sốc và $P(\text{sốc}) \ge 0.05$. Ngưỡng chọn bằng kiểm định chéo 5 phần trên 2022–2024.
- **Chưa có luật:** viêm cơ tim (hướng dẫn không nêu ngưỡng troponin), lượng nước tiểu (dữ liệu thiếu cân nặng), tái sốc trong ngày (dữ liệu chỉ theo ngày). Các ngưỡng cần bác sĩ duyệt trước khi dùng thật.

---

### 3. Định nghĩa Chính xác Trọng số Cạnh $w_e^t$ và Chấm điểm Top-K Đường đi

Từ phân phối hậu nghiệm đồng thời $P_t(\mathcal{S}_t) = P_{\gamma_t}(\mathcal{S}_t \mid C_{1:t})$ tại lát cắt $t$, ta tạo bản sao đồ thị trọng số tạm thời $G_t = (V, E_{\text{intra}}, \{w_e^t\})$ mà không sửa $G_0$.

Mỗi nút ẩn $v \in \mathcal{S}_t$ có tập trạng thái kích hoạt (active/anomalous state) ký hiệu là $a_v$ (vd: $v=1$ với biến nhị phân, hoặc $v \in \{\text{Elevated}, \text{Critical}\}$).

#### 3.1. Trọng số cạnh động $w_e^t \in [0, 1]$
Với mỗi cạnh có hướng $e = (u \to v) \in E_{\text{intra}}$:

$$w_{u \to v}^t = \begin{cases} P_t(U_t = a_u, V_t = a_v) & \text{nếu } u, v \in \mathcal{S}_t \text{ (cạnh nhân quả ẩn)} \\[6pt] P_t(U_t = a_u) \cdot P(O_t = o_t \mid U_t = a_u, \mathbf{m}_t) & \text{nếu } u \in \mathcal{S}_t,\; v = O_t \in \mathcal{O}_t \text{ (cạnh bằng chứng)} \\[6pt] P_t(V_t = a_v \mid M_t = m_t) & \text{nếu } u = M_t \in \mathcal{M}_t,\; v \in \mathcal{S}_t \text{ (cạnh ngữ cảnh)} \end{cases}$$

> **Lý do chọn định nghĩa này:** Tránh lỗi suy biến $P(O_t = o_t \mid U_t, C_{1:t}) \equiv 1$ khi nút đích là biến đã quan sát, đồng thời đảm bảo khi một nguyên nhân $U_t$ bị loại trừ bởi *Explaining Away* ($P_t(U_t = a_u) \downarrow$), mọi cạnh xuất phát từ $U_t$ đều giảm trọng số ngay lập tức.

#### 3.2. Điểm số Đường đi Suy luận Khớp Trạng thái Đích (Outcome-Coupled Path Scoring & Diversified Top-K Retrieval)
Một đường đi suy luận nhân quả hợp lệ là một đường đi có hướng trên tầng nút ẩn từ một nguyên nhân gốc đến trạng thái đích:
$$\pi = (v_0 \to v_1 \to \dots \to v_L), \qquad v_0 \in \mathcal{S}_t^{\text{root}},\; v_L \in \mathcal{S}_t^{\text{target}}$$

Với nút đích đa lớp $v_L$, đặt $\mathcal{A}_{v_L}(v_{L-1}) \subseteq \mathcal{A}_{v_L}$ là tập con các trạng thái đích bất thường có xác suất trong CPT $\Theta_0(v_L \mid \text{Pa}(v_L))$ tăng thêm ($>+0.05$) khi $v_{L-1}$ kích hoạt (tránh rò rỉ khối xác suất giữa các hội chứng đích khác nhau khi nguyên nhân cũ còn lưu dấu theo thời gian). Ta tính **log-xác suất hậu nghiệm đồng thời chuẩn hóa theo độ dài**:

$$\operatorname{Score}(\pi \mid C_{1:t}) = \frac{1}{L + 1} \log \max\!\Big(\epsilon,\; P_t\big(V_{0,t} \in \mathcal{A}_{v_0}, \dots, V_{L-1,t} \in \mathcal{A}_{v_{L-1}}, V_{L,t} \in \mathcal{A}_{v_L}(v_{L-1})\big)\Big)$$

với $\epsilon = 10^{-6}$ để ổn định số học. Ở Bước 6 (Path-Guided RAG), vị trí Rank 1 ưu tiên giả thuyết hậu nghiệm MAP-dominant (bao gồm ưu tiên phác đồ hồi phục/xuất viện khi $\arg\max_y P_t(Y_t=y) = y_{\text{inactive}}$), các vị trí $2\dots K$ phân bổ đa dạng hóa theo thứ tự giả thuyết cạnh tranh có $P_t \ge 0.10$, và nhãn `Contradict` chỉ kích hoạt khi yếu tố nhiễu thực sự đè nguyên nhân xuống dưới ngưỡng thống trị ($\max_r P_t(r) < 0.45$) — nâng `GT-Ev@1` từ `0.498 -> 0.737` ($p_t = 0.00055$ so với `B4` `0.687`) và `GT-Rec@3` từ `0.503 -> 0.848`.

---

### 4. Phân bổ Nguyên nhân (Attribution), Explaining Away & Phát hiện Bất đồng

1. **Đóng góp của từng biến ngữ cảnh (Leave-One-Out Log-Odds Attribution):**
   Với mỗi yếu tố quan sát/ngữ cảnh $c_j \in C_t$ và giả thuyết $H \in \mathcal{S}_t$:
   $$\Delta_{\text{attr}}(c_j \to H) = \operatorname{logit}\!\big(P(H=a_H \mid C_{1:t})\big) - \operatorname{logit}\!\big(P(H=a_H \mid C_{1:t} \setminus \{c_j\})\big)$$
   - $\Delta_{\text{attr}} > 0$: bằng chứng $c_j$ **củng cố** giả thuyết $H$.
   - $\Delta_{\text{attr}} < 0$: bằng chứng $c_j$ **bác bỏ / giải thích thay thế (explaining away)** giả thuyết $H$.

2. **Chỉ dấu Explaining Away trong Trace:**
   Khi hai nút cha cạnh tranh $(A, B)$ cùng trỏ vào triệu chứng $O$ ($A \to O \leftarrow B$), hiện tượng *Explaining Away* được ghi nhận tự động khi:
   $$P(A = a_A \mid O = o_t, B = \text{active}) < P(A = a_A \mid O = o_t, B = \text{inactive}) - \tau_{\text{ea}}$$

3. **Kiểm tra Bất đồng Độc lập (Anti-Confirmation Bias — Bước 7):**
   Gọi $p_{\text{DBN}}(Y_t \mid C_{1:t})$ là hậu nghiệm DBN (suy luận **không dùng** nhãn dự đoán của ML) và $p_{\text{ML}}(Y_t \mid X_t)$ là đầu ra của bộ phân loại độc lập (vd: LightGBM / XGBoost). Bật cờ `disagreement_flag = True` khi:
   $$\arg\max_y p_{\text{DBN}}(y) \neq \arg\max_y p_{\text{ML}}(y) \quad \text{HOẶC} \quad D_{\text{JS}}\!\big(p_{\text{DBN}} \,\|\, p_{\text{ML}}\big) > \tau_{\text{disagree}}$$

---

### 5. Quy tắc Rời rạc hóa Chống Rò rỉ (Leakage-Free Discretization)

Với mọi đặc trưng liên tục $x_{j,t}$ (xu hướng trượt, độ dốc, lưu lượng):
- Các ngưỡng phân vùng (quantile hoặc ngưỡng miền chuyên môn: `Normal / Elevated / Critical`) chỉ được học (`fit`) trên **tập Train** của từng miền, đóng băng thành file cấu hình JSON của Domain Plugin và áp dụng (`transform`) lên tập Val/Test.
- Để đảm bảo **Trục 3 (Stability / Irrelevant Perturbation)**, vùng đệm quanh ngưỡng có thể kiểm định độ ổn định trước nhiễu Gaussian biên độ nhỏ ($\sigma_{\text{noise}} \le 0.05 \sigma_{\text{train}}$).

---

## PHẦN B. CHỐT DATASET, ĐỒ THỊ $G_0$ VÀ GROUND TRUTH CHO 2 MIỀN

Hai miền được chọn có đặc thù hoàn toàn đối lập để chứng minh tính tổng quát của lõi CAG-DBN:
- **Miền 1:** Dữ liệu chuỗi thời gian số học liên tục (cảm biến vật lý, suy giảm đơn điệu).
- **Miền 2:** Dữ liệu sự kiện mạng rời rạc & kho tri thức quy chuẩn dày đặc (MITRE ATT&CK).

| Hạng mục | Miền 1: Bảo trì Dự đoán Công nghiệp | Miền 2: An ninh Mạng / SOC |
| :--- | :--- | :--- |
| **Dataset chính (Khuyến nghị)** | **NASA N-CMAPSS** (`DS01`, `DS02`, `DS04`, `DS05`, `DS07` — tổng hợp theo từng chu kỳ bay `cycle`) | **DistriNet Improved CIC-IDS2017** (bản sửa lỗi flow/label của KU Leuven, gom chuỗi theo cửa sổ 60s trên từng `host/src_ip`) |
| **Dataset bổ trợ / Đối chứng** | **Classic NASA C-MAPSS (`FD002`, `FD004`)** (tăng số lượng thực thể lên 500+ động cơ cho kiểm định ECE/Brier) | **UWF-ZeekData22** (tùy chọn mở rộng nếu muốn nhãn chiến thuật MITRE ATT&CK nguyên bản không cần ánh xạ thủ công) |
| **Lý do chọn bản này thay cho bản gốc trong file doc** | C-MAPSS gốc (`FD003/FD004`) **không có nhãn loại lỗi thật** (HPC vs Fan). **N-CMAPSS** cung cấp trực tiếp tham số sức khỏe `T` (lỗi Fan, HPC, HPT, LPT), cờ khởi phát suy giảm `hs` và `flight_class` thật. | CIC-IDS2017 gốc có lỗi CICFlowMeter đã bị cộng đồng chỉ ra. Bản **DistriNet Improved** khắc phục lỗi này và schema $C_t$ được thiết kế **đúng theo dữ liệu flow thật** (không bịa cột PowerShell không tồn tại trong dataset). |
| **Kho tri thức RAG (100% Mở)** | Báo cáo kỹ thuật mở của NASA (NASA/TM-2007-215026, Saxena 2008, Chao 2021 N-CMAPSS) + FAA Turbofan Gas-Path Diagnostics Handbook *(thay cho ISO trả phí)* | **MITRE ATT&CK Enterprise STIX 2.1 JSON** (Tactics, Techniques, Detections, Mitigations) + **CWE** (CWE-307, CWE-89, CWE-79, CWE-400) |
| **Chiến lược Split (Chống Leakage)** | **Entity Split theo `unit_id`** (giữ nguyên tập `test` chuẩn của NASA; tách 20% `unit_id` từ `dev` làm Validation) | **Stratified Temporal Block Split trong từng ngày tấn công** (60% đầu Train / 20% giữa Val / 20% cuối Test, có khoảng đệm thời gian; tránh split theo ngày vì mỗi ngày chứa lớp tấn công khác nhau) |

---

### Chi tiết Miền 1: Bảo trì Dự đoán (NASA N-CMAPSS)

1. **Tổng hợp chuỗi thời gian theo chu kỳ bay (Cycle-Level Aggregation):**
   - Dữ liệu gốc 1Hz trong `.h5` được gom theo `(unit_id, cycle)` thành đặc trưng chu kỳ: giá trị trung bình/p95 theo pha bay (`climb/cruise`), xu hướng trượt so với đường nền 5 chu kỳ đầu (`baseline_delta`), và độ dốc trượt (`rolling_slope` cửa sổ $w=5$ chu kỳ).
   - Quy mô sau khi gom: ~50–65 động cơ chạy đến hỏng (từ `DS01, DS02, DS04, DS05, DS07`), ~4.000+ chu kỳ bay → nhẹ (<50 MB dạng `.parquet`), chạy cực nhanh trên 16GB RAM.

2. **Schema Ngữ cảnh $C_t$ (8 biến lõi):**
   - `flight_stress_regime` $\in \{\text{Low}, \text{Medium}, \text{High}\}$ (từ `TRA`, `Mach`, `alt`, `Fc`)
   - `sensor_calib_drift_flag` $\in \{\text{False}, \text{True}\}$ *(biến phụ trợ / Counterfactual)*
   - `egt_temp_slope` (`T48`, `T50` slope — nhiệt độ tua-bin)
   - `comp_temp_slope` (`T24`, `T30` slope — nhiệt độ máy nén)
   - `pressure_drop_delta` (`P30`, `P50` drop — sụt áp)
   - `fan_core_speed_shift` (`Nf`, `Nc` shift — độ lệch tốc độ quạt/lõi)
   - `fuel_flow_rise` (`Wf` delta — tăng tiêu thụ nhiên liệu)
   - `cycle_age_phase` $\in \{\text{Early}, \text{Mid}, \text{Late}\}$

3. **Cấu trúc DAG $G_0$ (14 nút, có Collider rõ ràng):**
   - **Ngữ cảnh ($\mathcal{M}_t$ — 2 nút):** `Flight_Stress_Regime`, `Sensor_Calib_Drift`
   - **Nguyên nhân gốc ẩn ($\mathcal{S}_t^{\text{root}}$ — 3 nút, có cạnh tự duy trì $S_{i,t-1} \to S_{i,t}$):**
     - `Fan_Degradation` (từ `DS04`)
     - `HPC_Degradation` (từ `DS05`)
     - `Turbine_Degradation` (HPT/LPT từ `DS01`, `DS02`, `DS07`)
   - **Cơ chế trung gian & Đích ($\mathcal{S}_t^{\text{mid/target}}$ — 3 nút):**
     - `Thermal_Efficiency_Loss`, `Pressure_Flow_Loss`
     - `Health_Stage` $\in \{\text{Healthy}, \text{Incipient}, \text{Degraded}, \text{Critical}\}$ (từ `hs` và ngưỡng `RUL`)
   - **Quan sát ($\mathcal{O}_t$ — 6 nút):** `EGT_Temp_Slope`, `Comp_Temp_Slope`, `Pressure_Drop`, `Fan_Core_Speed_Shift`, `Fuel_Flow_Rise`, `Cycle_Age_Phase`
   - **Các Collider phục vụ Explaining Away (Trục 4):**
     - `Turbine_Degradation` $\to$ `EGT_Temp_Slope` $\leftarrow$ `Flight_Stress_Regime` *(Tải bay cao làm tăng EGT mà không phải lỗi tua-bin)*
     - `HPC_Degradation` $\to$ `Comp_Temp_Slope` $\leftarrow$ `Flight_Stress_Regime`
     - `HPC_Degradation` $\to$ `Pressure_Drop` $\leftarrow$ `Sensor_Calib_Drift` *(Nhiễu hiệu chuẩn cảm biến giải thích thay thế cho sụt áp giả)*

4. **Ground-Truth Reasoning Path:**
   Xác định trực tiếp từ nhãn thật của bộ mô phỏng NASA (`T` health modifiers + `hs` + `RUL`):
   - Ví dụ động cơ thuộc `DS05` ở giai đoạn suy giảm (`hs=1`, `RUL < 25`):  
     `HPC_Degradation → Pressure_Flow_Loss → Health_Stage(Degraded/Critical)`
   - Động cơ thuộc `DS01/DS02` ở giai đoạn suy giảm:  
     `Turbine_Degradation → Thermal_Efficiency_Loss → Health_Stage(Degraded/Critical)`

---

### Chi tiết Miền 2: An ninh Mạng / SOC (DistriNet Improved CIC-IDS2017 + MITRE ATT&CK)

1. **Tổng hợp chuỗi thời gian theo Thực thể (Entity Windowing):**
   - Gom các flow theo cặp `(src_ip, dst_ip)` hoặc theo `host_ip` theo cửa sổ thời gian 60 giây ($t = 1, 2, \dots$) để tạo chuỗi diễn tiến thực sự $C_{1:t}$ (cho phép DBN theo dõi tích lũy bằng chứng theo thời gian và chuyển tiếp chiến thuật).

2. **Schema Ngữ cảnh $C_t$ (9 biến lõi — 100% trích từ flow thật + 1 cờ ngữ cảnh SOC):**
   - `time_regime` $\in \{\text{Business\_Hours}, \text{Off\_Hours}\}$ (từ timestamp thực tế)
   - `target_service_type` $\in \{\text{Web\_HTTP}, \text{Auth\_SSH\_FTP}, \text{Multi\_Port}\}$ (từ `dst_port`)
   - `scheduled_admin_activity` $\in \{\text{False}, \text{True}\}$ *(biến phụ trợ / Counterfactual cho Trục 4 — ví dụ quét lỗ hổng định kỳ / load test)*
   - `unique_dst_ports_spike` (độ tăng số cổng đích duy nhất / cửa sổ)
   - `flow_rate_burst_delta` (tốc độ tăng đột biến số flow/giây so với cửa sổ trước)
   - `syn_incomplete_ratio` (tỷ lệ cờ SYN/RST bất thường)
   - `auth_short_flow_burst` (mật độ phiên ngắn lặp lại vào cổng 21/22)
   - `http_payload_anomaly` (bất thường độ dài/tần suất request HTTP trên cổng 80/443)
   - `periodic_beacon_score` (độ đều đặn khoảng cách thời gian giữa các kết nối ra ngoài — đặc trưng C2/Botnet)

3. **Cấu trúc DAG $G_0$ (15 nút, có Collider & Inter-Slice Kill Chain):**
   - **Ngữ cảnh ($\mathcal{M}_t$ — 3 nút):** `Time_Regime`, `Target_Service_Type`, `Scheduled_Admin_Activity`
   - **Chiến thuật tấn công ẩn ($\mathcal{S}_t^{\text{tactic}}$ — 5 nút):**
     - `Recon_TA0043` (PortScan)
     - `CredAccess_TA0006` (FTP/SSH-Patator)
     - `InitialAccess_TA0001` (Web Attacks: SQLi/XSS/Web Brute)
     - `C2_TA0011` (Botnet / Infiltration)
     - `Impact_DoS_TA0040` (DoS Hulk / GoldenEye / Slowloris / DDoS)
   - **Cạnh liên lát cắt ($E_{\text{inter}}$):** Tự duy trì $S_{i,t-1} \to S_{i,t}$ + chuyển giai đoạn kill-chain (`Recon_{t-1} → CredAccess_t`, `Recon_{t-1} → InitialAccess_t`, `InitialAccess_{t-1} → C2_t`).
   - **Trạng thái đích ($\mathcal{S}_t^{\text{target}}$ — 1 nút):** `Threat_State` $\in \{\text{Benign}, \text{Probe\_Recon}, \text{Active\_Intrusion}, \text{Service\_Impact}\}$
   - **Quan sát ($\mathcal{O}_t$ — 6 nút):** `Unique_DstPorts_Spike`, `Flow_Rate_Burst`, `SYN_Incomplete_Ratio`, `Auth_Short_Flow_Burst`, `HTTP_Payload_Anomaly`, `Periodic_Beacon_Score`
   - **Các Collider phục vụ Explaining Away (Trục 4):**
     - `Recon_TA0043` $\to$ `Unique_DstPorts_Spike` $\leftarrow$ `Scheduled_Admin_Activity` *(Lịch quét bảo mật nội bộ giải thích thay thế cho PortScan)*
     - `Impact_DoS_TA0040` $\to$ `Flow_Rate_Burst` $\leftarrow$ `Scheduled_Admin_Activity` / `Time_Regime` *(Tải cao giờ hành chính / load test giải thích thay thế cho DoS)*
     - `CredAccess_TA0006` $\to$ `Auth_Short_Flow_Burst` $\leftarrow$ `Scheduled_Admin_Activity`

4. **Ánh xạ Ground-Truth Path sang MITRE ATT&CK:**

| Nhãn gốc (DistriNet CIC-IDS2017) | Ground-Truth Causal Path trên $G_0$ | Mã MITRE ATT&CK kiểm chứng qua RAG |
| :--- | :--- | :--- |
| `PortScan` | `Recon_TA0043 → Threat_State(Probe_Recon)` | TA0043 / T1046 (Network Service Discovery) |
| `FTP-Patator`, `SSH-Patator` | `CredAccess_TA0006 → Threat_State(Active_Intrusion)` | TA0006 / T1110 (Brute Force) |
| `Web Attack (Brute/XSS/SQLi)` | `InitialAccess_TA0001 → Threat_State(Active_Intrusion)` | TA0001 / T1190 (Exploit Public-Facing App) |
| `Bot`, `Infiltration` | `C2_TA0011 → Threat_State(Active_Intrusion)` | TA0011 / T1071 (Application Layer Protocol) |
| `DoS (Hulk/Slowloris/GoldenEye)`, `DDoS` | `Impact_DoS_TA0040 → Threat_State(Service_Impact)` | TA0040 / T1498 & T1499 (Network/Endpoint DoS) |

---

### Chi tiết Miền 3 (Dữ liệu Bệnh viện Thật — Đã chạy Benchmark): Y tế Lâm sàng (`med_dengue` — Sốt xuất huyết Dengue nặng)

> **Trạng thái dữ liệu:** Dữ liệu thật trong thư mục nội bộ `MEDdataset/` (chỉ đọc — read-only, **không chỉnh sửa file `.xls` gốc**, đã đưa vào `.gitignore`, loại bỏ hoàn toàn PII `INITIAL`/`Dia chi` và băm ẩn danh `SUBJID` trong RAM khi nạp).

1. **Quy mô & Chia tập chống rò rỉ (Temporal + Entity Split trong khoảng quan sát 3 năm trải qua 4 năm dương lịch: 06/2022 – 06/2025):**
   - Hợp nhất theo `(SUBJID, Ngày bệnh)` từ 3 nguồn CRF bệnh viện theo ngày (`CLS`, `Diễn tiến LS`, `Rx` ngày 1–10, 11–20, 21+) + `Hành chính`, `Tiền căn`, `Tóm tắt xuất viện` → **1.767 bệnh nhân**, **7.674 ngày-bệnh nhân** (trung vị 4–5 ngày/BN).
   - **Train (`2022–2023`):** 1.223 bệnh nhân (5.359 ngày-BN) — học CPT Dirichlet MAP ($\alpha=1.0, \kappa=3.0$) trực tiếp từ lịch sử điều trị `Rx` / tóm tắt xuất viện (không cần EM).
   - **Validation (`2024`):** 260 bệnh nhân (1.088 ngày-BN) — tinh chỉnh $(\gamma_{\max}, \varepsilon_{\max})$ và trọng số fallback.
   - **Test (`2025`):** 284 bệnh nhân (1.227 ngày-BN) — đánh giá giữ nguyên (held-out), 0 bệnh nhân trùng lặp, toàn bộ $\mathcal{S}_t$ ẩn hoàn toàn.

2. **Schema Ngữ cảnh $C_t$ (10 biến lõi — 100% nhân quả, không rò rỉ nhãn xuất viện):**
   - **Ngữ cảnh ($\mathcal{M}_t$ — 3 nút):**
     - `Illness_Phase` $\in \{\text{Febrile\_D1\_2}, \text{Critical\_D3\_6}, \text{Resorption\_D7plus}\}$ (3 giai đoạn chuẩn theo Quyết định `3848/QĐ-BYT` Mục 1 Tr. 12: Sốt N1–2, Nguy hiểm N3–6, Hồi phục/Tái hấp thu $\ge$ N7)
     - `Prior_Shock_Resuscitation` $\in \{\text{False}, \text{True}\}$ (chỉ tính trên các ngày $< t$ để tuyệt đối không rò rỉ tương lai)
     - `Baseline_Liver_Comorbidity` $\in \{\text{False}, \text{True}\}$ (từ `TIền căn.xls`: `Benh gan = Y`, có thật ở 406 BN)
   - **Quan sát ($\mathcal{O}_t$ — 7 nút, biên hóa hợp lý chính xác dưới MAR + tùy chọn mô hình chỉ báo khuyết Rubin $P(R_{k,t}\mid \mathrm{Pa}(O_{k,t}),\mathbf{m}_t)$):**
     - `Hemoconcentration_HCT` (theo Hct nền tuổi/giới Mục `3.3.2` Tr. 23: nam `43%`, nữ/trẻ em `<15t` `38%` + xu hướng `HCT_t - HCT_{t-1}`), `Thrombocytopenia_PLT` (`<20 / 20–50 / >50 G/L`), `Hemodynamic_Instability` (hiệu áp hẹp `PP <= 20 mmHg` / cảnh báo `<= 25 mmHg`, tụt `SBP` theo tuổi `< 70+2*tuổi` hoặc `< 90 mmHg`, `PULSE`), `Effusion_Resp_Distress` (`TDMP`, `TDMB`, `Suy hô hấp`, `BREATH`), `AST_ALT_Spike` (`Normal_Mild_lt400` `< 400`, `Warning_400_999` `400–<1000`, `Severe_ge1000` `>= 1000 U/L` đúng chuẩn Mục `2.3` & `4.6.2`; khuyết chọn lọc ~62.8% $\to$ mặc định DBN thực hiện marginalization không thiên lệch dưới MAR kết hợp truyền trạng thái Markov để tránh thiên lệch thói quen chỉ định xét nghiệm, đồng thời hỗ trợ bật `use_missingness_indicators=True` nhân thêm $\log P(R_{k,t}\mid \mathrm{Pa}(O_{k,t}),\mathbf{m}_t)$ giúp giảm Brier từ `0.377 -> 0.360` và tăng `Mac-F1` từ `0.721 -> 0.733`), `Hepatomegaly_AbdomPain` (`Gan to`, `Đau bụng`, `Vàng da`), `Bleeding_Manifestation` (`Chảy máu`, `Ói/Tiêu/Tiểu máu`).

3. **Cấu trúc DAG $G_0$ (15 nút, không gian trạng thái ẩn $2^4 \times 4 = 64$, thành $128$ khi kèm trạng thái sốc hôm qua, Collider y khoa thật):**
   - **Nguyên nhân gốc ẩn ($\mathcal{S}_t^{\text{root}}$ — 4 nút):** `Plasma_Leakage_Shock`, `Fluid_Overload`, `Severe_Liver_Injury`, `Hemorrhagic_Risk`.
   - **Cạnh liên lát cắt ($E_{\text{inter}}$):** Tự duy trì trạng thái + tiến triển lâm sàng **`Plasma_Leakage_Shock_{t-1} → Fluid_Overload_t`** (sau chống sốc sang pha tái hấp thu).
   - **Bộ nhớ thời gian (Phần A, mục 2):** `Plasma_Leakage_Shock` chuyển tiếp bậc 2; bốn nguyên nhân gốc có tiên nghiệm ngày đầu riêng; `Prior_Shock_Resuscitation` là cha của `Fluid_Overload` ở mọi ngày và là bằng chứng về sốc hôm qua (cạnh `Plasma_Leakage_Shock_{t-1} → Prior_Shock_Resuscitation_t`). $\gamma_{\max} = 0.65$ chọn trên Validation 2024. Bản cũ: `MedDenguePlugin(temporal_memory=False)`.
   - **Trạng thái đích ($\mathcal{S}_t^{\text{target}}$ — 1 nút):** `Clinical_Severity_State` $\in \{\text{Stable\_Recovery}, \text{Shock\_Active}, \text{Fluid\_Overload\_State}, \text{Severe\_Organ\_Hemorrhage}\}$.
   - **Các Collider *Explaining Away* y khoa thật:**
     - `Plasma_Leakage_Shock` $\to$ `Effusion_Resp_Distress` $\leftarrow$ `Fluid_Overload` $\leftarrow$ (`Prior_Shock_Resuscitation`, `Illness_Phase`) *(Collider gián tiếp sạch: tiền sử chống sốc + pha tái hấp thu làm tăng `Fluid_Overload`, qua đó giải thích thay thế cho suy hô hấp & tràn dịch và chỉ loại trừ `Plasma_Leakage_Shock`, không tạo suppression ngược lên `Fluid_Overload`)*
     - `Severe_Liver_Injury` $\to$ `AST_ALT_Spike` / `Hepatomegaly_AbdomPain` $\leftarrow$ `Baseline_Liver_Comorbidity` *(Bệnh gan nền giải thích thay thế cho tăng men gan nhẹ / gan to)*
     - `Plasma_Leakage_Shock` $\to$ `Hemodynamic_Instability` $\leftarrow$ `Hemorrhagic_Risk`
   - **Kho tri thức RAG (Neo4j Primary Graph + `bge-m3` 1024d Neural Vector Store) & Quy tắc kiểm chứng nâng cao:** Trích xuất tự động **103 đơn vị phác đồ bác sĩ sạch** (`97` mục cấu trúc nối dòng 4 cấp + `6` Thẻ Bệnh cảnh chuẩn `canonical_card`, cầu nối ngữ nghĩa 3 tầng `:Symptom` / `:LabTest` $\to$ `:Concept` $\to$ `:DAGNode`, nhúng bằng mô hình đa ngôn ngữ **`BAAI/bge-m3` 1024 chiều** qua Ollama `/api/embed`) trực tiếp từ **Quyết định số 3848/QĐ-BYT (08/12/2026)** của Bộ Y tế; hỗ trợ điều kiện phản bác tổ hợp `AND` (`+`) và ngưỡng kích hoạt đường đi `min_path_prob = 0.15`.

---

## PHẦN C. BỘ QUY ƯỚC THỰC NGHIỆM & BASELINE ĐỂ CODE KHÔNG BỊ LỆCH

1. **Chuẩn JSON đầu ra của `StructuredReasoningTrace` (Bước 7):**
   Mọi bước thời gian $t$ xuất ra một JSON bất biến gồm: `entity_id`, `t`, `context_Ct`, `gamma_t`, `kl_divergence`, `node_posteriors` (prior vs. posterior), `edge_weights_Gt`, `top_k_paths` (kèm score), `attributions_loo_logodds`, `explaining_away_events`, `rag_evidence` (`doc_id`, `mitre_or_nasa_or_who_ref`, `verdict: Support|Contradict|Unknown`), và `disagreement_check` (`ml_pred`, `js_div`, `flag`).
2. **Mốc Baseline & Ablation (6 mốc đã cài + 2 mốc SOTA kế tiếp):**
   - *Đã triển khai trong `src/cadbn/baselines/runners.py`:* `B1_LLMOnly`, `B2_StandardRAG`, `B3_StaticGraphRAG`, `B4_StaticBayesianGraphRAG`, `B5_CAGFuzzy`, `Proposed_CAGDBN`.
   - *Kế hoạch bổ sung cho bản paper đầy đủ:* `B6_ToG_LLMAgent` (đại diện nhánh ToG/RoG dùng Ollama chọn đường đi trên $G_0$), `B7_XGBoost_LightGBM` (đối chuẩn ML hộp đen + nguồn cho Bước 7 Disagreement Check), và Ablation `CAG-DBN (Unbounded, \gamma=1)` vs. `CAG-DBN (KL-Bounded)`.
3. **LLM Verbalizer (Ollama) & NLI Judge:**
   - Dùng **Ollama** cục bộ với model mặc định **`llama3.1:8b`** (`http://localhost:11434`, `temperature = 0`, `seed = 42`, `num_predict = 420`; đổi linh hoạt qua `config/default.yaml` hoặc `--model`), kèm fallback template tất định khi offline.
   - Đánh giá độ trung thực tự động: tách từng câu phát biểu trong lời giải thích và chấm Entailment so với JSON Trace + đoạn RAG bằng `DeBERTa-v3-base-mnli`.

---

## PHẦN D. ĐỊNH VỊ SO VỚI CÁC CÔNG TRÌNH LIÊN QUAN (RELATED WORK)

| Phương pháp / Nhóm công trình | Đồ thị nhân quả | Động theo thời gian $C_{1:t}$ | Xác suất hiệu chuẩn (Brier/ECE) | Explaining Away | Chống nhiễu (KL-Bound) | Path-Guided RAG + Trace |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| Standard RAG / Self-RAG / CRAG / Adaptive-RAG | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ |
| Cache-Augmented Generation — "CAG" (Chan et al., 2025) | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ |
| GraphRAG (Edge et al., 2024) / LightRAG / HippoRAG | Một phần (KG) | ✗ | ✗ | ✗ | ✗ | Một phần |
| RoG / ToG (ICLR 2024) | Một phần (KG) | ✗ | ✗ | ✗ | ✗ | Đường đi KG |
| CausalRAG (Wang et al., Findings of ACL 2025) | ✓ (Tĩnh) | ✗ | ✗ | ✗ | ✗ | ✓ |
| BAG (Poolsappasit et al., 2012) / Classical DBN | ✓ | ✓ | ✓ | ✓ | ✗ | ✗ |
| CAG-Fuzzy (FCM + RAG) | ✓ | Heuristic | ✗ | ✗ | ✗ | ✓ |
| **Proposed CAG-DBN (CA-DBN)** | **✓** | **✓** | **✓** | **✓** | **✓** | **✓** |

---

## PHẦN E. TIẾN ĐỘ TRIỂN KHAI HIỆN TẠI & KẾT QUẢ ĐÃ KIỂM CHỨNG

### 1. Hạng mục đã hoàn thành
- [x] **Lõi độc lập miền (`src/cadbn/core/`):** Exact 2T-DBN vectorized, KL-Bounded Tempered Filtering (binary search nghiệm $\gamma_t^*$ duy nhất), học CPT Dirichlet MAP, Contextual Graph View $G_t$, Exact Top-K Paths, LOO Log-Odds Attribution, phát hiện Explaining Away (cả collider trực tiếp lẫn collider gián tiếp qua nút ẩn cạnh tranh), Disagreement Check (JS Divergence), Leakage-Free Discretizer.
- [x] **Path-Guided RAG & Ollama Client (`src/cadbn/rag/`, `src/cadbn/llm/`):** Truy xuất định hướng theo đường đi + kiểm chứng `Support/Contradict/Unknown` (hỗ trợ luật tổ hợp `AND` và ngưỡng kích hoạt `min_path_prob = 0.15` cho trạng thái hồi phục), loader MITRE STIX 2.1, client **Ollama mặc định `llama3.1:8b`** (`temperature=0`, `num_predict=420`) chạy thực tế ~43 tok/s trên RTX 4060.
- [x] **6 mốc Baseline & Bộ đánh giá 5 trục (`src/cadbn/baselines/`, `src/cadbn/evaluation/`):** `B1`–`B5` + `Proposed_CAGDBN`, đủ 5 trục metric + kiểm định Paired t-test, Wilcoxon signed-rank & Bootstrap 95% CI.
- [x] **3 Domain Plugin hoạt động đầy đủ:** `pdm_ncmapss` (14 nút), `cyber_cicids` (15 nút), và **`med_dengue` (15 nút, đọc trực tiếp `MEDdataset/` thật)**.
- [x] **Kiểm thử tự động (`tests/test_cadbn_suite.py`):** **10/10 PASS** (gồm cả test E2E gọi trực tiếp `llama3.1:8b` qua Ollama, Determinism, KL-bound, Isolation, Stability `delta=0.0` / `Jaccard=1.0`, Counterfactual & Explaining Away `100%`, MNAR missing-lab marginalization).

### 2. Kết quả Benchmark thật trên `MEDdataset` (Test 2025)

> **Lưu ý:** các mục (a)–(c) là kết quả của **bản cũ**, chưa có bộ nhớ thời gian, giữ lại để tham khảo. Mô hình đang dùng ở mục (d) và (e), và đó cũng là số liệu của bản paper hiện tại.
> Mục (b) còn bị ảnh hưởng bởi hai lỗi đã sửa: `num_ctx=2048` cắt mất đầu prompt, và B1, B2, B6, CAG-DBN truy xuất bằng TF-IDF thay vì `bge-m3` như B4, B8.

#### (a) Toàn bộ tập giữ nguyên năm 2025 (284 BN, 1.227 ngày-BN — Neo4j 103 đơn vị `3848/QĐ-BYT` + `bge-m3` 1024d + `B8: GBDT + Prediction-Guided RAG`)
*(File kết quả: `outputs/med_dengue_byt3848_benchmark.json` & `outputs/med_dengue_supplemental.json`)*

| Phương pháp | Acc ↑ | Macro-F1 ↑ | Path Rec@K ↑ | Path MRR ↑ | Brier ↓ | ECE ↓ | NLL ↓ | EvP (Nội bộ) | **GT-Ev@1 ↑** | **GT-Rec@K ↑** |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `B3_StaticGraphRAG` | 0.328 | 0.124 | 0.921 | 0.693 | 0.720 | 0.063 | 1.324 | 1.000 | 0.328 | 0.691 |
| `B5_CAGFuzzy` *(Val-tuned 2024)* | 0.430 | 0.396 | 0.945 | 0.638 | 0.689 | 0.095 | 1.253 | 1.000 | 0.413 | 0.833 |
| `B4_StaticBayesianGraphRAG` | 0.701 | 0.641 | 0.987 | 0.867 | 0.445 | 0.105 | 0.836 | 1.000 | 0.687 | 0.812 |
| **`Proposed_CAGDBN` *(0.85, 1.5)*** | **0.742** | **0.721** | **0.992** | **0.893** | **0.377** | **0.046** | **0.696** | **1.000** | **0.737** | **0.848** |
| **`Proposed_CAGDBN` *(Val-opt 0.65, $\infty$)*** | **0.745** | **0.722** | 0.988 | 0.862 | **0.370** | **0.025** | **0.684** | **1.000** | 0.737 | 0.848 |
| *`B7_HistGradientBoosting` (Black-Box ML)* | *0.804* | *0.781* | *—* | *—* | *0.285* | *0.026* | *0.531* | *—* | *—* | *—* |
| *`B8_GBDT_PredGuidedRAG` (No Causal DAG)* | *0.804* | *0.781* | *—* | *—* | *0.285* | *0.026* | *0.531* | *—* | *0.727\** | *0.900* |

- **Kiểm định ý nghĩa thống kê & Ablation Retrieval 4 bước (`S0 -> S3`):** `Proposed_CAGDBN` thắng `B4_StaticBayesianGraphRAG` trên Brier (`p_t < 0.0001`), Macro-F1 (`+8.0 pp`, riêng lớp khuyết xét nghiệm `Severe_Organ_Hemorrhage` tăng **`+29.5 pp`** từ `0.326 -> 0.621`, và lên `0.649` [`+32.3 pp`] khi bật $+R_{k,t}$), và thắng trên `GT-Ev@1` (`0.737` vs `0.687`, `p_t = 0.00055`). So với `B8 (GBDT + Prediction-Guided RAG)` không có đường đi nhân quả ẩn, dù `B8` có Acc 4 lớp cao hơn (`0.804`), `CAG-DBN` vẫn thắng `GT-Ev@1` toàn cục (`0.737` vs `0.727`) vì trên lớp đa cơ chế `Severe_Organ_Hemorrhage`, `B8` rơi xuống **`0.152`** (`0.000` ở tổn thương gan) so với **`0.485` (`3.2×`)** của `CAG-DBN`.
- **Confusion Matrix $4 \times 4$ (1.227 ngày Test 2025):** Độ nhạy phát hiện biến chứng cấp tính nhị phân đạt **`90.3%`** (`744/824`, chỉ sót `3/178 = 1.7%` ca quá tải dịch sang hồi phục), và lỗi nguy hiểm nhầm `Shock_Active -> Fluid_Overload_State` chỉ xảy ra ở **`3/442` (`0.68%`)** ngày sốc.
- **Trục 3 & 4:** `mean_weight_delta = 0.0`, `topk_path_jaccard = 1.0`, `directional_flip_rate = 1.0`, `explaining_away_accuracy = 1.0`.

#### (b) Đánh giá Live Ollama (`llama3.1:8b`) trên 60 ca phân tầng 2025 (`15 ca × 4 lớp`), Trục 5 Faithfulness & `E2E-Valid%`
*(File kết quả: `outputs/med_dengue_llm_axis5_report.json` — chạy thật `B1_LLMOnly`, `B2_StandardRAG`, `B6_ToG`, và `Proposed_CAGDBN` qua cùng model `llama3.1:8b`, `temperature=0`, `num_ctx=2048`)*

| Phương pháp (Live `llama3.1:8b`, N=60) | Acc ↑ | Macro-F1 ↑ | Brier ↓ | ECE ↓ | NLL ↓ | **GT-Ev@1 ↑** | **GT-Rec@K ↑** | **Fidelity ↑** | **Halluc% ↓** | **E2E-Valid% [95% CI] ↑** |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `B1_LLMOnly` *(live `llama3.1:8b`)* | 0.383 | 0.264 | 0.850 | 0.297 | 2.516 | 0.000 | 0.000 | 1.000* | 0.0%* | 0.0%* |
| `B2_StandardRAG` *(live `llama3.1:8b`)* | 0.400 | 0.269 | 0.930 | 0.375 | 5.012 | 0.183 | 0.550 | 0.968 | 11.7% | 23.3% [13.3, 33.3] |
| `B6_ToG_LLMGraphAgent` *(live `llama3.1:8b` + $G_0$)* | 0.250 | 0.100 | 1.361 | 0.668 | 12.925 | 0.217 | 0.717 | 0.962 | 21.7% | $\le$ 25.0% |
| **`Proposed_CAGDBN` *(2T-DBN + `llama3.1:8b`)*** | **0.750** | **0.757** | **0.401** | **0.187** | **0.706** | **0.700** | **0.850** | **0.999** | **1.7%** | **70.0% [58.3, 81.7]** |

*\*Ghi chú: `E2E-Valid%` đòi hỏi đồng thời chẩn đoán đúng trạng thái thật, truy xuất đúng phác đồ cơ chế gốc không bị phản bác và 0 ảo giác số liệu/trích dẫn: `Proposed_CAGDBN` đạt **`70.0%` (`42/60`)** so với `23.3%` (`14/60`) của `B2_StandardRAG` (**`+46.7 pp`**, 95% bootstrap CI `[+33.3, +60.0] pp`, kiểm định McNemar chính xác `p < 0.0001`, `n10 = 29` vs `n01 = 1`).*

#### (c) Bộ thực nghiệm bổ sung đã hoàn thành (`outputs/med_dengue_supplemental.json`)
- **Phân rã trực giao Bước 3 (Markov vs. Tempering $\gamma_{\max}$ vs. KL-Bound $\varepsilon_{\max}$) & Nhiễu đột biến 1 ngày (258 BN):** `ECE` sạch giảm đơn điệu từ `0.105` (Static BN) $\to$ `0.060` (Unbounded 2T-DBN) $\to$ `0.045` (`Tempering Only 0.85`) $\to$ **`0.025`** (`Val-Optimal \gamma=0.65, \varepsilon=\infty`); ngày có nhiễu đột biến 3 kênh, `Tight-KL` (`\gamma=0.85, \varepsilon=0.50`) giảm `Spike Brier` từ `1.067 -> 0.833` và tỷ lệ nhảy nhãn giả từ `46.9% -> 37.2%` (`36.4%` với `KL-Only \gamma=1, \varepsilon=0.50`).
- **Nhiễu Gaussian liên tục trên xét nghiệm/sinh hiệu thô (`\pm 3\%, \pm 5\%\,\sigma_{\text{train}}`):** `Mean Weight Delta = 0.041 / 0.042`, `Top-K Path Jaccard = 0.963 / 0.963` (vượt `B5_CAGFuzzy` `0.910 / 0.907`).
- **Bước 7 Disagreement Audit, Risk-Coverage (AURC) & Cơ chế phân xử bất đồng với `B7_HistGradientBoosting` (1.227 ngày-BN):**
  - **Bảng đối chiếu $2 \times 2$ toàn cục (`100%` dữ liệu):** Cả hai cùng đúng `814` (`66.3%`), chỉ GBDT đúng `173` (`14.1%`), chỉ CAG-DBN đúng `97` (`7.9%`), cả hai cùng sai `143` (`11.7%`).
  - **Phân tách 2 tập con:** Tập không gắn cờ (`74.7%` độ phủ, `916/1,227` ngày) đạt **selective accuracy `87.6%`** (`12.4%` lỗi); tập bị gắn cờ (`25.3%` hoãn tự động, `311/1,227` ngày) có độ chính xác đơn lẻ giảm mạnh ở cả hai mô hình (`GBDT = 59.5%`, `CAG-DBN = 35.0%`), nhưng **tập 2 ứng viên $\{\hat{y}_{\text{DBN}}, \hat{y}_{\text{ML}}\}$ chứa đáp án đúng tới `90.7%` (`282/311`)**.
  - **So sánh với Confidence Rejection + Bootstrap 95% CI:** Kết hợp $(1 - p^{\max}) + D_{\text{JS}}$ giảm đáng kể `CAG-DBN AURC` từ `13.65% [11.32, 16.19] -> 10.90% [8.97, 13.04]` ($\Delta = -2.75\,\text{pp}$, 95% CI `[-3.62, -1.90]`, `p < 0.0005`), giảm có ý nghĩa thống kê lỗi chọn lọc của `GBDT` tại ngưỡng vận hành `74.7%` từ `12.34% -> 10.26%` ($\Delta = -2.08\,\text{pp}$, 95% CI `[-3.36, -0.42]`, `p = 0.017`), và giảm `GBDT AURC` toàn đường cong từ `8.11% [6.33, 10.17] -> 7.56% [5.90, 9.45]` ($\Delta = -0.55\,\text{pp}$, 95% CI `[-1.34, +0.10]`, `p = 0.102`).
  - **Cơ chế xử lý khi bất đồng:** (i) *Lâm sàng có bác sĩ:* Hiển thị thẻ chẩn đoán phân biệt kép (Dual-Hypothesis Card, độ phủ nhãn thật `90.7%`); (ii) *Tự động không có bác sĩ:* Tổ hợp tuyến tính hiệu chuẩn trên Val 2024 ($w_{\text{DBN}}=0.30$) cải thiện Brier toàn cục `100%` dữ liệu của `B7` từ `0.285 -> 0.276` (`Acc = 80.8%`).
- **Per-Class F1, Bootstrap 95% CI & Latency phần cứng (i7-12700H + RTX 4060):** Trên lớp khuyết xét nghiệm `Severe_Organ_Hemorrhage`, `Proposed_CAGDBN` đạt **`F1 = 0.621` (`+29.5 pp` so với Static BN `0.326`)**; độ trễ suy luận phân tách gồm `0.12 ms` lọc 2T-DBN, `2.95–3.72 ms` suy luận đồ thị + LOO + EA, `6.34 ms` kèm truy xuất vector+graph, và `~2.1 s/ca` sinh lời giải thích qua `Llama-3.1-8B` (nhanh hơn `B6_ToG` `13.1 s/ca` hơn `6×`).
- **Biểu đồ & LaTeX Paper:** Đã xuất PDF/PNG vector tại `paper/figures/calibration_and_trajectory.pdf` và nhúng trực tiếp TikZ vector vào `paper/main.tex`.

#### (d) Mô hình hiện tại, có bộ nhớ thời gian ($\gamma_{\max}=0.65$, $\varepsilon_{\max}=1.5$)

**Toàn bộ Test 2025** (284 BN, 1.227 ngày; `outputs/med_dengue_byt3848_benchmark.json`, `outputs/med_dengue_strict_rx_baselines.json`):

| Phương pháp | Acc ↑ | Macro-F1 ↑ | Brier ↓ | ECE ↓ | Path MRR ↑ | GT-Ev@1 ↑ | Brier − CAG-DBN [95% CI] |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `B4_StaticBayesianGraphRAG` | 0.701 | 0.641 | 0.445 | 0.105 | 0.867 | 0.694 | +0.162 [+0.132, +0.194] |
| CAG-DBN bản cũ | 0.742 | 0.721 | 0.377 | 0.046 | 0.893 | 0.738 | +0.094 [+0.075, +0.114] |
| **CAG-DBN hiện tại** | **0.817** | **0.783** | **0.283** | **0.038** | **0.917** | **0.812** | — |
| GBDT một ngày (B7) | 0.804 | 0.781 | 0.285 | 0.026 | — | — | +0.002 [−0.030, +0.033] |
| Logistic có lịch sử | 0.841 | 0.806 | 0.238 | 0.019 | — | — | −0.046 [−0.067, −0.025] |
| GBDT có lịch sử | 0.852 | 0.822 | 0.233 | 0.029 | — | — | −0.050 [−0.079, −0.023] |

CAG-DBN ngang GBDT một ngày nhưng vẫn kém có ý nghĩa thống kê so với hai mô hình ML có lịch sử.

**60 ca phân tầng với `llama3.1:8b`** (`num_ctx=8192`, `num_predict=1200`, bộ kiểm tra trung thực đã sửa): Acc 0.833, E2E-Proxy 81.7% [71.7, 91.7], không có ca nào bị gắn cờ ảo giác. So với B4 (E2E 61.7%): McNemar `p = 0.002`. So với B8 (E2E 81.7%): `p = 1.0`. So với B2 (E2E 31.7%): `p < 0.001`. B6 chỉ đạt Acc 0.250. Vậy trace nhân quả chưa cho lợi thế nào so với GBDT + RAG (B8). Thời gian sinh lời giải thích: 11.2 giây/ca, chậm hơn B6 (7.3 giây/ca). Bảng tổng hợp: `scripts/run_llm_summary.py` → `outputs/med_dengue_llm_summary.json`.

**Step 7:** GBDT sai 54.1% khi bị gắn cờ bất đồng (268 ngày) và 9.9% khi hai mô hình đồng ý.

**Chặn KL khi số đo bị sai** (`scripts/run_kl_noise_test.py`; Brier trên Test, trung bình 3 lần tạo nhiễu):

| Dữ liệu | Không chặn | $\varepsilon=1.5$ | $\varepsilon=0.5$ | Không chặn, $\gamma=0.5$ |
| :--- | :---: | :---: | :---: | :---: |
| Sạch | 0.283 | 0.283 | 0.290 | 0.290 |
| 10% / 30% giá trị sai | 0.326 / 0.426 | 0.326 / 0.425 | 0.328 / 0.415 | 0.328 / 0.411 |
| 10% / 30% ngày lẫn số đo bệnh nhân khác | 0.315 / 0.372 | 0.315 / 0.371 | 0.316 / 0.363 | 0.318 / 0.367 |
| 10% / 30% ngày sai ngược với nhãn thật | 0.343 / 0.447 | 0.343 / 0.447 | 0.333 / 0.420 | 0.340 / 0.429 |

$\varepsilon=1.5$ chỉ can thiệp ở 0–2% số ngày nên gần như không có tác dụng. $\varepsilon=0.5$ bảo vệ khi nhiễu nặng, đổi lại Brier trên dữ liệu sạch tăng 0.006; nó chỉ hơn cách hạ $\gamma$ một cách có ý nghĩa ở loại nhiễu sai ngược (trường hợp xấu nhất, vì dùng nhãn thật để tạo nhiễu).

#### (e) Thay đổi đột ngột và lớp cảnh báo đỏ (`scripts/run_sudden_change_eval.py`)

**Sốc bắt đầu sau ngày đầu có dữ liệu** (1.209/1.225 bệnh nhân sốc của 2022–2024 đã sốc ngay ngày đầu). Ô ghi số ca được báo; trong ngoặc là số ca mà ngày hôm trước chưa báo.

| | Train (12 ca) | Val (4 ca) | Test (2 ca) | Ngày báo nhầm trên Test |
| :--- | :---: | :---: | :---: | :---: |
| CAG-DBN hiện tại | 2 (0) | 0 (0) | 0 (0) | 3/150 |
| CAG-DBN bản cũ | 9 (3) | 2 (0) | 2 (0) | 25/150 |
| Cảnh báo sốc (huyết áp hoặc `SHOCK_WATCH`) | 9 (9) | 2 (0) | 1 (1) | 29/150 |

Phần lớn ca bản cũ "bắt được" là báo nhầm từ hôm trước kéo sang. Bản hiện tại xếp hạng nguy cơ tốt tương đương (AUC kiểm định chéo 0.922 so với 0.911) nhưng xác suất hiếm khi vượt các lớp khác. Tăng $\gamma_{\max}$ hoặc bỏ giới hạn KL không thêm ca bắt mới nào, nên phần sửa nằm ở ngưỡng theo dõi, không nằm ở DBN. Số ca quá ít để kết luận chắc chắn.

**Tải cảnh báo trên Test:** cảnh báo đỏ ở 390/1.227 ngày (287 ngày có suy hô hấp), cảnh báo đỏ mới ở 177 ngày. Có 13 ngày (11 bệnh nhân) mô hình báo ổn định trong khi có cảnh báo đỏ; ở 6 ngày trong số đó nhãn cũng ghi ổn định.

**14 ca giả lập** (yên hai ngày rồi thay đổi đột ngột): cảnh báo bật ngay ngày đầu ở 14/14 ca; riêng DBN chỉ rời trạng thái ổn định ở 1/14 ca.

### 3. Các việc tiếp theo (Roadmap mở rộng tùy chọn)
- [x] **Chốt model Ollama mặc định (`llama3.1:8b`)**, chuẩn hóa & Val-tune `B5_CAGFuzzy`, bổ sung `GT-Ev@1 / GT-Rec@K`, và hoàn tất đánh giá Live `llama3.1:8b` + Trục 5 trên 60 ca phân tầng 2025.
- [x] **Bổ sung đầy đủ `B6_ToG_LLMGraphAgent`, `B7_HistGradientBoosting` + Step 7 Disagreement Audit, KL-Bounded Ablation, Nhiễu cảm biến liên tục, Per-Class F1, Bootstrap 95% CI, Latency và Biểu đồ Reliability Diagram + Trajectory trong `paper/main.tex`.**
- [ ] *(Tùy chọn mở rộng cho bản camera-ready)* **Nạp thêm 1 bộ dữ liệu công khai thật** (`NASA C-MAPSS FD002/FD004` hoặc `N-CMAPSS` / `DistriNet CIC-IDS2017`) chạy song song với `MEDdataset`.
