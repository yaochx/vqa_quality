#!/bin/bash
# Docker 环境设置脚本
# 检查环境并启动 Docker 容器

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
CONTAINER_NAME="vqa_finetune"
IMAGE_NAME="openmmlab/lmdeploy:latest"

echo "=========================================="
echo "Docker 环境设置脚本"
echo "=========================================="

# 检查 Docker
if ! command -v docker &> /dev/null; then
    echo "✗ Docker 未安装，请先安装 Docker"
    exit 1
fi

if ! docker info &> /dev/null; then
    echo "✗ Docker 服务未运行，请启动 Docker 服务"
    exit 1
fi

# 检查容器是否已存在
if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo "检测到容器 ${CONTAINER_NAME} 已存在"
    read -p "是否删除并重新创建？(y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "停止并删除现有容器..."
        docker stop "$CONTAINER_NAME" 2>/dev/null || true
        docker rm "$CONTAINER_NAME" 2>/dev/null || true
    else
        echo "使用现有容器"
        if docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
            echo "容器正在运行，执行: docker exec -it $CONTAINER_NAME /bin/bash"
        else
            echo "启动现有容器..."
            docker start "$CONTAINER_NAME"
            echo "执行: docker exec -it $CONTAINER_NAME /bin/bash"
        fi
        exit 0
    fi
fi

# 创建必要的挂载目录
echo "[1/4] 创建挂载目录..."
mkdir -p "$PROJECT_ROOT/models"
mkdir -p "$PROJECT_ROOT/data"
mkdir -p "$PROJECT_ROOT/workdir"
echo "✓ 目录创建完成"

# 检查镜像是否存在
echo "[2/4] 检查 Docker 镜像..."
if ! docker images --format '{{.Repository}}:{{.Tag}}' | grep -q "^${IMAGE_NAME}$"; then
    echo "镜像不存在，开始拉取..."
    docker pull "$IMAGE_NAME"
else
    echo "✓ 镜像已存在"
fi

# 验证 GPU 支持
echo "[3/4] 验证 GPU 支持..."
if docker run --rm --gpus all nvidia/cuda:11.8.0-base-ubuntu22.04 nvidia-smi &> /dev/null; then
    echo "✓ GPU 支持正常"
else
    echo "✗ GPU 支持异常，请检查 NVIDIA Container Toolkit"
    exit 1
fi

# 启动容器
echo "[4/4] 启动 Docker 容器..."
echo "容器名称: $CONTAINER_NAME"
echo "镜像: $IMAGE_NAME"
echo "挂载点:"
echo "  - $PROJECT_ROOT/models -> /models"
echo "  - $PROJECT_ROOT/data -> /data"
echo "  - $PROJECT_ROOT/workdir -> /workdir"
echo "端口映射:"
echo "  - 23333:23333 (LMDeploy)"
echo "  - 8444:8444 (LlamaBoard WebUI)"
echo ""

docker run --gpus all \
  --shm-size=32g \
  -v "$PROJECT_ROOT/models:/models" \
  -v "$PROJECT_ROOT/data:/data" \
  -v "$PROJECT_ROOT/workdir:/workdir" \
  -p 23333:23333 \
  -p 8444:8444 \
  --name "$CONTAINER_NAME" \
  -itd "$IMAGE_NAME" /bin/bash

if [ $? -eq 0 ]; then
    echo ""
    echo "=========================================="
    echo "✓ 容器启动成功！"
    echo "=========================================="
    echo "进入容器: docker exec -it $CONTAINER_NAME /bin/bash"
    echo "查看日志: docker logs $CONTAINER_NAME"
    echo "停止容器: docker stop $CONTAINER_NAME"
    echo "删除容器: docker rm $CONTAINER_NAME"
else
    echo "✗ 容器启动失败"
    exit 1
fi
