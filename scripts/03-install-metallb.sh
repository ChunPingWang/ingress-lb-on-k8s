#!/bin/bash
# ============================================
# 腳本：安裝 MetalLB Load Balancer
# ============================================

set -e

echo "⚖️  開始安裝 MetalLB Load Balancer..."

# 安裝 MetalLB
echo "📥 正在部署 MetalLB..."
kubectl apply -f https://raw.githubusercontent.com/metallb/metallb/v0.14.9/config/manifests/metallb-native.yaml

# 等待 MetalLB pods 就緒
echo "⏳ 等待 MetalLB Controller 就緒..."
kubectl wait --namespace metallb-system \
  --for=condition=ready pod \
  --selector=app=metallb \
  --timeout=180s

# 取得 Kind 網路的 IPv4 範圍（過濾掉 IPv6）
echo "🔍 正在取得 Docker 網路 IP 範圍..."
KIND_NET_CIDR=$(docker network inspect kind -f '{{range .IPAM.Config}}{{.Subnet}}{{"\n"}}{{end}}' | grep -v ':' | head -1)
echo "   Kind 網路 CIDR: $KIND_NET_CIDR"

# 計算可用的 IP 範圍（取最後 50 個 IP 給 LoadBalancer 用）
# 例如：172.20.0.0/16 -> 172.20.255.200 - 172.20.255.250
METALLB_IP_START=$(echo $KIND_NET_CIDR | sed -E 's|([0-9]+\.[0-9]+)\..*|\\1.255.200|')
METALLB_IP_END=$(echo $KIND_NET_CIDR | sed -E 's|([0-9]+\.[0-9]+)\..*|\\1.255.250|')

echo "   MetalLB IP 範圍: $METALLB_IP_START - $METALLB_IP_END"

# 建立 MetalLB 設定
echo "📝 正在設定 MetalLB IP 地址池..."
cat <<EOF | kubectl apply -f -
apiVersion: metallb.io/v1beta1
kind: IPAddressPool
metadata:
  name: default-pool
  namespace: metallb-system
spec:
  addresses:
    - ${METALLB_IP_START}-${METALLB_IP_END}
---
apiVersion: metallb.io/v1beta1
kind: L2Advertisement
metadata:
  name: default
  namespace: metallb-system
spec:
  ipAddressPools:
    - default-pool
EOF

echo ""
echo "✅ MetalLB Load Balancer 安裝完成！"
echo ""
echo "📊 MetalLB 狀態："
kubectl get pods -n metallb-system
echo ""
echo "📋 IP 地址池："
kubectl get ipaddresspool -n metallb-system
