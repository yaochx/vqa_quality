# Docker 安装指南

## 推荐安装方式

对于需要 GPU 支持（NVIDIA Container Toolkit）的生产环境，**强烈推荐使用 Docker 官方仓库安装 Docker CE**。

### 方式 1: Docker 官方仓库（推荐）

这是最推荐的方式，可以获得最新版本和最佳 GPU 支持：

```bash
# 1. 卸载旧版本（如有）
sudo apt-get remove docker docker-engine docker.io containerd runc

# 2. 安装依赖
sudo apt-get update
sudo apt-get install -y \
    ca-certificates \
    curl \
    gnupg \
    lsb-release

# 3. 添加 Docker 官方 GPG 密钥
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg

# 4. 设置仓库
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# 5. 安装 Docker Engine
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# 6. 验证安装
sudo docker run hello-world
```

### 方式 2: Ubuntu 官方仓库（备选）

如果无法使用 Docker 官方仓库，可以使用 Ubuntu 官方维护的 `docker.io` 包：

```bash
sudo apt update
sudo apt install -y docker.io
sudo systemctl start docker
sudo systemctl enable docker

# 验证安装
sudo docker run hello-world
```

**优点**:
- 稳定可靠
- 与 Ubuntu 系统集成良好
- 版本: 28.2.2-0ubuntu1~22.04.1

**缺点**:
- 版本可能较旧
- 更新频率较低

### 方式 3: Snap（不推荐用于 GPU 场景）

```bash
sudo snap install docker
```

**不推荐的原因**:
- Snap 版本的 Docker 可能存在权限和挂载问题
- 与 NVIDIA Container Toolkit 的集成可能有问题
- 文件系统挂载（如 `-v` 参数）可能受限

### 方式 4: Podman（不推荐）

```bash
sudo apt install podman-docker
```

**不推荐的原因**:
- Podman 不是真正的 Docker，是兼容层
- 可能与某些 Docker 功能不兼容
- GPU 支持可能有问题

## 安装 NVIDIA Container Toolkit

无论使用哪种方式安装 Docker，都需要安装 NVIDIA Container Toolkit 以支持 GPU：

```bash
# 1. 配置生产仓库
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/$distribution/libnvidia-container.list | \
    sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
    sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

# 2. 安装
sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit

# 3. 配置 Docker
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker

# 4. 验证 GPU 支持
sudo docker run --rm --gpus all nvidia/cuda:11.8.0-base-ubuntu22.04 nvidia-smi
```

## 配置 Docker 用户权限（可选）

为了避免每次使用 `sudo`，可以将用户添加到 docker 组：

```bash
# 添加用户到 docker 组
sudo usermod -aG docker $USER

# 重新登录或执行以下命令使更改生效
newgrp docker

# 验证（不需要 sudo）
docker run hello-world
```

## 验证安装

运行以下命令验证 Docker 和 GPU 支持：

```bash
# 检查 Docker 版本
docker --version

# 检查 Docker 服务状态
sudo systemctl status docker

# 测试 GPU 支持
docker run --rm --gpus all nvidia/cuda:11.8.0-base-ubuntu22.04 nvidia-smi
```

## 总结

| 安装方式 | 推荐度 | 适用场景 |
|---------|--------|---------|
| Docker 官方仓库 | ⭐⭐⭐⭐⭐ | 生产环境，需要最新功能和最佳 GPU 支持 |
| Ubuntu docker.io | ⭐⭐⭐⭐ | 稳定优先，版本要求不严格 |
| Snap | ⭐⭐ | 快速测试，不推荐用于生产 |
| Podman | ⭐ | 特殊需求，不推荐用于 GPU 场景 |

**对于本项目（InternVL2-26B 微调），强烈推荐使用方式 1（Docker 官方仓库）或方式 2（Ubuntu docker.io）。**
