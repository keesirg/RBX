if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local plr = Players.LocalPlayer
while not plr do
    task.wait(0.5)
    plr = Players.LocalPlayer
end

local leaderstats = plr:WaitForChild("leaderstats")
local levelStat = leaderstats:WaitForChild("Level")
local currencyStat = leaderstats:WaitForChild("C$")

local cacheFile = string.format("fisch_stats_%d.json", plr.UserId)

local function loadCache()
    if not (isfile and readfile) then
        return {}
    end
    local ok, exists = pcall(isfile, cacheFile)
    if not ok or not exists then
        return {}
    end
    local readOk, content = pcall(readfile, cacheFile)
    if not readOk or type(content) ~= "string" or content == "" then
        return {}
    end
    local decodeOk, data = pcall(HttpService.JSONDecode, HttpService, content)
    if decodeOk and type(data) == "table" then
        return data
    end
    return {}
end

local function saveCache(data)
    if not writefile then
        return
    end
    local encodeOk, encoded = pcall(HttpService.JSONEncode, HttpService, data)
    if encodeOk then
        pcall(writefile, cacheFile, encoded)
    end
end

local function formatNumber(n)
    local suffixes = { "", "k", "m", "b", "t", "q" }
    local i = 1
    while n >= 1000 and i < #suffixes do
        n = n / 1000
        i = i + 1
    end
    if i == 1 then
        return tostring(math.floor(n))
    end
    local formatted = string.format("%.2f", n):gsub("%.?0+$", "")
    return formatted .. suffixes[i]
end

local function getEquippedRod()
    local containers = { plr.Character, plr.Backpack }
    for _, container in ipairs(containers) do
        if container then
            for _, tool in ipairs(container:GetChildren()) do
                if tool:IsA("Tool") and tool.Name:lower():find("rod") then
                    return tool.Name
                end
            end
        end
    end
    return "None"
end

local function getRodsObtainedCount()
    if getgc then
        for _, v in ipairs(getgc(true)) do
            if type(v) == "table" then
                local rods = rawget(v, "Rods")
                if type(rods) == "table" and (rawget(v, "RemovedRodData") ~= nil or rawget(v, "CrabCages") ~= nil) then
                    local count = 0
                    for _ in pairs(rods) do
                        count = count + 1
                    end
                    return count
                end
            end
        end
    end

    return 0
end

local function getSpecialRods()
    local targets = { "Halibut Harpoon", "Black Fairy" }
    local found = {}

    if getgc then
        for _, v in ipairs(getgc(true)) do
            if type(v) == "table" then
                local rods = rawget(v, "Rods")
                if type(rods) == "table" and (rawget(v, "RemovedRodData") ~= nil or rawget(v, "CrabCages") ~= nil) then
                    for _, rodName in ipairs(targets) do
                        local entry = rawget(rods, rodName)
                        if entry ~= nil and (type(entry) ~= "table" or entry.enchant ~= "Restricted") then
                            table.insert(found, rodName)
                        end
                    end
                    break
                end
            end
        end
    end

    return found
end

local cachedStats = loadCache()
local lastStats = nil
local lastChangedTime = os.time()

local function sendDescription()
    if not _G.Masterp_Description then
        return
    end

    local level = levelStat.Value
    local currency = currencyStat.Value
    local equippedRod = getEquippedRod()
    local rodsObtained = getRodsObtainedCount()
    local specialRods = getSpecialRods()

    -- Fall back to cached values if stats failed to load
    if level == 0 and cachedStats.Level and cachedStats.Level > 0 then
        level = cachedStats.Level
    end
    if currency == 0 and cachedStats.Currency and cachedStats.Currency > 0 then
        currency = cachedStats.Currency
    end
    if rodsObtained == 0 and cachedStats.RodsObtained and cachedStats.RodsObtained > 0 then
        rodsObtained = cachedStats.RodsObtained
    end
    if equippedRod == "None" and cachedStats.EquippedRod and cachedStats.EquippedRod ~= "None" then
        equippedRod = cachedStats.EquippedRod
    end
    if #specialRods == 0 and type(cachedStats.SpecialRods) == "table" and #cachedStats.SpecialRods > 0 then
        specialRods = cachedStats.SpecialRods
    end

    -- Update cache with any valid stats
    local updated = false
    if level > 0 and level ~= cachedStats.Level then
        cachedStats.Level = level
        updated = true
    end
    if currency > 0 and currency ~= cachedStats.Currency then
        cachedStats.Currency = currency
        updated = true
    end
    if rodsObtained > 0 and rodsObtained ~= cachedStats.RodsObtained then
        cachedStats.RodsObtained = rodsObtained
        updated = true
    end
    if equippedRod ~= "None" and equippedRod ~= cachedStats.EquippedRod then
        cachedStats.EquippedRod = equippedRod
        updated = true
    end
    if #specialRods > 0 then
        local cachedSpecial = type(cachedStats.SpecialRods) == "table" and table.concat(cachedStats.SpecialRods, ", ") or ""
        if table.concat(specialRods, ", ") ~= cachedSpecial then
            cachedStats.SpecialRods = specialRods
            updated = true
        end
    end
    if updated then
        saveCache(cachedStats)
    end

    -- Track whether any stat changed since the last tick
    if not lastStats
        or lastStats.Level ~= level
        or lastStats.Currency ~= currency
        or lastStats.RodsObtained ~= rodsObtained
        or lastStats.EquippedRod ~= equippedRod
    then
        lastStats = {
            Level = level,
            Currency = currency,
            RodsObtained = rodsObtained,
            EquippedRod = equippedRod,
        }
        lastChangedTime = os.time()
    end

    local isStalled = (os.time() - lastChangedTime) > 300 
    local failPrefix = isStalled and "❌ " or ""
    local checkPrefix = (level >= 1000 and rodsObtained >= 43) and "✅ " or ""
    local prefix = failPrefix .. checkPrefix

    local payload = {
        __order = { "Level", "Currency", "RodsObtained", "EquippedRod" },

        ["Level"] = level,
        ["Currency"] = currency,
        ["RodsObtained"] = rodsObtained,
        ["EquippedRod"] = equippedRod,
    }

    local message = string.format(
        "%s⭐ Level: %s , 💰 C$: %s , 🎣 Rods: %d , ⚔️ Equipped: %s",
        prefix,
        tostring(level),
        formatNumber(currency),
        rodsObtained,
        equippedRod
    )

    if #specialRods > 0 then
        message = message .. " , 🌟 Has: " .. table.concat(specialRods, ", ")
    end

    _G.Masterp_Description(message, payload)
end

task.spawn(function()
    while not _G.Masterp_Description do
        task.wait(1)
    end

    while true do
        pcall(sendDescription)
        task.wait(25)
    end
end)
