# OpenWrt TP842N-V3 打印服务器固件更新日志

## [1.0.0] - 2024-01-01

### 新增功能
- 基于 OpenWrt 23.05.3 稳定版构建
- 集成 CUPS 2.4.x 中文打印服务
- 预装 HP LaserJet 系列驱动（1020/1020plus/1007/1008/1108）
- USB 打印机即插即用支持
- 定时重启功能（每周日凌晨 3 点）
- 中文 Web 管理界面
- 一键构建脚本
- GitHub Actions 云编译支持
- 本地编译环境设置脚本
- 固件刷写工具脚本
- 发布打包脚本

### 默认配置
- LAN IP: 192.168.10.1
- Web 登录: admin / thdn12345678
- Wi-Fi SSID: THDN-dayin
- Wi-Fi 密码: thdn12345678
- 主机名: THDN-PrintServer

### 技术特性
- 16MB Flash 优化配置
- 国内源码镜像加速
- 非交互式 .config 配置
- 支持本地和云编译
- 完整的工具链支持

### 已知问题
- 首次启动可能需要 2-3 分钟完成初始化
- 某些 USB 打印机可能需要手动配置驱动

### 后续计划
- [ ] 添加更多打印机品牌支持
- [ ] 优化 Web 界面用户体验
- [ ] 增加打印机状态监控功能
- [ ] 支持远程打印管理
- [ ] 添加打印统计和日志功能

---

## 使用说明

### 构建固件
```bash
# 设置构建环境
./scripts/setup-environment.sh

# 一键构建
./build.sh

# 或者手动构建
make prepare
make build
make copy-firmware
```

### 刷写固件
```bash
# TFTP 方式
./scripts/flash-firmware.sh -t firmware.bin

# Web 方式
./scripts/flash-firmware.sh -w 192.168.10.1 firmware.bin

# SSH 方式
./scripts/flash-firmware.sh -s 192.168.10.1 firmware.bin
```

### 创建发布
```bash
./scripts/make-release.sh
```

### 技术支持
- 项目基于 OpenWrt 官方源码
- 使用最新稳定版依赖
- 定期更新和安全修复
- 完整的文档和工具支持
