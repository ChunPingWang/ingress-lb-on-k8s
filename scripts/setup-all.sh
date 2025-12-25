#!/bin/bash
# ============================================
# 腳本：一鍵安裝所有元件
# ============================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "🚀 開始一鍵安裝..."
echo ""

# 步驟 1：建立叢集
echo "=========================================="
echo "步驟 1/4：建立 Kind 叢集"
echo "=========================================="
bash "$SCRIPT_DIR/01-create-cluster.sh"
echo ""

# 步驟 2：安裝 Ingress Controller
echo "=========================================="
echo "步驟 2/4：安裝 Ingress Controller"
echo "=========================================="
bash "$SCRIPT_DIR/02-install-ingress.sh"
echo ""

# 步驟 3：安裝 MetalLB
echo "=========================================="
echo "步驟 3/4：安裝 MetalLB"
echo "=========================================="
bash "$SCRIPT_DIR/03-install-metallb.sh"
echo ""

# 步驟 4：部署示範應用
echo "=========================================="
echo "步驟 4/4：部署示範應用程式"
echo "=========================================="
bash "$SCRIPT_DIR/04-deploy-demo-apps.sh"
echo ""

# 完成
echo "=========================================="
echo "🎉 全部安裝完成！"
echo "=========================================="
echo ""
echo "現在可以測試服務："
echo ""
echo "📡 Ingress 測試："
echo "   curl http://localhost:8081/apple"
echo "   curl http://localhost:8081/banana"
echo ""
echo "⚖️  LoadBalancer 測試："
LB_IP=$(kubectl get svc cherry-service -n demo -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
if [ -n "$LB_IP" ]; then
    echo "   curl http://$LB_IP:8080"
else
    echo "   （等待 IP 分配中...）"
fi
echo ""
echo "或執行測試腳本：bash scripts/05-test-services.sh"
