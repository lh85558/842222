-- LuCI CUPS 打印服务器控制器
module("luci.controller.cups", package.seeall)

function index()
    if not nixio.fs.access("/etc/config/cups") then
        return
    end
    
    local page = entry({"admin", "services", "cups"}, cbi("cups"), _("打印服务器"), 60)
    page.dependent = true
    page.acl_depends = { "luci-app-cups" }
end
