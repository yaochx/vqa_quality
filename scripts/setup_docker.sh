#!/bin/bash
# Docker 环境设置脚本
# 自动安装 Docker（如未安装）并启动容器

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
CONTAINER_NAME="vqa_finetune"
# 使用官方 PyTorch + CUDA 12.x 基础镜像（自带 Python 3.11+，便于安装 LLaMA-Factory）
IMAGE_NAME="pytorch/pytorch:2.7.0-cuda12.8-cudnn9-devel"

echo "=========================================="
echo "Docker 环境设置脚本"
echo "=========================================="

# 检查并安装 Docker
if ! command -v docker &> /dev/null; then
    echo "[0/5] Docker 未安装，开始安装..."
    echo ""
    echo "将尝试使用 Docker 官方仓库安装（推荐方式）"
    echo "如果失败，将回退到 Ubuntu docker.io 包"
    echo ""
    
    # 检查是否有 sudo 权限
    if ! sudo -n true 2>/dev/null; then
        echo "需要 sudo 权限来安装 Docker"
        echo "请输入密码："
        sudo -v
    fi
    
    # 方式 1: 尝试 Docker 官方仓库安装
    echo "尝试方式 1: Docker 官方仓库..."
    INSTALL_SUCCESS=false
    
    # 1. 卸载旧版本（如有）
    sudo apt-get remove -y docker docker-engine docker.io containerd runc 2>/dev/null || true
    
    # 2. 安装依赖
    sudo apt-get update
    sudo apt-get install -y \
        ca-certificates \
        curl \
        gnupg \
        lsb-release || {
        echo "依赖安装失败，尝试方式 2..."
        INSTALL_SUCCESS=false
    }
    
    if [ "$INSTALL_SUCCESS" != "false" ]; then
        # 3. 添加 Docker 官方 GPG 密钥
        if sudo mkdir -p /etc/apt/keyrings && \
           curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg 2>/dev/null; then
            # 4. 设置仓库
            echo \
              "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
              $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
            
            # 5. 安装 Docker Engine
            if sudo apt-get update && \
               sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin 2>/dev/null; then
                echo "✓ Docker 官方仓库安装成功"
                INSTALL_SUCCESS=true
            fi
        fi
    fi
    
    # 方式 2: 如果方式 1 失败，尝试 Ubuntu docker.io
    if [ "$INSTALL_SUCCESS" != "true" ]; then
        echo "方式 1 失败，尝试方式 2: Ubuntu docker.io..."
        if sudo apt-get update && sudo apt-get install -y docker.io; then
            echo "✓ Ubuntu docker.io 安装成功"
            INSTALL_SUCCESS=true
        else
            echo "✗ Docker 安装失败"
            echo "请手动安装 Docker，参考: docs/DOCKER_INSTALL.md"
            exit 1
        fi
    fi
    
    # 启动并启用 Docker 服务
    echo "启动 Docker 服务..."
    sudo systemctl start docker
    sudo systemctl enable docker
    
    # 验证安装
    if sudo docker run --rm hello-world &> /dev/null; then
        echo "✓ Docker 安装验证成功"
    else
        echo "⚠ Docker 安装完成，但验证失败（可能需要重启）"
    fi
    
    # 提示用户权限配置（可选）
    echo ""
    echo "提示: 为了避免每次使用 sudo，可以将用户添加到 docker 组："
    echo "  sudo usermod -aG docker \$USER"
    echo "  然后重新登录或执行: newgrp docker"
    echo ""
else
    echo "[0/5] Docker 已安装"
fi

# 检查 Docker 服务
if ! docker info &> /dev/null 2>&1; then
    # 如果 docker info 失败，尝试使用 sudo
    if sudo docker info &> /dev/null 2>&1; then
        echo "检测到需要 sudo 权限，启动 Docker 服务..."
        sudo systemctl start docker
        sleep 2
        # 再次检查
        if ! docker info &> /dev/null 2>&1 && ! sudo docker info &> /dev/null 2>&1; then
            echo "✗ Docker 服务无法启动"
            echo "请检查 Docker 服务状态: sudo systemctl status docker"
            exit 1
        fi
    else
        echo "✗ Docker 服务未运行，尝试启动..."
        sudo systemctl start docker
        sleep 2
        if ! docker info &> /dev/null 2>&1 && ! sudo docker info &> /dev/null 2>&1; then
            echo "✗ Docker 服务无法启动"
            exit 1
        fi
    fi
fi

echo "✓ Docker 服务运行正常"

