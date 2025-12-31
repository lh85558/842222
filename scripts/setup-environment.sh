#!/bin/bash
# OpenWrt 构建环境设置脚本

set -euo pipefail

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# 检查系统
check_system() {
    log_step "检查系统环境"
    
    # 检查 Ubuntu 版本
    if ! grep -q "Ubuntu 22.04" /etc/os-release 2>/dev/null; then
        log_warn "未检测到 Ubuntu 22.04 LTS，继续运行但可能遇到问题"
    else
        log_info "检测到 Ubuntu 22.04 LTS"
    fi
    
    # 检查架构
    arch=$(uname -m)
    log_info "系统架构: $arch"
    
    # 检查内核版本
    kernel=$(uname -r)
    log_info "内核版本: $kernel"
}

# 检查硬件资源
check_resources() {
    log_step "检查硬件资源"
    
    # 检查内存
    total_memory=$(free -m | awk 'NR==2{print $2}')
    log_info "总内存: ${total_memory}MB"
    if [ "$total_memory" -lt 4096 ]; then
        log_warn "内存小于 4GB，构建速度可能较慢"
    fi
    
    # 检查 CPU 核心数
    cores=$(nproc)
    log_info "CPU 核心数: $cores"
    
    # 检查磁盘空间
    available_space=$(df -h . | tail -1 | awk '{print $4}')
    log_info "可用磁盘空间: $available_space"
    
    # 检查 tmp 空间
    tmp_space=$(df -h /tmp 2>/dev/null | tail -1 | awk '{print $4}' || echo "未知")
    log_info "/tmp 可用空间: $tmp_space"
}

# 安装基础依赖
install_base_deps() {
    log_step "安装基础依赖包"
    
    sudo apt-get update
    
    # 基础构建工具
    sudo apt-get install -y \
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
        
    log_info "基础依赖安装完成"
}

# 安装推荐工具
install_recommended_tools() {
    log_step "安装推荐工具"
    
    sudo apt-get install -y \
        htop \
        tree \
        curl \
        vim \
        nano \
        screen \
        tmux \
        jq \
        unzip \
        zip \
        p7zip-full
        
    log_info "推荐工具安装完成"
}

# 配置 Git
setup_git() {
    log_step "配置 Git"
    
    # 检查 Git 是否已配置
    if [ -z "$(git config --global user.name 2>/dev/null)" ]; then
        read -p "请输入 Git 用户名: " git_name
        git config --global user.name "$git_name"
    fi
    
    if [ -z "$(git config --global user.email 2>/dev/null)" ]; then
        read -p "请输入 Git 邮箱: " git_email
        git config --global user.email "$git_email"
    fi
    
    # 配置 Git 别名
    git config --global alias.st status
    git config --global alias.co checkout
    git config --global alias.br branch
    git config --global alias.ci commit
    
    log_info "Git 配置完成"
}

# 配置 ccache
setup_ccache() {
    log_step "配置 ccache"
    
    # 设置 ccache 最大缓存大小
    ccache -M 5G
    
    # 显示 ccache 状态
    ccache -s
    
    log_info "ccache 配置完成"
}

# 创建项目结构
create_project_structure() {
    log_step "创建项目结构"
    
    # 创建必要的目录
    mkdir -p {logs,output,scripts,docs}
    
    # 创建日志文件
    touch logs/build.log
    
    log_info "项目结构创建完成"
}

# 显示系统信息
show_system_info() {
    log_step "系统信息汇总"
    
    echo "=============================================="
    echo "OpenWrt 构建环境信息"
    echo "=============================================="
    echo "操作系统: $(lsb_release -d 2>/dev/null | cut -f2 || echo '未知')"
    echo "内核版本: $(uname -r)"
    echo "系统架构: $(uname -m)"
    echo "CPU 核心: $(nproc)"
    echo "总内存: $(free -h | awk 'NR==2{print $2}')"
    echo "可用磁盘: $(df -h . | tail -1 | awk '{print $4}')"
    echo "当前用户: $(whoami)"
    echo "当前目录: $(pwd)"
    echo "=============================================="
}

# 主函数
main() {
    log_info "开始设置 OpenWrt 构建环境"
    
    check_system
    check_resources
    install_base_deps
    install_recommended_tools
    setup_git
    setup_ccache
    create_project_structure
    show_system_info
    
    log_info "环境设置完成！"
    echo ""
    echo "下一步:"
    echo "1. 运行 ./build.sh 开始构建固件"
    echo "2. 或者手动执行构建步骤"
    echo ""
    echo "提示: 建议重启系统以确保所有更改生效"
}

# 运行主函数
main "$@"
