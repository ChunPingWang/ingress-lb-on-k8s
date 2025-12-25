#!/bin/bash
# ============================================
# 腳本：清理所有資源
# ============================================

echo "🧹 開始清理資源..."
echo ""

read -p "⚠️  確定要刪除整個 Kind 叢集嗎？(y/N) " -n 1 -r
echo ""

if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "🗑️  正在刪除 Kind 叢集..."
    kind delete cluster --name demo-cluster
    echo ""
    echo "✅ 清理完成！"
else
    echo "❌ 取消清理"
fi
