# 脚本执行指南

本文档详细说明如何执行项目中的各个脚本。

## 脚本概览

项目包含以下脚本，按执行顺序排列：

| 脚本 | 执行位置 | 用途 |
|------|---------|------|
| `check_environment.sh` | 宿主机 | 检查环境配置（GPU、Docker等） |
| `download_model.sh` | 宿主机 | 下载 InternVL2-26B 模型 |
| `setup_docker.sh` | 宿主机 | 启动 Docker 容器 |
| `init_llamafactory.sh` | 容器内 | 初始化 LLaMA-Factory 框架 |
| `start_webui.sh` | 容器内 | 启动 WebUI 训练界面 |
| `verify_model.sh` | 容器内 | 验证模型零样本能力 |

## 执行步骤

### 步骤 1: 环境检查（宿主机）

在开始之前，先检查环境是否满足要求：

```bash
cd /home/ubuntu/yaocx/vqa_quility
bash scripts/check_environment.sh
```

**执行位置**: 宿主机（项目根目录）

**功能**:
- 检查 GPU 可用性和数量
- 检查显存
- 检查 Docker 安装和运行状态
- 检查 NVIDIA Container Toolkit
- 检查项目目录结构
- 检查目录权限

**预期输出**: 如果所有检查通过，显示 "✓ 环境检查通过！"

### 步骤 2: 下载模型（宿主机）

下载 InternVL2-26B 模型到本地：

```bash
bash scripts/download_model.sh
```

**执行位置**: 宿主机（项目根目录）

**功能**:
- 检查并安装 modelscope（如未安装）
- 创建模型存储目录 `models/InternVL2-26B/`
- 下载模型文件（可能需要较长时间）
- 验证模型完整性

**注意事项**:
- 模型文件较大，下载需要时间
- 确保有足够的磁盘空间（约 50GB+）
- 如果模型已存在，脚本会询问是否重新下载

**预期输出**: 显示下载进度和完成信息

### 步骤 3: 启动 Docker 容器（宿主机）

启动配置好的 Docker 容器：

```bash
bash scripts/setup_docker.sh
```

**执行位置**: 宿主机（项目根目录）

**功能**:
- 检查 Docker 服务
- 检查容器是否已存在（如存在会询问是否重新创建）
- 拉取 Docker 镜像（如不存在）
- 创建挂载目录
- 启动容器（包含 `--shm-size=32g` 配置）

**注意事项**:
- 如果容器已存在且正在运行，脚本会提示使用 `docker exec` 进入
- 容器名称: `vqa_finetune`
- 镜像: `pytorch/pytorch:2.7.0-cuda12.8-cudnn9-devel`（官方 PyTorch + CUDA 12.x，Python 3.11+）

**预期输出**: 显示容器启动成功信息，并提供进入容器的命令

**进入容器**:
```bash
docker exec -it vqa_finetune /bin/bash
```

### 步骤 4: 初始化 LLaMA-Factory（容器内）

在容器内初始化微调框架：

```bash
# 首先进入容器
docker exec -it vqa_finetune /bin/bash

# 在容器内执行
bash /workdir/scripts/init_llamafactory.sh
```

**执行位置**: Docker 容器内

**功能**:
- 切换到工作目录 `/workdir`
- 克隆 LLaMA-Factory 最新版本
- 安装核心依赖: `pip install -e ".[torch,metrics,modelscope]"`
- 安装 FlashAttention-2（适配 A100，避免显存溢出）
- 验证安装

**注意事项**:
- FlashAttention-2 编译可能需要几分钟
- 如果 LLaMA-Factory 目录已存在，脚本会询问是否重新克隆

**预期输出**: 显示安装进度和完成信息

### 步骤 5: 准备训练数据（宿主机或容器内）

将训练数据放置到 `data/` 目录，格式参考 `templates/buffet_check.json`。

**执行位置**: 宿主机（数据文件）或容器内（验证格式）

**数据格式要求**:
- JSON 数组格式
- 每个样本包含: `instruction`、`input`、`output`、`images`
- 图像路径使用容器内绝对路径（`/data/...`）

**示例**:
```bash
# 在宿主机上准备数据
cp your_data.json /home/ubuntu/yaocx/vqa_quility/data/buffet_check.json
cp your_images/* /home/ubuntu/yaocx/vqa_quility/data/
```

### 步骤 6: 启动 WebUI（容器内）

