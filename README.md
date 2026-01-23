# Kubernetes Ingress 與 LoadBalancer 教學

這份教學將帶你了解 Kubernetes 中兩種常見的流量入口方式：**Ingress** 和 **LoadBalancer**。

## 目錄

- [前言：什麼是 Kubernetes？](#前言什麼是-kubernetes)
- [核心概念](#核心概念)
- [Ingress vs LoadBalancer 比較](#ingress-vs-loadbalancer-比較)
  - [兩者可以只安裝一個嗎？](#兩者可以只安裝一個嗎有相依關係嗎)
  - [只裝一個 vs 兩個都裝：優缺點分析](#只裝一個-vs-兩個都裝優缺點分析)
  - [什麼時候「必須」安裝？](#什麼時候必須安裝)
  - [決策流程圖](#決策流程圖)
- [環境需求](#環境需求)
  - [安裝 Docker](#安裝-docker)
  - [安裝 Kind](#安裝-kind)
  - [安裝 kubectl](#安裝-kubectl)
  - [檢查安裝](#檢查安裝)
- [快速開始](#快速開始)
- [分步安裝教學](#分步安裝教學)
- [測試服務](#測試服務)
- [進階說明](#進階說明)
- [常見問題](#常見問題)
- [清理環境](#清理環境)

---

## 前言：什麼是 Kubernetes？

想像你經營一家大型餐廳：

- **容器（Container）**：就像是一個個獨立的廚師工作台，每個工作台都有自己需要的工具和食材
- **Pod**：就像是一組緊密合作的廚師們（可能有主廚和幫手）
- **Kubernetes**：就像是餐廳的總經理，負責安排哪些廚師要上班、誰要休息、客人太多時要不要叫更多廚師來

那麼，客人（外部流量）要怎麼進入餐廳呢？這就是 **Ingress** 和 **LoadBalancer** 要解決的問題！

---

## 核心概念

### Service（服務）是什麼？

在 Kubernetes 中，Pod 就像是會搬家的住戶，IP 地址會一直變。**Service** 就像是一個固定的門牌號碼，不管住戶怎麼搬，別人都能透過這個門牌找到他們。

Service 有幾種類型：

| 類型 | 說明 | 比喻 |
|------|------|------|
| **ClusterIP** | 只能在叢集內部存取 | 公司內部分機號碼，外人打不進來 |
| **NodePort** | 在每個節點上開放一個端口 | 在每棟大樓都開一個後門 |
| **LoadBalancer** | 取得一個外部 IP | 請專人在門口接待客人 |

### Ingress（入口）是什麼？

**Ingress** 就像是一個聰明的接待員：

```
客人來到門口說：「我要找蘋果部門」
    ↓
接待員看了看名牌（URL 路徑）
    ↓
「蘋果部門在 3 樓，請往這邊走」→ 導向 Apple 服務
```

Ingress 可以根據：
- **URL 路徑**：`/apple` 去 A 服務，`/banana` 去 B 服務
- **主機名稱**：`shop.example.com` 去購物服務，`blog.example.com` 去部落格服務

### LoadBalancer（負載平衡器）是什麼？

**LoadBalancer** 就像是在門口放一個專屬接待櫃台：

```
LoadBalancer 取得外部 IP：172.18.255.200
    ↓
所有來到這個 IP 的請求
    ↓
都會被導向到指定的服務
```

每個 LoadBalancer Service 都會取得自己的外部 IP。

---

## Ingress vs LoadBalancer 比較

### 圖解比較

```
【Ingress 模式】
                    ┌─────────────────────────────────────┐
                    │         Ingress Controller          │
   外部請求 ───────►│  (只需要 1 個入口 IP：localhost)     │
                    │                                     │
                    │   /apple  ──► Apple 服務            │
                    │   /banana ──► Banana 服務           │
                    │   /cherry ──► Cherry 服務           │
                    └─────────────────────────────────────┘

【LoadBalancer 模式】
                    ┌─────────────────┐
   外部請求 ───────►│  IP: 172.18.0.1 │──► Apple 服務
                    └─────────────────┘
                    ┌─────────────────┐
   外部請求 ───────►│  IP: 172.18.0.2 │──► Banana 服務  （每個服務一個 IP）
                    └─────────────────┘
                    ┌─────────────────┐
   外部請求 ───────►│  IP: 172.18.0.3 │──► Cherry 服務
                    └─────────────────┘
```

### 詳細比較表

| 特性 | Ingress | LoadBalancer |
|------|---------|--------------|
| **外部 IP 數量** | 只需要 1 個 | 每個服務各 1 個 |
| **成本** | 較低（共用一個入口） | 較高（雲端環境每個 IP 都要錢） |
| **支援協定** | HTTP/HTTPS（第 7 層） | TCP/UDP（第 4 層） |
| **路由能力** | 可根據路徑、主機名稱路由 | 無法路由，只能轉發 |
| **SSL 憑證** | 可集中管理 | 每個服務各自管理 |
| **適用場景** | 網頁應用、API 服務 | 資料庫、遊戲伺服器、即時通訊 |
| **設定複雜度** | 需要額外安裝 Ingress Controller | 相對簡單 |

### 什麼時候用哪個？

**選擇 Ingress 當你：**
- 有多個 HTTP/HTTPS 網頁服務
- 想要根據網址路徑分流
- 想要節省 IP 成本
- 需要集中管理 SSL 憑證

**選擇 LoadBalancer 當你：**
- 服務使用非 HTTP 協定（如 MySQL、Redis）
- 需要直接暴露 TCP/UDP 端口
- 服務數量少，不在意 IP 成本
- 需要最簡單的設定

### 兩者可以只安裝一個嗎？有相依關係嗎？

**簡短回答：兩者是獨立的，可以只安裝其中一個。**

詳細說明：

```
┌─────────────────────────────────────────────────────────────────┐
│                        獨立 vs 相依關係                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  Ingress Controller    ←──✗──→    MetalLB (LoadBalancer)       │
│        │                              │                         │
│        │ 不需要對方也能運作            │ 不需要對方也能運作        │
│        ↓                              ↓                         │
│  ┌──────────────┐              ┌──────────────┐                 │
│  │ 透過 hostPort│              │ 為 Service   │                 │
│  │ 或 NodePort  │              │ 分配外部 IP  │                 │
│  │ 接收外部流量 │              │              │                 │
│  └──────────────┘              └──────────────┘                 │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

| 安裝組合 | 說明 | 適用情境 |
|---------|------|---------|
| **只裝 Ingress** | Ingress Controller 可透過 NodePort 或 hostPort 接收流量 | 只需要 HTTP/HTTPS 路由的網頁應用 |
| **只裝 LoadBalancer** | 每個服務直接取得外部 IP | 非 HTTP 服務（資料庫、遊戲伺服器等） |
| **兩者都裝** | Ingress 處理 HTTP 路由，LoadBalancer 處理其他協定 | 混合型應用（本教學的情境） |

**在本教學的 Kind 環境中：**

1. **Ingress Controller 不依賴 MetalLB**
   - 我們使用 `extraPortMappings` 將主機的 8081 端口直接映射到 Ingress Controller
   - 即使不安裝 MetalLB，`curl http://localhost:8081/apple` 依然能正常運作

2. **MetalLB 不依賴 Ingress Controller**
   - MetalLB 是為 `type: LoadBalancer` 的 Service 分配 IP
   - 即使不安裝 Ingress Controller，Cherry 服務的 LoadBalancer IP 依然能正常運作

3. **為什麼本教學兩者都安裝？**
   - 為了完整展示兩種不同的流量入口方式
   - 讓你能實際比較兩者的差異
   - 模擬真實生產環境中常見的混合架構

### 只裝一個 vs 兩個都裝：優缺點分析

#### 方案一：只安裝 Ingress Controller

```
外部請求 ──► Ingress Controller ──► Service A (ClusterIP)
                    │
                    └──► Service B (ClusterIP)
```

| 優點 | 缺點 |
|------|------|
| ✅ 架構簡單，易於維護 | ❌ 只支援 HTTP/HTTPS 協定 |
| ✅ 節省 IP 資源（只需一個入口） | ❌ 無法暴露 TCP/UDP 服務（如資料庫） |
| ✅ 集中管理 SSL 憑證 | ❌ 所有流量都經過 Ingress，可能成為瓶頸 |
| ✅ 可根據路徑/主機名稱靈活路由 | ❌ 非 HTTP 服務需要額外方案 |

**適合情境：**
- 純網頁應用或 REST API
- 微服務架構中的前端服務
- 需要基於 URL 路由的應用

---

#### 方案二：只安裝 LoadBalancer（MetalLB）

```
外部請求 ──► LoadBalancer IP:3306 ──► MySQL Service
外部請求 ──► LoadBalancer IP:6379 ──► Redis Service
外部請求 ──► LoadBalancer IP:8080 ──► Web Service
```

| 優點 | 缺點 |
|------|------|
| ✅ 支援任何 TCP/UDP 協定 | ❌ 每個服務需要獨立 IP，消耗 IP 資源 |
| ✅ 設定簡單，只需改 Service type | ❌ 無法根據路徑路由（/api、/web） |
| ✅ 直接暴露服務，延遲較低 | ❌ SSL 需要每個服務各自處理 |
| ✅ 適合非 HTTP 服務 | ❌ 雲端環境每個 LoadBalancer 都要錢 |

**適合情境：**
- 資料庫服務（MySQL、PostgreSQL、MongoDB）
- 快取服務（Redis、Memcached）
- 遊戲伺服器、即時通訊
- 需要直接 TCP/UDP 存取的服務

---

#### 方案三：兩者都安裝（推薦用於生產環境）

```
                    ┌─► Web Frontend (ClusterIP)
外部請求 ──► Ingress ─┼─► API Service (ClusterIP)
                    └─► Admin Panel (ClusterIP)

外部請求 ──► LoadBalancer:3306 ──► MySQL (需要外部存取時)
外部請求 ──► LoadBalancer:6379 ──► Redis (需要外部存取時)
```

| 優點 | 缺點 |
|------|------|
| ✅ HTTP 服務用 Ingress 統一管理 | ❌ 架構較複雜，需要維護兩套系統 |
| ✅ 非 HTTP 服務用 LoadBalancer | ❌ 需要學習兩種技術 |
| ✅ 最大彈性，適應各種需求 | ❌ 資源消耗較多 |
| ✅ 各取所長，效能最佳化 | |

**適合情境：**
- 企業級應用
- 混合型架構（Web + 資料庫 + 快取）
- 需要同時支援 HTTP 和非 HTTP 協定

---

### 什麼時候「必須」安裝？

| 需求 | 必須安裝 | 原因 |
|------|---------|------|
| 根據 URL 路徑分流（/api、/web） | Ingress | LoadBalancer 無法做路徑路由 |
| 多個網站共用一個 IP | Ingress | 可根據 Host header 分流 |
| 集中管理 HTTPS 憑證 | Ingress | Ingress 可統一處理 TLS |
| 暴露 MySQL/PostgreSQL | LoadBalancer | Ingress 不支援 TCP 協定 |
| 暴露 Redis/Memcached | LoadBalancer | Ingress 不支援 TCP 協定 |
| 遊戲伺服器（UDP） | LoadBalancer | Ingress 不支援 UDP 協定 |

---

### 實際案例比較

**案例 1：電商網站**
```
需求：Web 前端 + API 後端 + MySQL + Redis

建議方案：兩者都裝
├── Ingress
│   ├── /          → Web 前端
│   ├── /api       → API 後端
│   └── /admin     → 管理後台
└── LoadBalancer（如果需要外部存取資料庫）
    ├── MySQL:3306  → 給 DBA 工具連線
    └── Redis:6379  → 給監控系統連線
```

**案例 2：純 API 服務**
```
需求：多個 RESTful API 微服務

建議方案：只裝 Ingress
└── Ingress
    ├── /users     → 用戶服務
    ├── /orders    → 訂單服務
    └── /products  → 商品服務
```

**案例 3：遊戲伺服器**
```
需求：遊戲大廳 + 多個遊戲房間伺服器

建議方案：只裝 LoadBalancer
└── LoadBalancer
    ├── 遊戲大廳:7777 (UDP)
    ├── 房間1:7778 (UDP)
    └── 房間2:7779 (UDP)
```

---

### 決策流程圖

```
開始
  │
  ▼
你的服務是 HTTP/HTTPS 嗎？
  │
  ├─ 是 ──► 需要根據路徑/主機名稱路由嗎？
  │           │
  │           ├─ 是 ──► 安裝 Ingress ✓
  │           │
  │           └─ 否 ──► Ingress 或 LoadBalancer 都可以
  │
  └─ 否 ──► 安裝 LoadBalancer ✓

  │
  ▼
你同時有 HTTP 和非 HTTP 服務嗎？
  │
  ├─ 是 ──► 兩者都裝 ✓
  │
  └─ 否 ──► 依上面結果選擇一個即可
```

---

## 環境需求

在開始之前，請確認你的電腦已安裝：

- **Docker Desktop**：用來運行容器
- **Kind**：用來在 Docker 中建立 Kubernetes 叢集
- **kubectl**：Kubernetes 的命令列工具

### 安裝 Docker

Docker 是運行容器的基礎平台。

#### Windows（推薦使用 WSL2）

> **為什麼推薦 WSL2？**
> - 本專案的所有 shell script 都可以直接在 WSL2 中執行
> - Docker 在 WSL2 中效能更好
> - 開發體驗與 Linux 生產環境一致

**步驟 1：安裝 WSL2**

以系統管理員身份開啟 PowerShell，執行：
```powershell
wsl --install
```
安裝完成後重新啟動電腦。預設會安裝 Ubuntu 發行版。

**步驟 2：安裝 Docker Desktop**

1. 下載 [Docker Desktop for Windows](https://docs.docker.com/desktop/setup/install/windows-install/)
2. 執行安裝程式，**確保勾選「Use WSL 2 instead of Hyper-V」**
3. 安裝完成後重新啟動電腦
4. 啟動 Docker Desktop → Settings → Resources → WSL Integration
5. 啟用你的 WSL2 發行版（如 Ubuntu）

**步驟 3：驗證 WSL2 中可以使用 Docker**

開啟 WSL2 終端機（在開始選單搜尋 Ubuntu），執行：
```bash
docker --version
```

> 後續的 Kind 和 kubectl 請在 WSL2 中使用 Linux 的安裝方式。

#### macOS

**方法一：使用安裝程式**
1. 下載 [Docker Desktop for Mac](https://docs.docker.com/desktop/setup/install/mac-install/)
   - Apple Silicon (M1/M2/M3)：選擇 Apple Silicon 版本
   - Intel 晶片：選擇 Intel 版本
2. 開啟 `.dmg` 檔案，將 Docker 拖曳到 Applications 資料夾
3. 啟動 Docker Desktop

**方法二：使用 Homebrew**
```bash
brew install --cask docker
```

#### Linux

**Ubuntu / Debian：**
```bash
# 更新套件索引
sudo apt-get update

# 安裝必要套件
sudo apt-get install -y ca-certificates curl gnupg

# 新增 Docker 官方 GPG 金鑰
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg

# 設定套件庫
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# 安裝 Docker
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# 讓目前使用者可以執行 Docker（不用 sudo）
sudo usermod -aG docker $USER
newgrp docker
```

**CentOS / RHEL / Fedora：**
```bash
# 安裝必要套件
sudo yum install -y yum-utils

# 新增 Docker 套件庫
sudo yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo

# 安裝 Docker
sudo yum install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# 啟動 Docker 服務
sudo systemctl start docker
sudo systemctl enable docker

# 讓目前使用者可以執行 Docker（不用 sudo）
sudo usermod -aG docker $USER
newgrp docker
```

---

### 安裝 Kind

Kind（Kubernetes IN Docker）讓你可以在 Docker 容器中運行 Kubernetes 叢集。

#### Windows（在 WSL2 中安裝）

在 WSL2 終端機中執行（與 Linux 相同）：
```bash
# 下載 Kind
curl -Lo ./kind https://kind.sigs.k8s.io/dl/v0.27.0/kind-linux-amd64

# 設定執行權限並移動到 PATH
chmod +x ./kind
sudo mv ./kind /usr/local/bin/kind
```

#### macOS

**方法一：使用 Homebrew（推薦）**
```bash
brew install kind
```

**方法二：手動下載**
```bash
# Apple Silicon (M1/M2/M3)
curl -Lo ./kind https://kind.sigs.k8s.io/dl/v0.27.0/kind-darwin-arm64

# Intel
curl -Lo ./kind https://kind.sigs.k8s.io/dl/v0.27.0/kind-darwin-amd64

# 設定執行權限並移動到 PATH
chmod +x ./kind
sudo mv ./kind /usr/local/bin/kind
```

#### Linux

```bash
# x86_64 / AMD64
curl -Lo ./kind https://kind.sigs.k8s.io/dl/v0.27.0/kind-linux-amd64

# ARM64
# curl -Lo ./kind https://kind.sigs.k8s.io/dl/v0.27.0/kind-linux-arm64

# 設定執行權限並移動到 PATH
chmod +x ./kind
sudo mv ./kind /usr/local/bin/kind
```

---

### 安裝 kubectl

kubectl 是 Kubernetes 的命令列工具，用來與叢集互動。

#### Windows（在 WSL2 中安裝）

在 WSL2 終端機中執行（與 Linux 相同）：
```bash
# 下載 kubectl
curl -LO "https://dl.k8s.io/release/v1.32.0/bin/linux/amd64/kubectl"

# 設定執行權限並移動到 PATH
chmod +x ./kubectl
sudo mv ./kubectl /usr/local/bin/kubectl
```

#### macOS

**方法一：使用 Homebrew（推薦）**
```bash
brew install kubectl
```

**方法二：手動下載**
```bash
# Apple Silicon (M1/M2/M3)
curl -LO "https://dl.k8s.io/release/v1.32.0/bin/darwin/arm64/kubectl"

# Intel
curl -LO "https://dl.k8s.io/release/v1.32.0/bin/darwin/amd64/kubectl"

# 設定執行權限並移動到 PATH
chmod +x ./kubectl
sudo mv ./kubectl /usr/local/bin/kubectl
```

#### Linux

```bash
# x86_64 / AMD64
curl -LO "https://dl.k8s.io/release/v1.32.0/bin/linux/amd64/kubectl"

# ARM64
# curl -LO "https://dl.k8s.io/release/v1.32.0/bin/linux/arm64/kubectl"

# 設定執行權限並移動到 PATH
chmod +x ./kubectl
sudo mv ./kubectl /usr/local/bin/kubectl
```

---

### 檢查安裝

```bash
# 檢查 Docker
docker --version

# 檢查 Kind
kind version

# 檢查 kubectl
kubectl version --client
```

---

## 快速開始

如果你想快速體驗，只需要執行一個指令：

```bash
# 一鍵安裝所有元件
bash scripts/setup-all.sh
```

這個腳本會自動：
1. 建立 Kind Kubernetes 叢集
2. 安裝 NGINX Ingress Controller
3. 安裝 MetalLB Load Balancer
4. 部署示範應用程式

安裝完成後，你可以測試：

```bash
# 測試 Ingress（使用 8081 端口，因為 80 可能被佔用）
curl http://localhost:8081/apple
curl http://localhost:8081/banana

# 測試 LoadBalancer（從叢集內部，IP 會顯示在安裝完成訊息中）
kubectl run curl-test --image=curlimages/curl --rm -it --restart=Never -- curl http://<LB-IP>:8080
```

---

## 分步安裝教學

如果你想了解每個步驟，可以跟著以下教學操作：

### 步驟 1：建立 Kubernetes 叢集

```bash
cd scripts
bash 01-create-cluster.sh
```

這個步驟會：
- 使用 Kind 建立一個有 3 個節點的叢集（1 個主節點 + 2 個工作節點）
- 開放 80 和 443 端口給 Ingress 使用

完成後，你可以用以下指令確認：

```bash
kubectl get nodes
```

應該會看到 3 個節點都是 `Ready` 狀態。

### 步驟 2：安裝 Ingress Controller

```bash
bash 02-install-ingress.sh
```

**什麼是 Ingress Controller？**

Ingress 只是一個「規則定義」，就像是寫在紙上的路線圖。但要讓這個路線圖真正運作，需要有人來執行它——這就是 **Ingress Controller** 的角色。

我們使用的是 **NGINX Ingress Controller**，它是最常見的選擇。

### 步驟 3：安裝 MetalLB

```bash
bash 03-install-metallb.sh
```

**為什麼需要 MetalLB？**

在雲端環境（如 AWS、GCP），當你建立 LoadBalancer 類型的 Service 時，雲端會自動幫你建立負載平衡器並分配 IP。

但在本機環境（Kind），沒有雲端幫忙，所以我們需要 **MetalLB** 來模擬這個功能。MetalLB 會：
1. 監控 LoadBalancer 類型的 Service
2. 從設定好的 IP 範圍中分配一個 IP
3. 透過 ARP（Address Resolution Protocol）宣告這個 IP

### 步驟 4：部署示範應用

```bash
bash 04-deploy-demo-apps.sh
```

這個步驟會部署 3 個簡單的服務：

| 服務名稱 | 用途 | 存取方式 |
|---------|------|---------|
| Apple 服務 | 示範 Ingress 路由 | `http://localhost:8081/apple` |
| Banana 服務 | 示範 Ingress 路由 | `http://localhost:8081/banana` |
| Cherry 服務 | 示範 LoadBalancer | `http://<LB-IP>:8080` |

---

## 測試服務

### 自動測試

```bash
bash scripts/05-test-services.sh
```

### 手動測試

**測試 Ingress：**

```bash
# 應該看到「🍎 這是 Apple 服務！」
curl http://localhost:8081/apple

# 應該看到「🍌 這是 Banana 服務！」
curl http://localhost:8081/banana
```

**測試 LoadBalancer：**

```bash
# 先取得 LoadBalancer 的 IP
kubectl get svc cherry-service -n demo

# 注意：LoadBalancer IP 只能從 Docker 網路內部存取
# 使用 kubectl 從叢集內部測試
kubectl run curl-test --image=curlimages/curl --rm -it --restart=Never -- curl http://<LB-IP>:8080
# 應該看到「🍒 這是 Cherry 服務（透過 LoadBalancer 存取）！」
```

---

## 進階說明

### 專案結構

```
ingress-lb-on-k8s/
├── README.md                 # 這份說明文件
├── kind-config.yaml          # Kind 叢集設定檔
├── scripts/                  # 安裝腳本
│   ├── 01-create-cluster.sh  # 建立叢集
│   ├── 02-install-ingress.sh # 安裝 Ingress Controller
│   ├── 03-install-metallb.sh # 安裝 MetalLB
│   ├── 04-deploy-demo-apps.sh# 部署示範應用
│   ├── 05-test-services.sh   # 測試腳本
│   ├── setup-all.sh          # 一鍵安裝
│   └── cleanup.sh            # 清理環境
└── manifests/                # Kubernetes 資源定義
    ├── 01-namespace.yaml     # 命名空間
    ├── 02-app-deployment.yaml# 應用程式部署
    ├── 03-services.yaml      # 服務定義
    └── 04-ingress.yaml       # Ingress 規則
```

### Ingress 路由原理

```yaml
# 簡化版的 Ingress 設定
spec:
  rules:
    - http:
        paths:
          - path: /apple      # 當路徑是 /apple
            backend:
              service:
                name: apple-service  # 導向 apple-service
          - path: /banana     # 當路徑是 /banana
            backend:
              service:
                name: banana-service # 導向 banana-service
```

### 流量流向圖

```
使用者                  Ingress Controller        Service          Pod
  │                           │                      │               │
  │  GET /apple               │                      │               │
  │ ─────────────────────────►│                      │               │
  │                           │  轉發到 apple-service │               │
  │                           │ ────────────────────►│               │
  │                           │                      │  轉發到 Pod   │
  │                           │                      │ ─────────────►│
  │                           │                      │               │
  │◄──────────────────────────┼──────────────────────┼───────────────│
  │         🍎 這是 Apple 服務！                                      │
```

---

## 常見問題

### Q: 為什麼 curl localhost/apple 沒有回應？

A: 可能的原因：
1. Ingress Controller 尚未就緒，請等待幾秒後再試
2. 檢查 Ingress Controller 狀態：`kubectl get pods -n ingress-nginx`

### Q: LoadBalancer 的 EXTERNAL-IP 一直顯示 `<pending>`？

A: 這表示 MetalLB 尚未正確設定。請確認：
1. MetalLB 已安裝：`kubectl get pods -n metallb-system`
2. IP 地址池已設定：`kubectl get ipaddresspool -n metallb-system`

### Q: 可以在瀏覽器中測試嗎？

A:
- Ingress：可以！直接開啟 `http://localhost:8081/apple` 或 `http://localhost:8081/banana`
- LoadBalancer：無法直接從瀏覽器測試，因為 MetalLB 分配的 IP 只能從 Docker 網路內部存取。需使用 kubectl 從叢集內部測試。

### Q: 如何查看所有資源狀態？

A: 使用以下指令：

```bash
# 查看所有 Pod
kubectl get pods -n demo

# 查看所有 Service
kubectl get svc -n demo

# 查看 Ingress
kubectl get ingress -n demo

# 查看詳細資訊
kubectl describe ingress demo-ingress -n demo
```

---

## 清理環境

當你完成實驗，可以使用以下指令清理所有資源：

```bash
bash scripts/cleanup.sh
```

或者手動刪除：

```bash
kind delete cluster --name demo-cluster
```

---

## 延伸學習

如果你想更深入了解，可以研究：

1. **Ingress 進階功能**：
   - TLS/HTTPS 設定
   - 基於主機名稱的路由
   - 流量限制（Rate Limiting）
   - 認證（Authentication）

2. **其他 Ingress Controller**：
   - Traefik
   - HAProxy
   - AWS ALB Ingress Controller

3. **生產環境考量**：
   - 高可用性設定
   - 監控與日誌
   - 自動擴展

---

## 參考資源

- [Kubernetes 官方文件 - Ingress](https://kubernetes.io/docs/concepts/services-networking/ingress/)
- [Kubernetes 官方文件 - Service](https://kubernetes.io/docs/concepts/services-networking/service/)
- [NGINX Ingress Controller](https://kubernetes.github.io/ingress-nginx/)
- [MetalLB 官方文件](https://metallb.universe.tf/)
- [Kind 官方文件](https://kind.sigs.k8s.io/)

---

**祝你學習愉快！** 🎉

如果有任何問題，歡迎查閱上述參考資源或搜尋相關教學。
