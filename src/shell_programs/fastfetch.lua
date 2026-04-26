local hardware = iDarBoot and iDarBoot.getHardware() or {}
local user = "user"
local host = hardware.computer_label or ("computer-" .. (hardware.computer_id or os.getComputerID()))

local os_name = _OS.name
local kernel = _OS.Kernel.name .. " " .. _OS.Kernel.ver
local shell_ver = _OS.Shell.name .. " " .. _OS.Shell.ver

local uptime_sec = math.floor(os.clock())
local uptime_str = ""
if uptime_sec > 3600 then
    uptime_str = math.floor(uptime_sec/3600) .. "h " .. math.floor((uptime_sec%3600)/60) .. "m"
elseif uptime_sec > 60 then
    uptime_str = math.floor(uptime_sec/60) .. "m " .. (uptime_sec%60) .. "s"
else
    uptime_str = uptime_sec .. "s"
end

local w, h = term.getSize()
local res = w .. "x" .. h
local arch = term.isColor() and "Advanced (Color)" or "Standard (Mono)"

local periphs = peripheral.getNames()
local periph_count = #periphs

local disk_cap = sys.get_capacity("/")
local disk_free = sys.get_free_space("/")
local disk_used = disk_cap - disk_free
local disk_str = math.floor(disk_used/1024) .. " KB / " .. math.floor(disk_cap/1024) .. " KB"

local mac = iDarBoot and iDarBoot.getMac() or "00:00:00:00:00:00"

local logo = {
    "       /\\       ",
    "      /  \\      ",
    "     / /\\ \\     ",
    "    /_/  \\_\\    ",
    "      \\  /      ",
    "       \\/       ",
}

local info = {
    { label = user .. "@" .. host, is_title = true },
    { label = "----------------" },
    { label = "OS", value = os_name },
    { label = "Kernel", value = kernel },
    { label = "Uptime", value = uptime_str },
    { label = "Packages", value = #_OS.Packages .. " (pacman)" },
    { label = "Shell", value = shell_ver },
    { label = "Resolution", value = res },
    { label = "Display", value = arch },
    { label = "Peripherals", value = tostring(periph_count) },
    { label = "Disk", value = disk_str },
    { label = "MAC", value = mac }
}

sys.write(1, "\n")
local lines = math.max(#logo, #info)

for i = 1, lines do
    if logo[i] then
        term.setTextColor(colors.cyan)
        sys.write(1, logo[i])
    else
        sys.write(1, string.rep(" ", 16))
    end

    if info[i] then
        if info[i].is_title then
            term.setTextColor(colors.yellow)
            sys.write(1, info[i].label .. "\n")
        elseif not info[i].value then
            term.setTextColor(colors.white)
            sys.write(1, info[i].label .. "\n")
        else
            term.setTextColor(colors.cyan)
            sys.write(1, info[i].label .. ": ")

            term.setTextColor(colors.white)
            sys.write(1, info[i].value .. "\n")
        end
    else
        sys.write(1, "\n")
    end
end

term.setTextColor(colors.white)
sys.write(1, "\n")