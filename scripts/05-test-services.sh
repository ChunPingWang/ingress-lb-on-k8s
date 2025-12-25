#!/bin/bash
# ============================================
# 腳本：測試所有服務
# ============================================

echo "🧪 開始測試服務..."
echo ""

# 測試 Ingress 路由
echo "=========================================="
echo "📡 測試 Ingress 路由"
echo "=========================================="
echo ""

echo "🍎 測試 /apple 路徑 (透過 Ingress)："
echo "   curl http://localhost:8081/apple"
curl -s http://localhost:8081/apple 2>/dev/null || echo "   ❌ 連接失敗"
echo ""

echo "🍌 測試 /banana 路徑 (透過 Ingress)："
echo "   curl http://localhost:8081/banana"
curl -s http://localhost:8081/banana 2>/dev/null || echo "   ❌ 連接失敗"
echo ""

# 測試 LoadBalancer
echo "=========================================="
echo "⚖️  測試 LoadBalancer"
echo "=========================================="
echo ""

# 取得 LoadBalancer 的外部 IP
LB_IP=$(kubectl get svc cherry-service -n demo -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)

if [ -n "$LB_IP" ]; then
    echo "🍒 測試 Cherry 服務 (透過 LoadBalancer)："
    echo "   LoadBalancer IP: $LB_IP"
    echo "   注意：LoadBalancer IP 只能從 Docker 網路內部存取"
    echo "   使用 kubectl 從叢集內部測試..."
    kubectl run curl-test --image=curlimages/curl --rm -it --restart=Never -- curl -s "http://$LB_IP:8080" 2>/dev/null || echo "   ❌ 連接失敗"
    echo ""
else
    echo "⚠️  LoadBalancer 尚未取得外部 IP"
    echo "   請確認 MetalLB 已正確安裝"
    kubectl get svc cherry-service -n demo
fi

echo ""
echo "=========================================="
echo "📋 服務狀態摘要"
echo "=========================================="
echo ""
echo "Ingress 端點："
echo "  - http://localhost:8081/apple  -> Apple 服務"
echo "  - http://localhost:8081/banana -> Banana 服務"
echo ""
if [ -n "$LB_IP" ]; then
    echo "LoadBalancer 端點（僅限 Docker 網路內部）："
    echo "  - http://$LB_IP:8080    -> Cherry 服務"
    echo ""
    echo "💡 提示：要從本機測試 LoadBalancer，可使用："
    echo "   kubectl run curl-test --image=curlimages/curl --rm -it --restart=Never -- curl http://$LB_IP:8080"
fi
