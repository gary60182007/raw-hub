local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer
local out = {}
local function test(label, fn)
    local ok, err = pcall(fn)
    out[#out+1] = string.format("%s: %s", label, ok and "OK" or tostring(err):sub(1, 90))
end

-- 1. Thread identity info
local idInfo = "unknown"
pcall(function()
    if type(getthreadidentity) == "function" then idInfo = tostring(getthreadidentity())
    elseif type(getidentity) == "function" then idInfo = "id:" .. tostring(getidentity())
    elseif type(debug) == "table" and type(debug.info) == "function" then idInfo = "debug" end
end)
out[#out+1] = "identity=" .. idInfo

-- 2. Try elevate thread identity (temporary, check if it solves capability Plugin)
local hadSetTI = type(setthreadidentity) == "function" or type(setidentity) == "function"
local origId = nil
pcall(function() origId = type(getthreadidentity) == "function" and getthreadidentity() or nil end)
if hadSetTI then
    pcall(function() local f = setthreadidentity or setidentity; f(8) end)
end
local idAfter = "?"
pcall(function() if type(getthreadidentity) == "function" then idAfter = tostring(getthreadidentity()) end end)
out[#out+1] = "hasSetTI=" .. tostring(hadSetTI) .. " afterTI=" .. idAfter

-- 3. Run probe calls under current (elevated if possible) and also reset back to low to compare
local function runBattery(tag)
    local FA = require(RS.Combat.FighterAnim)
    local Strikes = require(RS.Combat.Strikes)
    local Grapple = require(RS.Combat.Grapple)
    local CC = require(RS.Combat.CombatConfig)
    local ch = LP.Character
    local opp = workspace:FindFirstChild(LP:GetAttribute("Opponent") or "x")
    local r = ch and ch:FindFirstChild("HumanoidRootPart")
    test(tag .. "_FA.of", function() FA.of(ch) end)
    test(tag .. "_FA.ready", function() local st = FA.of(ch); if st and st.move == nil then FA.ready(st, CC.Moves.Jab, os.clock()) end end)
    test(tag .. "_FA.strike_no_self", function() if type(FA.strike) == "function" then local st = FA.of(ch); if st then pcall(function() local s = FA.strike(st, "Jab", r and r.Position or Vector3.zero, nil, os.clock()) end) end end end)
    test(tag .. "_Strikes.zoneSpot", function() Strikes.zoneSpot(ch, "Head", r and r.Position or Vector3.zero) end)
    test(tag .. "_Grapple.of", function() Grapple.of(ch) end)
    test(tag .. "_Grapple.holding", function() Grapple.holding(ch) end)
    test(tag .. "_Inst.new_Parent_PlayerGui", function() local x = Instance.new("Folder"); x.Parent = LP.PlayerGui; x:Destroy() end)
    test(tag .. "_Attr_Get", function() LP.Character:GetAttribute("FightState") end)
    test(tag .. "_Attr_Set", function() if LP.Character then LP.Character:SetAttribute("RHProbeTest", 1) end end)
end

runBattery("CUR")

-- Now explicitly set identity to 1 (low) to reproduce Plugin capability error, then to 8
if hadSetTI then
    pcall(function() local f = setthreadidentity or setidentity; f(1) end)
    runBattery("ID1")
    pcall(function() local f = setthreadidentity or setidentity; f(8) end)
end

local doHttp = (type(request) == "function" and request) or (type(http_request) == "function" and http_request)
local txt = table.concat(out, "\n")
print(txt)
pcall(function() if type(setclipboard) == "function" then setclipboard(txt) end end)
if doHttp and env_token ~= nil then end
if doHttp and type(getgenv) == "function" and getgenv().RawHubPresenceToken and getgenv().RawHubBaseUrl then
    pcall(function()
        doHttp({ Url = getgenv().RawHubBaseUrl .. "/v1/tmma_report", Method = "POST",
            Headers = {["Content-Type"]="application/json", ["Authorization"]="Bearer " .. getgenv().RawHubPresenceToken, ["x-ll-user"]=tostring(LP.UserId), ["x-ll-hwid"]="rawhub:" .. tostring(LP.UserId)},
            Body = game:GetService("HttpService"):JSONEncode({ matchId = "P_" .. tostring(LP.UserId % 100000) .. "_" .. tostring(math.floor(tick()*100)), version = "probe", stats = {}, logs = out }) })
    end)
end
return out
