#!/bin/bash
# TP842N-V3 固件刷写脚本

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

# 检查依赖
check_dependencies() {
    log_step "检查依赖工具"
    
    # 检查是否安装了 tftpd
    if ! command -v tftpd-hpa >/dev/null 2>&1 && ! command -v atftpd >/dev/null 2>&1; then
        log_warn "未检测到 TFTP 服务器，建议安装 tftpd-hpa"
        echo "安装命令: sudo apt-get install tftpd-hpa"
    fi
    
    # 检查是否安装了 curl
    if ! command -v curl >/dev/null 2>&1; then
        log_error "未安装 curl，请先安装: sudo apt-get install curl"
        exit 1
    fi
    
    log_info "依赖检查完成"
}

# 显示使用说明
show_usage() {
    echo "TP842N-V3 固件刷写脚本"
    echo ""
    echo "使用方法:"
    echo "  $0 [选项] <固件文件>"
    echo ""
    echo "选项:"
    echo "  -t, --tftp     使用 TFTP 方式刷写"
    echo "  -w, --web      使用 Web 方式刷写"
    echo "  -s, --ssh      使用 SSH 方式刷写"
    echo "  -h, --help     显示此帮助信息"
    echo ""
    echo "示例:"
    echo "  $0 -t openwrt-ar71xx-generic-tl-wr842n-v3-squashfs-sysupgrade.bin"
    echo "  $0 -w 192.168.1.1 firmware.bin"
    echo "  $0 -s 192.168.1.1 firmware.bin"
}

# TFTP 刷写方式
flash_tftp() {
    local firmware_file=$1
    local router_ip=${2:-192.168.1.1}
    
    log_step "准备 TFTP 刷写"
    
    if [ ! -f "$firmware_file" ]; then
        log_error "固件文件不存在: $firmware_file"
        exit 1
    fi
    
    # 检查文件大小
    file_size=$(stat -c%s "$firmware_file")
    if [ "$file_size" -gt 16777216 ]; then # 16MB
        log_error "固件文件过大 ($file_size bytes)，超过 16MB 限制"
        exit 1
    fi
    
    log_info "固件文件: $firmware_file"
    log_info "文件大小: $file_size bytes"
    log_info "路由器 IP: $router_ip"
    
    # 复制固件到 TFTP 目录
    if [ -d "/srv/tftp" ]; then
        TFTP_DIR="/srv/tftp"
    elif [ -d "/var/lib/tftpboot" ]; then
        TFTP_DIR="/var/lib/tftpboot"
    elif [ -d "/tftpboot" ]; then
        TFTP_DIR="/tftpboot"
    else
        log_error "未找到 TFTP 目录，请手动复制固件到 TFTP 服务器目录"
        exit 1
    fi
    
    log_info "复制固件到 TFTP 目录: $TFTP_DIR"
    cp "$firmware_file" "$TFTP_DIR/tp_recovery.bin"
    
    log_warn "请按以下步骤操作:"
    echo "1. 确保路由器已连接到网络"
    echo "2. 按住路由器上的 RESET 按钮"
    echo "3. 打开路由器电源"
    echo "4. 保持按住 RESET 按钮约 5-10 秒"
    echo "5. 等待路由器自动下载并刷写固件"
    echo "6. 整个过程大约需要 2-3 分钟"
    echo ""
    log_warn "不要中断电源或网络连接！"
    
    read -p "按回车键继续，或按 Ctrl+C 取消..."
}

# Web 刷写方式
flash_web() {
    local router_ip=$1
    local firmware_file=$2
    
    log_step "准备 Web 刷写"
    
    if [ ! -f "$firmware_file" ]; then
        log_error "固件文件不存在: $firmware_file"
        exit 1
    fi
    
    log_info "路由器 IP: $router_ip"
    log_info "固件文件: $firmware_file"
    
    # 检查路由器是否在线
    if ! ping -c 1 -W 2 "$router_ip" >/dev/null 2>&1; then
        log_error "无法连接到路由器: $router_ip"
        exit 1
    fi
    
    log_warn "请按以下步骤操作:"
    echo "1. 在浏览器中访问: http://$router_ip"
    echo "2. 登录路由器管理界面"
    echo "3. 导航到 系统工具 -> 固件升级"
    echo "4. 选择固件文件: $firmware_file"
    echo "5. 点击升级按钮"
    echo "6. 等待升级完成（约 2-3 分钟）"
    echo ""
    log_warn "升级过程中不要断电！"
    
    read -p "按回车键继续，或按 Ctrl+C 取消..."
}

