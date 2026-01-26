#!/bin/bash
# WebUI 启动脚本 - 启动 LLaMA-Factory 的 LlamaBoard
# 在 Docker 容器内执行此脚本

set -e

echo "=========================================="
echo "LLaMA-Factory WebUI 启动脚本"
echo "=========================================="

# 检查是否在容器内
if [ ! -d "/workdir" ]; then
    echo "✗ 此脚本应在 Docker 容器内执行"
    echo "请先进入容器: docker exec -it vqa_finetune /bin/bash"
    exit 1
fi

# 检查 LLaMA-Factory 是否已安装
if [ ! -d "/workdir/LLaMA-Factory" ]; then
    echo "✗ LLaMA-Factory 未安装"
    echo "请先运行: bash /workdir/scripts/init_llamafactory.sh"
    exit 1
fi

# 配置 GPU
# 支持 0-7 八卡，可根据实际情况调整
GPU_IDS="${CUDA_VISIBLE_DEVICES:-0,1,2,3,4,5,6,7}"
export CUDA_VISIBLE_DEVICES="$GPU_IDS"

# WebUI 端口
GRADIO_PORT="${GRADIO_SERVER_PORT:-8444}"
export GRADIO_SERVER_PORT="$GRADIO_PORT"

echo "[1/3] 配置信息:"
echo "  GPU 设备: $CUDA_VISIBLE_DEVICES"
echo "  WebUI 端口: $GRADIO_SERVER_PORT"
echo "  WebUI 地址: http://localhost:$GRADIO_SERVER_PORT"

# 检查端口是否被占用
if command -v netstat &> /dev/null; then
    if netstat -tuln | grep -q ":$GRADIO_PORT "; then
        echo "⚠ 端口 $GRADIO_PORT 已被占用"
        read -p "是否继续？(y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
fi

# 切换到 LLaMA-Factory 目录
cd /workdir/LLaMA-Factory || exit 1

# 检查 llamafactory-cli 是否可用
echo "[2/3] 检查 llamafactory-cli..."
if ! command -v llamafactory-cli &> /dev/null; then
    echo "✗ llamafactory-cli 未找到，请检查 LLaMA-Factory 安装"
    exit 1
fi
echo "✓ llamafactory-cli 可用"

# 启动 WebUI
echo "[3/3] 启动 WebUI..."
echo ""
echo "=========================================="
echo "WebUI 正在启动..."
echo "访问地址: http://localhost:$GRADIO_SERVER_PORT"
echo "按 Ctrl+C 停止服务"
echo "=========================================="
echo ""

# 启动 WebUI（前台运行，方便查看日志）
llamafactory-cli webui

# 如果需要后台运行，取消下面的注释并注释掉上面的 llamafactory-cli webui
# nohup llamafactory-cli webui > /workdir/webui.log 2>&1 &
# echo "WebUI 已在后台启动，日志文件: /workdir/webui.log"
# echo "查看日志: tail -f /workdir/webui.log"
# echo "停止服务: pkill -f llamafactory-cli"