# 检查容器是否已存在
if docker ps -a --format '{{.Names}}' 2>/dev/null | grep -q "^${CONTAINER_NAME}$" || \
   sudo docker ps -a --format '{{.Names}}' 2>/dev/null | grep -q "^${CONTAINER_NAME}$"; then
    echo "检测到容器 ${CONTAINER_NAME} 已存在"
    read -p "是否删除并重新创建？(y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "停止并删除现有容器..."
        docker stop "$CONTAINER_NAME" 2>/dev/null || sudo docker stop "$CONTAINER_NAME" 2>/dev/null || true
        docker rm "$CONTAINER_NAME" 2>/dev/null || sudo docker rm "$CONTAINER_NAME" 2>/dev/null || true
    else
        echo "使用现有容器"
        if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "^${CONTAINER_NAME}$" || \
           sudo docker ps --format '{{.Names}}' 2>/dev/null | grep -q "^${CONTAINER_NAME}$"; then
            echo "容器正在运行，执行: docker exec -it $CONTAINER_NAME /bin/bash"
        else
            echo "启动现有容器..."
            docker start "$CONTAINER_NAME" 2>/dev/null || sudo docker start "$CONTAINER_NAME" 2>/dev/null
            echo "执行: docker exec -it $CONTAINER_NAME /bin/bash"
        fi
        exit 0
    fi
fi

# 创建必要的挂载目录
echo "[1/5] 创建挂载目录..."
mkdir -p "$PROJECT_ROOT/models"
mkdir -p "$PROJECT_ROOT/data"
mkdir -p "$PROJECT_ROOT/workdir"
echo "✓ 目录创建完成"

# 检查镜像是否存在
echo "[2/5] 检查 Docker 镜像..."
DOCKER_CMD="docker"
if ! docker images &> /dev/null 2>&1; then
    DOCKER_CMD="sudo docker"
fi

if ! $DOCKER_CMD images --format '{{.Repository}}:{{.Tag}}' | grep -q "^${IMAGE_NAME}$"; then
    echo "镜像不存在，开始拉取..."
    $DOCKER_CMD pull "$IMAGE_NAME"
else
    echo "✓ 镜像已存在"
fi

# 验证 GPU 支持
echo "[3/5] 验证 GPU 支持..."
if $DOCKER_CMD run --rm --gpus all nvidia/cuda:11.8.0-base-ubuntu22.04 nvidia-smi &> /dev/null; then
    echo "✓ GPU 支持正常"
else
    echo "✗ GPU 支持异常：当前 Docker 未正确配置 NVIDIA GPU 运行环境"
    echo "  请确认已完成 NVIDIA Container Toolkit 的安装与配置。"
    echo "  参考文档: docs/DOCKER_INSTALL.md 中的“安装 NVIDIA Container Toolkit”一节。"
    echo "  修复后请重新运行: bash scripts/check_environment.sh 和 bash scripts/setup_docker.sh"
    exit 1
fi

# 启动容器
echo "[4/5] 启动 Docker 容器..."
echo "容器名称: $CONTAINER_NAME"
echo "镜像: $IMAGE_NAME"
echo "挂载点:"
echo "  - $PROJECT_ROOT          -> /workdir   (项目根目录)"
echo "  - $PROJECT_ROOT/models   -> /models    (模型目录，可通过 /workdir/models 访问)"
echo "  - $PROJECT_ROOT/data     -> /data      (数据目录，可通过 /workdir/data 访问)"
echo "端口映射:"
echo "  - 23333:23333 (LMDeploy)"
echo "  - 8444:8444 (LlamaBoard WebUI)"
echo ""

$DOCKER_CMD run --gpus all \
  --shm-size=32g \
  -v "$PROJECT_ROOT:/workdir" \
  -v "$PROJECT_ROOT/models:/models" \
  -v "$PROJECT_ROOT/data:/data" \
  -p 23333:23333 \
  -p 8444:8444 \
  --name "$CONTAINER_NAME" \
  -itd "$IMAGE_NAME" /bin/bash

if [ $? -eq 0 ]; then
    echo ""
    echo "=========================================="
    echo "✓ 容器启动成功！"
    echo "=========================================="
    echo "进入容器: $DOCKER_CMD exec -it $CONTAINER_NAME /bin/bash"
    echo "查看日志: $DOCKER_CMD logs $CONTAINER_NAME"
    echo "停止容器: $DOCKER_CMD stop $CONTAINER_NAME"
    echo "删除容器: $DOCKER_CMD rm $CONTAINER_NAME"
else
    echo "✗ 容器启动失败"
    exit 1
fi
