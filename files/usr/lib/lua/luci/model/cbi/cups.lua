-- LuCI CUPS 配置模型
local fs = require "nixio.fs"
local sys = require "luci.sys"
local uci = require "luci.model.uci".cursor()

m = Map("cups", translate("打印服务器配置"), translate("配置 CUPS 打印服务器设置"))

s = m:section(TypedSection, "cups", translate("基本设置"))
s.addremove = false
s.anonymous = true

-- 启用/禁用 CUPS
enable = s:option(Flag, "enabled", translate("启用打印服务器"))
enable.rmempty = false

-- 监听端口
port = s:option(Value, "port", translate("监听端口"))
port.datatype = "port"
port.default = "631"
port.rmempty = false

-- 访问控制
access = s:option(Flag, "remote_access", translate("允许远程访问"))
access.default = false
access.rmempty = false

s2 = m:section(TypedSection, "printer", translate("打印机管理"))
s2.addremove = true
s2.anonymous = false
s2.template = "cbi/tblsection"

-- 打印机名称
name = s2:option(Value, "name", translate("打印机名称"))
name.rmempty = false

-- 设备 URI
device = s2:option(Value, "device", translate("设备地址"))
device.placeholder = "usb://HP/LaserJet%201020"
device.rmempty = false

-- 驱动程序
driver = s2:option(Value, "driver", translate("驱动程序"))
driver.placeholder = "drv:///hpijs.drv/hp-laserjet_1020.ppd"
driver.rmempty = false

-- 状态
status = s2:option(DummyValue, "status", translate("状态"))
status.cfgvalue = function(self, section)
    local printer_name = name:cfgvalue(section)
    if printer_name then
        local result = sys.exec("lpstat -p " .. printer_name .. " 2>/dev/null")
        if result:match("enabled") then
            return translate("<span style='color:green'>就绪</span>")
        elseif result:match("disabled") then
            return translate("<span style='color:red'>已禁用</span>")
        else
            return translate("<span style='color:gray'>未连接</span>")
        end
    end
    return translate("未知")
end

-- 操作按钮
op = s2:option(DummyValue, "op", translate("操作"))
op.cfgvalue = function(self, section)
    local printer_name = name:cfgvalue(section)
    if printer_name then
        return "<input type='button' value='" .. translate("测试打印") .. "' onclick='window.open(\"/cgi-bin/luci/admin/services/cups/test?printer=" .. printer_name .. "\", \"_self\")' />"
    end
    return ""
end

-- 打印机状态信息
s3 = m:section(TypedSection, "info", translate("系统信息"))
s3.addremove = false
s3.anonymous = true

-- CUPS 服务状态
cups_status = s3:option(DummyValue, "cups_status", translate("CUPS 服务"))
cups_status.cfgvalue = function(self, section)
    local running = sys.call("pgrep cupsd >/dev/null") == 0
    if running then
        return translate("<span style='color:green'>运行中</span>")
    else
        return translate("<span style='color:red'>已停止</span>")
    end
end

-- 已连接打印机数量
printer_count = s3:option(DummyValue, "printer_count", translate("已连接打印机"))
printer_count.cfgvalue = function(self, section)
    local count = sys.exec("lpstat -p 2>/dev/null | grep -c 'printer'")
    return count .. " " .. translate("台")
end

-- 打印任务统计
job_count = s3:option(DummyValue, "job_count", translate("待处理任务"))
job_count.cfgvalue = function(self, section)
    local count = sys.exec("lpstat -o 2>/dev/null | wc -l")
    return count .. " " .. translate("个")
end

return m
