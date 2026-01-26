# InternVL2-26B 部署与微调项目

本项目提供 InternVL2-26B 模型的完整部署和微调解决方案，支持 A100 八卡分布式训练，使用 LLaMA-Factory 框架进行微调。

## 项目概述

本项目旨在为 InternVL2-26B 视觉语言模型提供：
- Docker 容器化部署环境
- LLaMA-Factory 微调框架集成
- 自动化脚本和配置
- WebUI 可视化训练界面
- 模型验证和测试工具

## 环境要求

### 硬件要求
- **GPU**: 8x NVIDIA A100 (推荐) 或同等算力
- **显存**: 每张卡至少 40GB（全量微调）或 24GB（LoRA/QLoRA）
- **存储**: SSD 阵列（TB 级数据推荐）
- **内存**: 建议 256GB 以上

### 软件要求
- **操作系统**: Linux (Ubuntu 20.04+ 推荐)
- **Docker**: 20.10+ (推荐使用 Docker 官方仓库安装，详见 `docs/DOCKER_INSTALL.md`)
- **NVIDIA Container Toolkit**: 已正确配置
- **NVIDIA Driver**: 支持 CUDA 12.0+ (驱动版本 >= 525.60.13)
- **Python**: 3.8+ (容器内)

## 项目结构

```
vqa_quility/
├── models/              # 模型存储目录（Docker 挂载）
│   └── InternVL2-26B/  # InternVL2-26B 模型文件
├── data/               # 训练数据目录（Docker 挂载）
│   └── buffet_check.json  # 训练数据文件
├── workdir/            # 工作目录（Docker 挂载，包含 LLaMA-Factory）
├── scripts/            # 自动化脚本
│   ├── download_model.sh      # 模型下载脚本
│   ├── setup_docker.sh        # Docker 环境启动脚本
│   ├── init_llamafactory.sh   # LLaMA-Factory 初始化脚本
│   ├── start_webui.sh         # WebUI 启动脚本
│   ├── verify_model.sh        # 模型验证脚本
│   └── check_environment.sh   # 环境检查脚本
├── configs/            # 配置文件
│   ├── docker_run.sh          # Docker 运行命令配置
│   └── llamafactory_config/   # LLaMA-Factory 配置目录
├── templates/          # 模板文件
│   └── buffet_check.json      # 数据格式模板
└── README.md           # 项目文档
```

## 快速开始

### 1. 环境检查

首先运行环境检查脚本，确保所有依赖已正确配置：

```bash
bash scripts/check_environment.sh
```

### 2. 下载模型

使用 modelscope 下载 InternVL2-26B 模型：

```bash
bash scripts/download_model.sh
```

模型将下载到 `models/InternVL2-26B/` 目录。

### 3. 启动 Docker 容器

运行 Docker 环境设置脚本：

```bash
bash scripts/setup_docker.sh
```

或手动使用配置文件：

```bash
bash configs/docker_run.sh
```

**重要**: Docker 配置中必须包含 `--shm-size=32g`（或更大），否则多卡分布式训练时 NCCL 通信会因共享内存不足而崩溃。

### 4. 初始化 LLaMA-Factory

进入容器后，运行初始化脚本：

```bash
docker exec -it vqa_finetune /bin/bash
bash /workdir/scripts/init_llamafactory.sh
```

此脚本将：
- 克隆 LLaMA-Factory 最新版本
- 安装核心依赖
- 安装 FlashAttention-2（适配 A100，避免 26B 模型显存溢出）

### 5. 准备训练数据

将训练数据放置到 `data/` 目录，使用 `templates/buffet_check.json` 作为格式参考。

数据格式要求：
- JSON 数组格式
- 每个样本包含：`instruction`、`input`、`output`、`images`
- 图像路径使用容器内绝对路径（`/data/...`）
- 支持多图像输入

示例：
```json
[
  {
    "instruction": "对比以下两张图，判断图2的摆盘是否符合图1的SOP标准。",
    "input": "",
    "output": "符合标准。菜品中心对齐，装饰叶片完整。",
    "images": ["/data/standard_1.jpg", "/data/real_1.jpg"]
  }
]
```

### 6. 启动 WebUI

在容器内启动 LLaMA-Factory 的 WebUI（LlamaBoard）：

```bash
bash /workdir/scripts/start_webui.sh
```

访问 `http://localhost:8444` 进行可视化配置和训练。

### 7. 验证模型（可选）

在微调前，可以使用 LMDeploy 验证模型的零样本能力：

```bash
bash /workdir/scripts/verify_model.sh
```

## 详细步骤说明

### 模型下载

`scripts/download_model.sh` 脚本功能：
- 检查并安装 modelscope
- 创建模型存储目录
- 下载 InternVL2-26B 模型
- 验证模型完整性

