#!/bin/bash
# OpenWrt 构建后处理脚本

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

# 配置变量
OPENWRT_DIR="openwrt"
OUTPUT_DIR="output"
BUILD_INFO_FILE="build-info.txt"

# 检查构建结果
check_build_result() {
    log_step "检查构建结果"
    
    if [ ! -d "$OPENWRT_DIR" ]; then
        log_error "OpenWrt 目录不存在: $OPENWRT_DIR"
        exit 1
    fi
    
    # 查找固件文件
    sysupgrade_files=$(find "$OPENWRT_DIR/bin/targets" -name "*sysupgrade.bin" 2>/dev/null || true)
    factory_files=$(find "$OPENWRT_DIR/bin/targets" -name "*factory.bin" 2>/dev/null || true)
    
    if [ -z "$sysupgrade_files" ] && [ -z "$factory_files" ]; then
        log_error "未找到生成的固件文件"
        exit 1
    fi
    
    log_info "找到固件文件:"
    for file in $sysupgrade_files $factory_files; do
        if [ -f "$file" ]; then
            log_info "  - $(basename "$file") ($(du -h "$file" | cut -f1))"
        fi
    done
}

# 复制固件文件
copy_firmware_files() {
    log_step "复制固件文件"
    
    mkdir -p "$OUTPUT_DIR"
    
    # 复制所有固件文件
    for file in $sysupgrade_files $factory_files; do
        if [ -f "$file" ]; then
            cp "$file" "$OUTPUT_DIR/"
            log_info "复制: $(basename "$file")"
        fi
    done
    
    log_info "固件文件复制完成"
}

