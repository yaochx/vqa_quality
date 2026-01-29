#!/bin/bash
# LLaMA-Factory 初始化脚本
# 在 Docker 容器内执行此脚本以安装和配置 LLaMA-Factory

set -e

echo "=========================================="
echo "LLaMA-Factory 初始化脚本"
echo "=========================================="

# 指定 LLaMA-Factory 版本（tag），方便在 Python 版本和依赖上保持可控
# 注意：从 0.9.4 起官方要求 Python >= 3.11，本容器当前为 Python 3.10
# 如需使用最新特性，建议升级基础镜像到 Python 3.11+ 后再调整此变量。
LLAMAF_FACTORY_VERSION="0.9.4"

# 切换到工作目录
WORKDIR="/workdir"
cd "$WORKDIR" || exit 1
echo "[1/5] 切换到工作目录: $WORKDIR"

# 检查 LLaMA-Factory 是否已存在
if [ -d "$WORKDIR/LLaMA-Factory" ]; then
    echo "[2/5] 检测到 LLaMA-Factory 目录已存在"
    read -p "是否重新克隆？(y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "删除现有目录..."
        rm -rf "$WORKDIR/LLaMA-Factory"
    else
        echo "使用现有 LLaMA-Factory 目录"
        cd "$WORKDIR/LLaMA-Factory"
    fi
fi

# 克隆 LLaMA-Factory（如果不存在）
if [ ! -d "$WORKDIR/LLaMA-Factory" ]; then
    echo "[2/5] 克隆 LLaMA-Factory (tag: v${LLAMAF_FACTORY_VERSION})..."
    # 优先尝试按指定 tag 克隆，失败则回退到 main 分支
    if git clone --branch "v${LLAMAF_FACTORY_VERSION}" --depth 1 https://github.com/hiyouga/LLaMA-Factory.git "$WORKDIR/LLaMA-Factory"; then
        echo "✓ 已克隆指定版本 v${LLAMAF_FACTORY_VERSION}"
    else
        echo "⚠ 无法克隆指定 tag v${LLAMAF_FACTORY_VERSION}，回退到 main 分支最新代码"
        git clone --depth 1 https://github.com/hiyouga/LLaMA-Factory.git "$WORKDIR/LLaMA-Factory"
    fi
    cd "$WORKDIR/LLaMA-Factory"
    echo "✓ LLaMA-Factory 克隆完成"
else
    cd "$WORKDIR/LLaMA-Factory"
    echo "[2/5] 使用现有 LLaMA-Factory 目录"
fi

# 安装核心依赖
echo "[3/5] 安装核心依赖..."

# 检查 Python 版本是否满足当前 LLaMA-Factory 要求（>=3.11）
PY_MAJOR=$(python -c 'import sys; print(sys.version_info.major)')
PY_MINOR=$(python -c 'import sys; print(sys.version_info.minor)')

if [ "$PY_MAJOR" -lt 3 ] || { [ "$PY_MAJOR" -eq 3 ] && [ "$PY_MINOR" -lt 11 ]; }; then
    echo "✗ 当前 Python 版本为 ${PY_MAJOR}.${PY_MINOR}，LLaMA-Factory v${LLAMAF_FACTORY_VERSION} 官方要求 Python >= 3.11"
    echo "  请考虑以下方案之一："
    echo "  1) 更换为 Python 3.11+ 的基础镜像（推荐），然后重新运行本脚本；"
    echo "  2) 手动在容器内安装一个兼容 Python 3.10 的 LLaMA-Factory 历史版本（例如通过 pip 指定旧版本）。"
    echo "     示例：pip install \"llamafactory[torch,metrics,modelscope]==0.9.0\"  （请以官方文档为准校验版本号）"
    exit 1
fi

pip install -e ".[torch,metrics,modelscope]"
echo "✓ 核心依赖安装完成"

# 安装 FlashAttention-2（适配 A100，避免 26B 模型显存溢出）
echo "[4/5] 安装 FlashAttention-2..."
echo "注意: FlashAttention-2 编译可能需要几分钟时间"
pip install flash-attn --no-build-isolation
echo "✓ FlashAttention-2 安装完成"

# 验证安装
echo "[5/5] 验证安装..."
python -c "
try:
    import llamafactory
    print('✓ llamafactory 模块导入成功')
except ImportError as e:
    print(f'✗ llamafactory 导入失败: {e}')
    exit(1)

try:
    import flash_attn
    print('✓ flash_attn 模块导入成功')
except ImportError as e:
    print(f'⚠ flash_attn 导入失败: {e}')
    print('  如果训练时出现显存问题，请检查 FlashAttention-2 安装')
"

echo ""
echo "=========================================="
echo "✓ LLaMA-Factory 初始化完成！"
echo "=========================================="
echo "当前目录: $(pwd)"
echo ""
echo "下一步:"
echo "1. 准备训练数据到 /data 目录"
echo "2. 运行 scripts/start_webui.sh 启动 WebUI"
echo "3. 或使用 llamafactory-cli 命令行工具进行训练"