# SSH 刷写方式
flash_ssh() {
    local router_ip=$1
    local firmware_file=$2
    
    log_step "准备 SSH 刷写"
    
    if [ ! -f "$firmware_file" ]; then
        log_error "固件文件不存在: $firmware_file"
        exit 1
    fi
    
    if ! command -v ssh >/dev/null 2>&1; then
        log_error "未安装 SSH 客户端，请先安装: sudo apt-get install openssh-client"
        exit 1
    fi
    
    log_info "路由器 IP: $router_ip"
    log_info "固件文件: $firmware_file"
    
    # 检查路由器 SSH 是否在线
    if ! nc -z -w 2 "$router_ip" 22 >/dev/null 2>&1; then
        log_error "无法连接到路由器的 SSH 服务: $router_ip:22"
        exit 1
    fi
    
    log_warn "请确保:"
    echo "1. 路由器已启用 SSH 服务"
    echo "2. 你知道 SSH 登录用户名和密码"
    echo "3. 路由器有足够的存储空间"
    echo ""
    
    read -p "SSH 用户名 [root]: " ssh_user
    ssh_user=${ssh_user:-root}
    
    log_info "使用 SCP 复制固件到路由器..."
    scp "$firmware_file" "${ssh_user}@${router_ip}:/tmp/firmware.bin"
    
    log_info "通过 SSH 执行固件升级..."
    ssh "${ssh_user}@${router_ip}" "sysupgrade -F /tmp/firmware.bin"
    
    log_info "升级命令已发送，路由器将自动重启"
}

# 验证固件
verify_firmware() {
    local firmware_file=$1
    
    log_step "验证固件文件"
    
    if [ ! -f "$firmware_file" ]; then
        log_error "固件文件不存在: $firmware_file"
        return 1
    fi
    
    # 检查文件大小
    file_size=$(stat -c%s "$firmware_file")
    if [ "$file_size" -lt 1048576 ]; then # 小于 1MB
        log_error "固件文件过小 ($file_size bytes)，可能损坏"
        return 1
    fi
    
    if [ "$file_size" -gt 16777216 ]; then # 大于 16MB
        log_error "固件文件过大 ($file_size bytes)，超过 16MB 限制"
        return 1
    fi
    
    # 检查文件类型
    file_type=$(file -b "$firmware_file")
    if [[ "$file_type" != *"Linux"* ]] && [[ "$file_type" != *"data"* ]]; then
        log_warn "文件类型检查异常: $file_type"
    fi
    
    log_info "固件验证通过"
    return 0
}

# 主函数
main() {
    log_info "TP842N-V3 固件刷写工具"
    echo ""
    
    check_dependencies
    
    if [ $# -eq 0 ]; then
        show_usage
        exit 1
    fi
    
    # 解析参数
    while [[ $# -gt 0 ]]; do
        case $1 in
            -t|--tftp)
                shift
                if [ $# -lt 1 ]; then
                    log_error "缺少固件文件参数"
                    exit 1
                fi
                firmware_file=$1
                shift
                router_ip=${1:-192.168.1.1}
                if verify_firmware "$firmware_file"; then
                    flash_tftp "$firmware_file" "$router_ip"
                fi
                exit 0
                ;;
            -w|--web)
                shift
                if [ $# -lt 2 ]; then
                    log_error "缺少参数，需要路由器 IP 和固件文件"
                    exit 1
                fi
                router_ip=$1
                shift
                firmware_file=$1
                if verify_firmware "$firmware_file"; then
                    flash_web "$router_ip" "$firmware_file"
                fi
                exit 0
                ;;
            -s|--ssh)
                shift
                if [ $# -lt 2 ]; then
                    log_error "缺少参数，需要路由器 IP 和固件文件"
                    exit 1
                fi
                router_ip=$1
                shift
                firmware_file=$1
                if verify_firmware "$firmware_file"; then
                    flash_ssh "$router_ip" "$firmware_file"
                fi
                exit 0
                ;;
            -h|--help)
                show_usage
                exit 0
                ;;
            *)
                log_error "未知选项: $1"
                show_usage
                exit 1
                ;;
        esac
    done
    
    show_usage
}

# 运行主函数
main "$@"