# 生成构建信息
generate_build_info() {
    log_step "生成构建信息"
    
    cat > "$BUILD_INFO_FILE" << EOF
OpenWrt TP842N-V3 打印服务器构建信息
========================================

构建时间: $(date)
OpenWrt 版本: 23.05.3
目标设备: TP842N-V3 (AR9531)
Flash 大小: 16MB

固件文件:
$(find "$OUTPUT_DIR" -name "*.bin" -exec basename {} \; | sed 's/^/  - /')

文件大小:
$(find "$OUTPUT_DIR" -name "*.bin" -exec du -h {} \; | sed 's/^/  /')

Git 信息:
$(if [ -d .git ]; then
    echo "  提交: $(git rev-parse --short HEAD 2>/dev/null || echo 'unknown')"
    echo "  分支: $(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo 'unknown')"
    echo "  状态: $(git status --porcelain 2>/dev/null | wc -l) 个修改的文件"
fi)

系统信息:
  构建主机: $(hostname)
  内核版本: $(uname -r)
  架构: $(uname -m)
  内存: $(free -h | awk 'NR==2{print $2}')
  磁盘空间: $(df -h . | tail -1 | awk '{print $4}')

功能特性:
  - CUPS 2.4.x 中文打印服务
  - HP LaserJet 系列驱动支持
  - USB 打印机即插即用
  - 定时重启功能
  - 中文 Web 管理界面
  - 16MB Flash 优化

默认配置:
  - LAN IP: 192.168.10.1
  - Web 登录: admin / thdn12345678
  - Wi-Fi SSID: THDN-dayin
  - Wi-Fi 密码: thdn12345678
  - 主机名: THDN-PrintServer

支持的打印机:
  - HP LaserJet 1020
  - HP LaserJet 1020plus
  - HP LaserJet 1007
  - HP LaserJet 1008
  - HP LaserJet 1108

构建命令:
  ./build.sh

刷写方法:
  ./scripts/flash-firmware.sh -t output/*.bin
  ./scripts/flash-firmware.sh -w 192.168.10.1 output/*.bin

注意事项:
  - 首次启动需要 2-3 分钟完成初始化
  - 确保电源稳定，刷写过程中不要断电
  - 建议使用原厂电源适配器

技术支持:
  - 项目基于 OpenWrt 官方源码
  - 使用最新稳定版依赖
  - 定期更新和安全修复

许可证: GPL-2.0
EOF

    log_info "构建信息已保存到: $BUILD_INFO_FILE"
}

# 验证固件完整性
verify_firmware() {
    log_step "验证固件完整性"
    
    local errors=0
    
    for file in "$OUTPUT_DIR"/*.bin; do
        if [ -f "$file" ]; then
            log_info "验证: $(basename "$file")"
            
            # 检查文件大小
            file_size=$(stat -c%s "$file")
            if [ "$file_size" -lt 1048576 ]; then # 小于 1MB
                log_error "文件过小: $file_size bytes"
                ((errors++))
            elif [ "$file_size" -gt 16777216 ]; then # 大于 16MB
                log_error "文件过大: $file_size bytes"
                ((errors++))
            else
                log_info "  文件大小: $file_size bytes ($(du -h "$file" | cut -f1))"
            fi
            
            # 检查文件类型
            file_type=$(file -b "$file")
            log_info "  文件类型: $file_type"
            
            # 生成校验和
            log_info "  MD5: $(md5sum "$file" | cut -d' ' -f1)"
            log_info "  SHA256: $(sha256sum "$file" | cut -d' ' -f1)"
        fi
    done
    
    if [ $errors -gt 0 ]; then
        log_error "固件验证失败，发现 $errors 个错误"
        exit 1
    fi
    
    log_info "固件验证完成"
}

# 生成校验和文件
generate_checksums() {
    log_step "生成校验和文件"
    
    cd "$OUTPUT_DIR"
    
    # 生成 MD5 校验和
    find . -name "*.bin" -type f | sort | xargs md5sum > MD5SUMS.txt
    
    # 生成 SHA256 校验和
    find . -name "*.bin" -type f | sort | xargs sha256sum > SHA256SUMS.txt
    
    cd ..
    
    log_info "校验和文件生成完成"
}

# 显示构建摘要
show_build_summary() {
    log_step "构建摘要"
    
    echo ""
    echo "=============================================="
    echo "OpenWrt TP842N-V3 打印服务器构建完成"
    echo "=============================================="
    echo "构建时间: $(date)"
    echo "输出目录: $(pwd)/$OUTPUT_DIR"
    echo ""
    echo "生成的固件:"
    ls -lh "$OUTPUT_DIR"/*.bin 2>/dev/null || echo "无固件文件"
    echo ""
    echo "文件校验和:"
    cat "$OUTPUT_DIR/MD5SUMS.txt" 2>/dev/null || echo "无校验和文件"
    echo ""
    echo "构建信息: $(pwd)/$BUILD_INFO_FILE"
    echo "=============================================="
    echo ""
    echo "下一步操作:"
    echo "1. 验证固件文件完整性"
    echo "2. 使用刷写脚本刷入固件"
    echo "3. 创建发布包（可选）"
    echo ""
    echo "刷写命令:"
    echo "  ./scripts/flash-firmware.sh -t $OUTPUT_DIR/*sysupgrade.bin"
    echo ""
    echo "创建发布:"
    echo "  ./scripts/make-release.sh"
}

# 清理临时文件
cleanup_temp_files() {
    log_step "清理临时文件"
    
    # 清理 OpenWrt 临时文件
    if [ -d "$OPENWRT_DIR/tmp" ]; then
        rm -rf "$OPENWRT_DIR/tmp"/*
        log_info "清理 OpenWrt 临时文件"
    fi
    
    # 清理下载缓存（可选）
    # if [ -d "$OPENWRT_DIR/dl" ]; then
    #     find "$OPENWRT_DIR/dl" -type f -mtime +7 -delete
    #     log_info "清理旧下载文件"
    # fi
}

# 主函数
main() {
    log_info "开始 OpenWrt 构建后处理"
    
    check_build_result
    copy_firmware_files
    generate_build_info
    verify_firmware
    generate_checksums
    cleanup_temp_files
    show_build_summary
    
    log_info "构建后处理完成！"
}

# 运行主函数
main "$@"
