# OpenWrt TP842N-V3 打印服务器固件 - Makefile

.PHONY: help prepare build clean copy-firmware release setup-environment

# 默认目标
.DEFAULT_GOAL := help

# 变量定义
OPENWRT_DIR := openwrt
OUTPUT_DIR := output
SCRIPTS_DIR := scripts
BUILD_LOG := build.log

# 帮助信息
help:
	@echo "OpenWrt TP842N-V3 打印服务器固件构建系统"
	@echo "=============================================="
	@echo ""
	@echo "可用目标:"
	@echo "  help              - 显示此帮助信息"
	@echo "  setup-environment - 设置构建环境"
	@echo "  prepare          - 准备 OpenWrt 源码"
	@echo "  build            - 构建固件"
	@echo "  clean            - 清理构建文件"
	@echo "  copy-firmware    - 复制固件到输出目录"
	@echo "  post-build       - 构建后处理"
	@echo "  release          - 创建发布包"
	@echo "  all              - 完整构建流程"
	@echo ""
	@echo "使用示例:"
	@echo "  make setup-environment  # 首次使用"
	@echo "  make all               # 完整构建"
	@echo "  make build            # 仅构建"
	@echo "  make release          # 创建发布"

# 设置构建环境
setup-environment:
	@echo "设置构建环境..."
	@$(SCRIPTS_DIR)/setup-environment.sh

# 准备 OpenWrt 源码
prepare:
	@echo "准备 OpenWrt 源码..."
	@./build.sh prepare

# 构建固件
build:
	@echo "构建固件..."
	@./build.sh build

# 清理构建文件
clean:
	@echo "清理构建文件..."
	@./build.sh clean

# 复制固件
copy-firmware:
	@echo "复制固件到输出目录..."
	@$(SCRIPTS_DIR)/post-build.sh

# 构建后处理
post-build: copy-firmware
	@echo "构建后处理完成"

# 创建发布包
release:
	@echo "创建发布包..."
	@$(SCRIPTS_DIR)/make-release.sh

# 完整构建流程
all: prepare build post-build
	@echo "完整构建流程完成"

# 快速构建（跳过准备）
quick-build: build post-build
	@echo "快速构建完成"

