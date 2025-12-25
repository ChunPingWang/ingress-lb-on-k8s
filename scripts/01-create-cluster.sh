#!/bin/bash
# ============================================
# 腳本：建立 Kind Kubernetes 叢集
# ============================================

set -e  # 遇到錯誤立即停止

echo "🚀 開始建立 Kind Kubernetes 叢集..."

# 檢查是否已存在同名叢集
if kind get clusters 2>/dev/null | grep -q "demo-cluster"; then
    echo "⚠️  叢集 'demo-cluster' 已存在，正在刪除..."
    kind delete cluster --name demo-cluster
fi

# 建立新叢集
echo "📦 正在建立新的 Kubernetes 叢集..."
kind create cluster --config ../kind-config.yaml

# 等待節點就緒
echo "⏳ 等待所有節點就緒..."
kubectl wait --for=condition=Ready nodes --all --timeout=120s

# 顯示叢集資訊
echo ""
echo "✅ 叢集建立完成！"
echo ""
echo "📊 叢集節點狀態："
kubectl get nodes -o wide

echo ""
echo "📋 叢集資訊："
kubectl cluster-info