### Docker 环境配置

关键配置点：
- **共享内存**: `--shm-size=32g`（必须！）
- **端口映射**:
  - `23333:23333` - LMDeploy 服务
  - `8444:8444` - LlamaBoard WebUI
- **挂载点**:
  - `models` - 模型存储
  - `data` - 训练数据
  - `workdir` - 工作目录

### LLaMA-Factory 配置

#### FlashAttention-2
必须安装 FlashAttention-2 以适配 A100，否则训练 26B 模型时显存会溢出。

#### 分布式训练
- 使用 DeepSpeed ZeRO-2 或 ZeRO-3
- 支持 TB 级数据在 8 张卡之间负载均衡
- 在 WebUI 中勾选 DeepSpeed 选项

#### 显存优化
- **全量微调**: 需要极高显存，建议使用 DeepSpeed ZeRO-3
- **LoRA/QLoRA**: 降低显存需求，适合显存不足的情况
- 在 WebUI 中选择相应的训练模式

### WebUI 使用

1. 访问 `http://localhost:8444`
2. 选择模型路径：`/models/InternVL2-26B`
3. 选择数据集：配置数据路径和格式
4. 选择训练模式：LoRA/QLoRA/全量微调
5. 配置训练参数：
   - 启用 FlashAttention-2
   - 选择 DeepSpeed ZeRO-2/ZeRO-3
   - 设置学习率、批次大小等
6. 开始训练

## 常见问题解答

### Q: 训练时出现 NCCL 错误
**A**: 确保 Docker 启动时设置了 `--shm-size=32g` 或更大。共享内存不足会导致多卡通信失败。

### Q: 显存溢出（OOM）
**A**: 
1. 检查 FlashAttention-2 是否已正确安装
2. 使用 LoRA/QLoRA 模式而非全量微调
3. 减小批次大小（batch size）
4. 使用 DeepSpeed ZeRO-3

### Q: 数据加载慢
**A**: 
1. 确保数据存储在 SSD 阵列中
2. 检查 Docker 挂载点是否正确
3. 使用数据预加载或缓存

### Q: WebUI 无法访问
**A**: 
1. 检查端口 8444 是否被占用
2. 确认容器内服务已启动
3. 检查防火墙设置

### Q: FlashAttention-2 安装失败
**A**: 
1. 确保在容器内执行安装
2. 检查 CUDA 版本兼容性
3. 尝试使用 `--no-build-isolation` 参数

## 性能优化建议

### 针对 A100 八卡的优化

1. **显存分配**
   - InternVL2-26B 全量微调需要极高显存
   - 建议使用 LoRA 或 QLoRA 模式
   - 在 WebUI 中启用 FlashAttention-2

2. **分布式插件**
   - 训练前确认选择 DeepSpeed ZeRO-2 或 ZeRO-3
   - 确保 TB 级数据在 8 张卡之间高效负载均衡

3. **数据读取**
   - TB 级数据建议存放在 SSD 阵列中
   - Docker 启动时通过 `-v` 映射，避免 IO 成为瓶颈
   - 考虑使用数据预加载

4. **训练监控**
   - 使用 `nvidia-smi` 监控显存使用
   - 使用 `docker stats` 监控容器资源
   - 查看训练日志及时发现问题

## 执行顺序总结

1. ✅ 运行 `scripts/check_environment.sh` 检查环境
2. ✅ 运行 `scripts/download_model.sh` 下载模型
3. ✅ 运行 `scripts/setup_docker.sh` 启动 Docker 容器
4. ✅ 在容器内运行 `scripts/init_llamafactory.sh` 初始化框架
5. ✅ 准备数据到 `data/` 目录，使用 `templates/buffet_check.json` 格式
6. ✅ 运行 `scripts/start_webui.sh` 启动 WebUI
7. ✅ 在 WebUI 中配置微调参数并开始训练

## 注意事项

- ⚠️ 确保 SSD 阵列用于 TB 级数据存储
- ⚠️ 训练前验证 FlashAttention-2 安装成功
- ⚠️ 使用 DeepSpeed ZeRO-2/ZeRO-3 进行分布式训练
- ⚠️ 监控显存使用，必要时使用 LoRA/QLoRA
- ⚠️ Docker 必须设置 `--shm-size=32g` 或更大

## 技术支持

如遇到问题，请检查：
1. 环境检查脚本输出
2. Docker 容器日志：`docker logs vqa_finetune`
3. LLaMA-Factory 文档：https://github.com/hiyouga/LLaMA-Factory
4. LMDeploy 文档：https://github.com/InternLM/lmdeploy

## 许可证

请参考各依赖项目的许可证：
- InternVL2-26B: 参考模型发布方许可证
- LLaMA-Factory: Apache 2.0
- LMDeploy: Apache 2.0
