#!/bin/bash
# Docker 运行命令配置模板
# 此文件包含标准化的 Docker 启动命令，可直接执行或作为参考

# 配置变量
CONTAINER_NAME="vqa_finetune"
# 使用官方 PyTorch + CUDA 12.x 基础镜像（自带 Python 3.11+，便于安装 LLaMA-Factory）
IMAGE_NAME="pytorch/pytorch:2.7.0-cuda12.8-cudnn9-devel"

# 项目根目录（请根据实际情况修改）
PROJECT_ROOT="/home/ubuntu/yaocx/vqa_quility"

# Docker 运行命令
# 关键参数说明:
#   --gpus all: 使用所有可用 GPU
#   --shm-size=32g: 设置共享内存大小（必须！否则多卡训练时 NCCL 会崩溃）
#   -v: 挂载目录映射
#   -p: 端口映射
#     - 23333: LMDeploy 服务端口
#     - 8444: LLaMA-Factory WebUI (LlamaBoard) 端口

docker run --gpus all \
  --shm-size=32g \
  -v "$PROJECT_ROOT:/workdir" \
  -v "$PROJECT_ROOT/models:/models" \
  -v "$PROJECT_ROOT/data:/data" \
  -p 23333:23333 \
  -p 8444:8444 \
  --name "$CONTAINER_NAME" \
  -it "$IMAGE_NAME" /bin/bash

# 如果容器已存在，使用以下命令进入:
# docker exec -it "$CONTAINER_NAME" /bin/bash

# 如果容器已停止，使用以下命令启动:
# docker start "$CONTAINER_NAME"
# docker exec -it "$CONTAINER_NAME" /bin/bash
