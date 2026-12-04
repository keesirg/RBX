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

local function sendDescription()
    if not _G.Horst_SetDescription then
        return
    end

    local level = levelStat.Value
    local currency = currencyStat.Value
    local equippedRod = getEquippedRod()
    local rodsObtained = getRodsObtainedCount()

    local json_strings = {
        Level = level,
        Currency = currency,
        RodsObtained = rodsObtained,
        EquippedRod = equippedRod,
    }
    local EncodeJson = HttpService:JSONEncode(json_strings)

    local prefix = (level >= 1000 and rodsObtained >= 43) and "✅ " or ""
    local messages = string.format(
        "%s⭐ Level: %s , 💰 C$: %s , 🎣 Rods: %d , ⚔️ Equipped: %s",
        prefix,
        tostring(level),
        formatNumber(currency),
        rodsObtained,
        equippedRod
    )

    _G.Horst_SetDescription(messages, EncodeJson)
end

-- Loop every 1 minute (60 seconds)
task.spawn(function()
    while not _G.Horst_SetDescription do
        task.wait(1)
    end

    while true do
        pcall(sendDescription)
        task.wait(60)
    end
end)
