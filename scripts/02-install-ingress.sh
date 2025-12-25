#!/bin/bash
# ============================================
# 腳本：安裝 NGINX Ingress Controller
# ============================================

set -e

echo "🌐 開始安裝 NGINX Ingress Controller..."

# 安裝 NGINX Ingress Controller（專門為 Kind 優化的版本）
echo "📥 正在部署 Ingress Controller..."
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml

# 等待 Ingress Controller 就緒
echo "⏳ 等待 Ingress Controller Pod 就緒（這可能需要 1-2 分鐘）..."
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=180s

echo ""
echo "✅ NGINX Ingress Controller 安裝完成！"
echo ""
echo "📊 Ingress Controller 狀態："
kubectl get pods -n ingress-nginx
echo ""
kubectl get svc -n ingress-nginx
