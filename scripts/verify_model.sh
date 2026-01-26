#!/bin/bash
# 模型验证脚本 - 使用 LMDeploy 验证模型零样本能力
# 在 Docker 容器内执行此脚本

set -e

echo "=========================================="
echo "模型验证脚本 - LMDeploy 零样本测试"
echo "=========================================="

# 检查是否在容器内
if [ ! -d "/workdir" ]; then
    echo "✗ 此脚本应在 Docker 容器内执行"
    echo "请先进入容器: docker exec -it vqa_finetune /bin/bash"
    exit 1
fi

# 模型路径
MODEL_PATH="/models/InternVL2-26B"

# 检查模型是否存在
if [ ! -d "$MODEL_PATH" ]; then
    echo "✗ 模型目录不存在: $MODEL_PATH"
    echo "请先运行模型下载脚本: bash scripts/download_model.sh"
    exit 1
fi

echo "[1/3] 检查模型..."
echo "模型路径: $MODEL_PATH"
if [ "$(ls -A $MODEL_PATH 2>/dev/null)" ]; then
    echo "✓ 模型文件存在"
    echo "模型大小: $(du -sh $MODEL_PATH | cut -f1)"
else
    echo "✗ 模型目录为空"
    exit 1
fi

# 检查 lmdeploy 是否可用
echo "[2/3] 检查 LMDeploy..."
if ! command -v lmdeploy &> /dev/null; then
    echo "⚠ lmdeploy 未找到，尝试安装..."
    pip install lmdeploy[all] || {
        echo "✗ lmdeploy 安装失败"
        exit 1
    }
fi
echo "✓ LMDeploy 可用"

# 启动聊天服务
echo "[3/3] 启动临时聊天服务..."
echo ""
echo "=========================================="
echo "模型验证服务启动中..."
echo "使用 4bit 量化以节省显存"
echo "按 Ctrl+C 停止服务"
echo "=========================================="
echo ""
echo "提示: 可以测试 SOP 识别能力，例如："
echo "  - 上传两张图片进行对比"
echo "  - 询问摆盘是否符合标准"
echo ""

# 启动聊天服务（4bit 量化）
lmdeploy chat "$MODEL_PATH" --cap 4bit
