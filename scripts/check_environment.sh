#!/bin/bash
# 环境检查脚本 - 验证 GPU、Docker、目录等环境配置

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "=========================================="
echo "环境检查脚本"
echo "=========================================="

ERRORS=0

# 1. 检查 GPU
echo "[1/6] 检查 GPU 可用性..."
if command -v nvidia-smi &> /dev/null; then
    GPU_COUNT=$(nvidia-smi --list-gpus | wc -l)
    echo "✓ 检测到 $GPU_COUNT 张 GPU"
    nvidia-smi --query-gpu=name,memory.total --format=csv,noheader | head -1
    if [ "$GPU_COUNT" -lt 8 ]; then
        echo "⚠ 警告: 建议使用 8 张 A100 GPU 进行训练"
    fi
else
    echo "✗ nvidia-smi 未找到，请确保已安装 NVIDIA 驱动"
    ERRORS=$((ERRORS + 1))
fi

# 2. 检查显存
echo ""
echo "[2/6] 检查显存..."
if command -v nvidia-smi &> /dev/null; then
    nvidia-smi --query-gpu=index,name,memory.total,memory.free --format=csv
else
    echo "✗ 无法检查显存（nvidia-smi 不可用）"
    ERRORS=$((ERRORS + 1))
fi

# 3. 检查 Docker
echo ""
echo "[3/6] 检查 Docker..."
if command -v docker &> /dev/null; then
    DOCKER_VERSION=$(docker --version)
    echo "✓ Docker 已安装: $DOCKER_VERSION"
    
    # 检查 Docker 服务
    if docker info &> /dev/null; then
        echo "✓ Docker 服务运行正常"
    else
        echo "✗ Docker 服务未运行，请启动 Docker 服务"
        ERRORS=$((ERRORS + 1))
    fi
else
    echo "✗ Docker 未安装"
    ERRORS=$((ERRORS + 1))
fi

# 4. 检查 NVIDIA 驱动版本
echo ""
echo "[4/6] 检查 NVIDIA 驱动版本..."
if command -v nvidia-smi &> /dev/null; then
    DRIVER_VERSION=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader | head -1)
    if [ -n "$DRIVER_VERSION" ]; then
        echo "✓ NVIDIA 驱动版本: $DRIVER_VERSION"
        # 检查驱动版本是否 >= 525.60.13 (支持 CUDA 12.0+)
        DRIVER_MAJOR=$(echo "$DRIVER_VERSION" | cut -d'.' -f1)
        DRIVER_MINOR=$(echo "$DRIVER_VERSION" | cut -d'.' -f2)
        # 版本比较：主版本 > 525，或主版本 = 525 且次版本 >= 60
        if [ "$DRIVER_MAJOR" -gt 525 ] || ([ "$DRIVER_MAJOR" -eq 525 ] && [ "$DRIVER_MINOR" -ge 60 ]); then
            echo "✓ 驱动版本满足要求（>= 525.60，支持 CUDA 12.0+）"
        else
            echo "⚠ 警告: 驱动版本可能较旧，建议升级到 525.60.13 或更高版本以支持 CUDA 12.0+"
        fi
    else
        echo "✗ 无法获取驱动版本"
        ERRORS=$((ERRORS + 1))
    fi
else
    echo "✗ nvidia-smi 不可用，无法检查驱动版本"
    ERRORS=$((ERRORS + 1))
fi

# 5. 检查目录结构
echo ""
echo "[5/6] 检查项目目录结构..."
REQUIRED_DIRS=("models" "data" "workdir" "scripts" "configs" "templates")
for dir in "${REQUIRED_DIRS[@]}"; do
    if [ -d "$PROJECT_ROOT/$dir" ]; then
        echo "✓ $dir/ 目录存在"
    else
        echo "✗ $dir/ 目录不存在"
        ERRORS=$((ERRORS + 1))
    fi
done

# 6. 检查目录权限
echo ""
echo "[6/6] 检查目录权限..."
for dir in "${REQUIRED_DIRS[@]}"; do
    if [ -w "$PROJECT_ROOT/$dir" ]; then
        echo "✓ $dir/ 目录可写"
    else
        echo "✗ $dir/ 目录不可写"
        ERRORS=$((ERRORS + 1))
    fi
done

# 总结
echo ""
echo "=========================================="
if [ $ERRORS -eq 0 ]; then
    echo "✓ 环境检查通过！"
    exit 0
else
    echo "✗ 发现 $ERRORS 个问题，请修复后重试"
    exit 1
fi
