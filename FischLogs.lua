if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local plr = Players.LocalPlayer
while not plr do
    task.wait(0.5)
    plr = Players.LocalPlayer
end

local leaderstats = plr:WaitForChild("leaderstats")
local levelStat = leaderstats:WaitForChild("Level")
local currencyStat = leaderstats:WaitForChild("C$")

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
    local playerstats = ReplicatedStorage:FindFirstChild("playerstats")
    local plrStats = playerstats and playerstats:FindFirstChild(plr.Name)
    if plrStats and plrStats:FindFirstChild("Rods") then
        return #plrStats.Rods:GetChildren()
    end

    if getgc then
        for _, v in ipairs(getgc(true)) do
            if type(v) == "table" then
                local rods = rawget(v, "rods") or rawget(v, "Rods")
                if type(rods) == "table" and (rawget(v, "level") ~= nil or rawget(v, "coins") ~= nil or rawget(v, "xp") ~= nil) then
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

    local messages = string.format(
        "🎣 Level: %s , 💰 C$: %s , 🪄 Rods: %d , ⚔️ Equipped: %s",
        tostring(level),
        tostring(currency),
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
