#!/bin/bash
# ============================================
# 腳本：部署示範應用程式
# ============================================

set -e

echo "📦 開始部署示範應用程式..."

# 進入 manifests 目錄
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFESTS_DIR="$SCRIPT_DIR/../manifests"

# 按順序部署所有資源
echo "1️⃣  建立 Namespace..."
kubectl apply -f "$MANIFESTS_DIR/01-namespace.yaml"

echo "2️⃣  部署應用程式..."
kubectl apply -f "$MANIFESTS_DIR/02-app-deployment.yaml"

echo "3️⃣  建立 Services..."
kubectl apply -f "$MANIFESTS_DIR/03-services.yaml"

echo "4️⃣  設定 Ingress..."
kubectl apply -f "$MANIFESTS_DIR/04-ingress.yaml"

# 等待所有 Pod 就緒
echo "⏳ 等待所有 Pod 就緒..."
kubectl wait --namespace demo \
  --for=condition=ready pod \
  --all \
  --timeout=120s

echo ""
echo "✅ 示範應用程式部署完成！"
echo ""
echo "📊 Pod 狀態："
kubectl get pods -n demo -o wide

echo ""
echo "📊 Service 狀態："
kubectl get svc -n demo

echo ""
echo "📊 Ingress 狀態："
kubectl get ingress -n demo