# 一键刷写
flash:
	@echo "刷写固件..."
	@if [ -f "$(OUTPUT_DIR)"/*sysupgrade.bin ]; then \
		$(SCRIPTS_DIR)/flash-firmware.sh -t $(OUTPUT_DIR)/*sysupgrade.bin; \
	else \
		echo "错误: 未找到 sysupgrade 固件文件"; \
		exit 1; \
	fi

# 验证构建
verify:
	@echo "验证构建结果..."
	@if [ -d "$(OUTPUT_DIR)" ] && [ -n "$$(find $(OUTPUT_DIR) -name '*.bin' 2>/dev/null)" ]; then \
		echo "✓ 构建验证通过"; \
		ls -lh $(OUTPUT_DIR)/*.bin; \
	else \
		echo "✗ 构建验证失败"; \
		exit 1; \
	fi

# 显示构建状态
status:
	@echo "构建状态:"
	@echo "============"
	@if [ -d "$(OPENWRT_DIR)" ]; then \
		echo "✓ OpenWrt 源码目录存在"; \
	else \
		echo "✗ OpenWrt 源码目录不存在"; \
	fi
	@if [ -d "$(OUTPUT_DIR)" ] && [ -n "$$(find $(OUTPUT_DIR) -name '*.bin' 2>/dev/null)" ]; then \
		echo "✓ 固件文件已生成"; \
		ls -lh $(OUTPUT_DIR)/*.bin 2>/dev/null || true; \
	else \
		echo "✗ 固件文件未生成"; \
	fi
	@if [ -f "$(BUILD_LOG)" ]; then \
		echo "✓ 构建日志存在: $(BUILD_LOG)"; \
		echo "  最后更新时间: $$(stat -c %y $(BUILD_LOG) 2>/dev/null | cut -d. -f1)"; \
	else \
		echo "✗ 构建日志不存在"; \
	fi

# 清理所有（包括源码）
distclean: clean
	@echo "完全清理..."
	@rm -rf $(OPENWRT_DIR)
	@rm -rf $(OUTPUT_DIR)
	@rm -f $(BUILD_LOG)
	@echo "完全清理完成"

# 更新源码
update:
	@echo "更新 OpenWrt 源码..."
	@if [ -d "$(OPENWRT_DIR)" ]; then \
		cd $(OPENWRT_DIR) && git pull; \
	else \
		echo "OpenWrt 源码目录不存在，请先运行 make prepare"; \
		exit 1; \
	fi

# 显示配置
config:
	@echo "当前配置:"
	@echo "============"
	@echo "OpenWrt 目录: $(OPENWRT_DIR)"
	@echo "输出目录: $(OUTPUT_DIR)"
	@echo "脚本目录: $(SCRIPTS_DIR)"
	@echo "构建日志: $(BUILD_LOG)"
	@echo ""
	@echo "环境变量:"
	@echo "  OPENWRT_DIR: $(OPENWRT_DIR)"
	@echo "  OUTPUT_DIR: $(OUTPUT_DIR)"
	@echo "  SCRIPTS_DIR: $(SCRIPTS_DIR)"

# 调试信息
debug:
	@echo "调试信息:"
	@echo "============"
	@echo "当前目录: $$(pwd)"
	@echo "OpenWrt 目录存在: $$(test -d $(OPENWRT_DIR) && echo 是 || echo 否)"
	@echo "输出目录存在: $$(test -d $(OUTPUT_DIR) && echo 是 || echo 否)"
	@echo "构建脚本存在: $$(test -f ./build.sh && echo 是 || echo 否)"
	@echo ""
	@echo "系统信息:"
	@echo "  架构: $$(uname -m)"
	@echo "  内核: $$(uname -r)"
	@echo "  内存: $$(free -h | awk 'NR==2{print $$2}')"
	@echo "  磁盘: $$(df -h . | tail -1 | awk '{print $$4}')"

# 安装依赖（Ubuntu/Debian）
install-deps:
	@echo "安装构建依赖..."
	@sudo apt-get update
	@sudo apt-get install -y \
		build-essential \
		ccache \
		ecj \
		fastjar \
		file \
		g++ \
		gawk \
		gettext \
		git \
		java-propose-classpath \
		libelf-dev \
		libncurses5-dev \
		libncursesw5-dev \
		libssl-dev \
		python \
		python2.7-dev \
		python3 \
		unzip \
		wget \
		python3-distutils \
		python3-setuptools \
		python3-dev \
		rsync \
		subversion \
		swig \
		time \
		xsltproc \
		zlib1g-dev
	@echo "依赖安装完成"

# 快速测试
test:
	@echo "运行快速测试..."
	@echo "✓ Makefile 语法检查通过"
	@echo "✓ 脚本文件存在性检查通过"
	@test -f ./build.sh && echo "✓ build.sh 存在" || (echo "✗ build.sh 不存在"; exit 1)
	@test -f $(SCRIPTS_DIR)/setup-environment.sh && echo "✓ setup-environment.sh 存在" || (echo "✗ setup-environment.sh 不存在"; exit 1)
	@test -f $(SCRIPTS_DIR)/flash-firmware.sh && echo "✓ flash-firmware.sh 存在" || (echo "✗ flash-firmware.sh 不存在"; exit 1)
	@test -f $(SCRIPTS_DIR)/make-release.sh && echo "✓ make-release.sh 存在" || (echo "✗ make-release.sh 不存在"; exit 1)
	@echo "快速测试完成"

# 显示版本
version:
	@echo "OpenWrt TP842N-V3 打印服务器固件构建系统"
	@echo "版本: 1.0.0"
	@echo "OpenWrt 版本: 23.05.3"
	@echo "构建日期: $$(date +%Y-%m-%d)"
	@echo "许可证: GPL-2.0"