启动 LLaMA-Factory 的可视化训练界面：

```bash
# 在容器内执行
bash /workdir/scripts/start_webui.sh
```

**执行位置**: Docker 容器内

**功能**:
- 检查是否在容器内
- 检查 LLaMA-Factory 是否已安装
- 配置 GPU 设备（默认使用 0-7 八卡）
- 启动 WebUI 服务（端口 8444）

**访问方式**:
- 在浏览器中访问: `http://localhost:8444`
- 或使用服务器 IP: `http://<服务器IP>:8444`

**注意事项**:
- 脚本会检查端口是否被占用
- 默认使用所有 8 张 GPU，可通过环境变量 `CUDA_VISIBLE_DEVICES` 修改
- 按 `Ctrl+C` 停止服务

**后台运行**（可选）:
如果需要后台运行，可以修改脚本或直接使用：
```bash
nohup bash /workdir/scripts/start_webui.sh > /workdir/webui.log 2>&1 &
```

### 步骤 7: 验证模型（可选，容器内）

在微调前验证模型的零样本能力：

```bash
# 在容器内执行
bash /workdir/scripts/verify_model.sh
```

**执行位置**: Docker 容器内

**功能**:
- 检查模型文件是否存在
- 检查 LMDeploy 是否可用（如未安装会自动安装）
- 启动临时聊天服务（4bit 量化）

**注意事项**:
- 使用 4bit 量化以节省显存
- 可以测试 SOP 识别能力
- 按 `Ctrl+C` 停止服务

## 快速执行命令汇总

### 宿主机执行（按顺序）

```bash
# 1. 环境检查
bash scripts/check_environment.sh

# 2. 下载模型
bash scripts/download_model.sh

# 3. 启动 Docker 容器
bash scripts/setup_docker.sh

# 4. 进入容器
docker exec -it vqa_finetune /bin/bash
```

### 容器内执行（按顺序）

```bash
# 1. 初始化 LLaMA-Factory
bash /workdir/scripts/init_llamafactory.sh

# 2. 启动 WebUI（可选，用于可视化训练）
bash /workdir/scripts/start_webui.sh

# 3. 验证模型（可选）
bash /workdir/scripts/verify_model.sh
```

## 脚本执行权限

所有脚本已设置为可执行权限，可以直接使用 `bash` 命令执行，也可以直接执行：

```bash
# 方式 1: 使用 bash 执行（推荐）
bash scripts/check_environment.sh

# 方式 2: 直接执行（需要可执行权限）
./scripts/check_environment.sh
```

## 常见问题

### Q: 脚本执行失败，提示 "Permission denied"
**A**: 确保脚本有执行权限：
```bash
chmod +x scripts/*.sh
```

### Q: 容器内找不到脚本
**A**: 确保脚本已通过 Docker 挂载到容器内。脚本应该在 `/workdir/scripts/` 目录下。

### Q: 如何查看脚本执行日志
**A**: 
- 脚本会直接输出到终端
- 如需保存日志，使用重定向：
```bash
bash scripts/download_model.sh 2>&1 | tee download.log
```

### Q: 如何中断脚本执行
**A**: 按 `Ctrl+C` 中断当前执行的脚本

### Q: 脚本执行到一半失败，如何继续
**A**: 
- 检查错误信息
- 修复问题后重新执行脚本
- 大部分脚本支持断点续传（如模型下载）

## 脚本详细说明

### check_environment.sh
- **依赖**: 无
- **执行时间**: 几秒钟
- **可重复执行**: 是

### download_model.sh
- **依赖**: Python, pip, modelscope
- **执行时间**: 取决于网络速度（可能数小时）
- **可重复执行**: 是（会询问是否重新下载）

### setup_docker.sh
- **依赖**: Docker, NVIDIA Container Toolkit
- **执行时间**: 几分钟（首次需要拉取镜像）
- **可重复执行**: 是（会检查容器是否已存在）

### init_llamafactory.sh
- **依赖**: Git, Python, pip
- **执行时间**: 10-30 分钟（取决于网络和编译速度）
- **可重复执行**: 是（会询问是否重新克隆）

### start_webui.sh
- **依赖**: LLaMA-Factory 已初始化
- **执行时间**: 持续运行
- **可重复执行**: 是

### verify_model.sh
- **依赖**: 模型已下载，LMDeploy
- **执行时间**: 持续运行
- **可重复执行**: 是
