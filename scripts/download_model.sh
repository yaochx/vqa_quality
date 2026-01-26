#!/bin/bash
# 模型下载脚本 - InternVL2-26B
# 使用 modelscope 下载模型到本地

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
MODEL_DIR="$PROJECT_ROOT/models/InternVL2-26B"
MODEL_NAME="OpenGVLab/InternVL2-26B"

echo "=========================================="
echo "InternVL2-26B 模型下载脚本"
echo "=========================================="

# 检查 modelscope 是否已安装
echo "[1/5] 检查 modelscope 安装..."
if ! python -c "import modelscope" 2>/dev/null; then
    echo "modelscope 未安装，正在安装..."
    pip install modelscope
else
    echo "✓ modelscope 已安装"
fi

# 创建模型目录
echo "[2/5] 创建模型存储目录..."
mkdir -p "$MODEL_DIR"
echo "✓ 模型目录: $MODEL_DIR"

# 检查模型是否已存在
if [ -d "$MODEL_DIR" ] && [ "$(ls -A $MODEL_DIR 2>/dev/null)" ]; then
    echo "[3/5] 检测到模型目录已存在内容"
    read -p "是否重新下载？(y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "跳过下载，使用现有模型"
        exit 0
    fi
    echo "清理现有目录..."
    rm -rf "$MODEL_DIR"/*
fi

# 下载模型
echo "[4/5] 开始下载 InternVL2-26B 模型..."
echo "模型来源: $MODEL_NAME"
echo "目标目录: $MODEL_DIR"
echo "注意: 模型较大，下载可能需要较长时间..."

python -c "
from modelscope import snapshot_download
import os

model_dir = '$MODEL_DIR'
print(f'开始下载到: {model_dir}')

try:
    snapshot_download('$MODEL_NAME', local_dir=model_dir)
    print('✓ 模型下载完成')
except Exception as e:
    print(f'✗ 下载失败: {e}')
    exit(1)
"

# 验证模型完整性
echo "[5/5] 验证模型完整性..."
if [ -d "$MODEL_DIR" ] && [ "$(ls -A $MODEL_DIR 2>/dev/null)" ]; then
    echo "✓ 模型文件已下载"
    echo "模型文件列表:"
    ls -lh "$MODEL_DIR" | head -10
    echo ""
    echo "模型大小:"
    du -sh "$MODEL_DIR"
    echo ""
    echo "=========================================="
    echo "✓ 模型下载完成！"
    echo "模型路径: $MODEL_DIR"
    echo "=========================================="
else
    echo "✗ 模型下载失败或目录为空"
    exit 1
fi
