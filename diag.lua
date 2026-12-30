-- RawHub TMMA One-Click Mobile Diagnostic (uploads to R2 + copies report to clipboard)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer
local env = (type(getgenv) == "function" and getgenv()) or _G

local oldGui = LP:FindFirstChild("PlayerGui") and LP.PlayerGui:FindFirstChild("RawHubDiagGui")
if oldGui then pcall(function() oldGui:Destroy() end) end

local parentGui = LP:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "RawHubDiagGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.Parent = parentGui

local frame = Instance.new("Frame")
frame.Name = "Panel"
frame.Size = UDim2.fromOffset(252, 138)
frame.Position = UDim2.new(0, 10, 0, 135)
frame.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -30, 0, 26)
title.Position = UDim2.fromOffset(10, 4)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(255, 190, 70)
title.Text = "RAW HUB DIAG"
title.Parent = frame

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(26, 24)
closeBtn.Position = UDim2.new(1, -28, 0, 3)
closeBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Text = "X"
closeBtn.TextSize = 12
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = frame
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 5)
closeBtn.MouseButton1Click:Connect(function() gui:Destroy() end)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -16, 0, 44)
status.Position = UDim2.fromOffset(8, 28)
status.BackgroundTransparency = 1
status.TextWrapped = true
status.Font = Enum.Font.Code
status.TextSize = 12
status.TextColor3 = Color3.fromRGB(225, 225, 230)
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextYAlignment = Enum.TextYAlignment.Top
status.Text = "Ready. Tap START during a fight."
status.Parent = frame

local function makeBtn(name, posX, w, color)
    local b = Instance.new("TextButton")
    b.Name = name
    b.Size = UDim2.fromOffset(w, 34)
    b.Position = UDim2.fromOffset(posX, 94)
    b.BackgroundColor3 = color
    b.TextColor3 = Color3.fromRGB(15, 15, 15)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.Text = name
    b.Parent = frame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local startBtn = makeBtn("START", 8, 88, Color3.fromRGB(242, 179, 61))
local copyBtn = makeBtn("COPY", 104, 68, Color3.fromRGB(90, 190, 255))
local tipLbl = makeBtn("NO CLOUD?", 178, 66, Color3.fromRGB(90, 100, 115))
tipLbl.Font = Enum.Font.GothamBold
tipLbl.TextSize = 10
tipLbl.Text = "HELP"
tipLbl.TextColor3 = Color3.fromRGB(235, 235, 235)

local lastReportText = ""
local lastMatchId = ""
local running = false

local function safeGet(fn, fallback)
    local ok, v = pcall(fn)
    if ok then return v end
    return fallback
end

local function shortStr(s, n)
    s = tostring(s or "")
    s = string.gsub(s, "[%c%[%]%{%}\"']", " ")
    s = string.sub(s, 1, n or 110)
    return s
end

local defPlanMap = {
    ["block_high"] = 1, ["block_low"] = 2, ["slip"] = 3, ["duck"] = 4, ["back"] = 5,
    ["none"] = 0, [""] = 0,
}

local function runDiag()
    if running then return end
    running = true
    startBtn.Text = "WAIT..."
    local ab = env.TMMAAutoBoxer
    local ti = safeGet(function() return require(LP.PlayerScripts:FindFirstChild("TouchInput")) end, nil)
    local Controls = safeGet(function() return require(game:GetService("ReplicatedStorage").Combat.Controls) end, nil)
    local samples = {}
    local p0 = nil
    local tick0 = ab and ab.TickCount or -1
    local clock0 = os.clock()

    task.spawn(function()
        for i = 1, 24 do
            if not gui.Parent then return end
            local ch = LP.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local p = root and root.Position
            if i == 1 and p then p0 = p end
            local posText = p and string.format("%.1f,%.1f,%.1f", p.X, p.Y, p.Z) or "none"
            samples[#samples + 1] = string.format(
                "S%d ms=%s st=%s hold=%s fm=%s plan=%s mv=%.1f pos=%s",
                i,
                shortStr(safeGet(function() return LP:GetAttribute("MatchState") end, ""), 10),
                shortStr(ch and ch:GetAttribute("FightState"), 8),
                tostring(ch and ch:GetAttribute("MatchHold")),
                tostring(ch and ch:GetAttribute("FightMode")),
                shortStr(ab and ab.Plan, 26),
                safeGet(function() return ab.DesiredWorldMove.Magnitude end, -1),
                posText
            )
            status.Text = string.format("Sampling... %d/24\nKeep fighting normally or let bot fight.", i)
            task.wait(0.5)
        end

        local ch = LP.Character
        local root = ch and ch:FindFirstChild("HumanoidRootPart")
        local moveDist = 0
        if p0 and root then
            local p1 = root.Position
            moveDist = math.floor((Vector3.new(p1.X, 0, p1.Z) - Vector3.new(p0.X, 0, p0.Z)).Magnitude * 10) / 10
        end
        local tickNow = ab and ab.TickCount or -1
        local ticksDone = (tick0 >= 0 and tickNow >= 0) and (tickNow - tick0) or -1

        local info = {}
        local function add(s) info[#info + 1] = shortStr(s, 118) end
        add("NAME=" .. LP.Name .. " UID=" .. tostring(LP.UserId) .. " JOB=" .. shortStr(game.JobId, 36))
        add(string.format("AB ver=%s alive=%s paused=%s plan=%s", tostring(ab and ab.Version), tostring(ab and ab.Alive), tostring(ab and ab.Paused), shortStr(ab and ab.Plan, 28)))
        add(string.format("TOUCH on=%s flicks=%s touchEn=%s kb=%s mouse=%s", tostring(ti and ti.on), tostring(ti and ti.flicks), tostring(UIS.TouchEnabled), tostring(UIS.KeyboardEnabled), tostring(UIS.MouseEnabled)))
        add(string.format("INPUT pref=%s layout=%s focusedTB=%s", tostring(UIS.PreferredInput), tostring(Controls and safeGet(function() return Controls.layout() end, "?")), tostring(safeGet(function() return UIS:GetFocusedTextBox() and UIS:GetFocusedTextBox():GetFullName() or nil end, nil))))
        add(string.format("SCRIPT flags port=%s touchKeys=%s moveFb=%s protMove=%s protSlip=%s protBlk=%s", tostring(ab and ab.PortableTouch), tostring(ab and ab.UseTouchInputKeys), tostring(ab and ab.UseMoveFallback), tostring(ab and ab.ProtocolMove), tostring(ab and ab.ProtocolSlip), tostring(ab and ab.ProtocolBlock)))
        add(string.format("TICK 12s=%d tickErr=%s lastErr=%s lastIntr=%s", ticksDone, tostring(ab and ab.TickErrorCount), shortStr(ab and ab.LastTickErr, 28), shortStr(ab and ab.LastInterrupt, 20)))
        add(string.format("MATCH idKey=%s matchClosed=%s boutPhase=%s opp=%s ctrlMode=%s", tostring(ab and ab.MatchKey ~= nil), tostring(ab and ab.MatchClosed), tostring(ab and ab.BoutPhase), shortStr(LP:GetAttribute("Opponent"), 16), tostring(ab and ab.ControlMode)))
        add(string.format("STATS att=%s hits=%s hpLoss=%s blkOk=%s slipOk=%s tmKeys=%s mvDist=%s", tostring(ab and ab.Attacks), tostring(ab and ab.Hits), tostring(ab and ab.ObservedHealthLoss), tostring(ab and ab.BlockSuccesses), tostring(ab and ab.SlipOk), tostring(ab and ab.TouchKeyPresses), tostring(ab and math.floor(ab.MoveSampleDist or 0))))
        add(string.format("CHAR pos=%s move12sDist=%.1f ph=%s pb=%s inBout=%s", root and string.format("%.1f,%.1f,%.1f", root.Position.X, root.Position.Y, root.Position.Z) or "none", moveDist, tostring(ch and ch:GetAttribute("PhysicsBody")), tostring(ch and ch:GetAttribute("PhysicsBody") ~= nil), tostring(ch and ch:GetAttribute("InBout"))))
        add(string.format("CHATTR Head=%s Body=%s Stam=%s GuardBroken=%s Rocked=%s", tostring(ch and ch:GetAttribute("Head")), tostring(ch and ch:GetAttribute("Body")), tostring(ch and ch:GetAttribute("Stamina")), tostring(ch and ch:GetAttribute("GuardBroken")), tostring(ch and ch:GetAttribute("Rocked"))))
        add(string.format("LPATTR PrepAt=%s SearchMode=%s CreatorOpen=%s EmoteWheel=%s MatchHold=%s", tostring(LP:GetAttribute("PrepAt")), tostring(LP:GetAttribute("SearchMode")), tostring(LP:GetAttribute("CreatorOpen")), tostring(LP:GetAttribute("EmoteWheel")), tostring(ch and ch:GetAttribute("MatchHold"))))
        for _, s in ipairs(samples) do add(s) end

        lastReportText = table.concat(info, "\n")
        status.Text = "Saving & uploading..."
        pcall(function() if type(writefile) == "function" then writefile("RawHub_Diag.txt", lastReportText) end end)
        pcall(function() if type(setclipboard) == "function" then setclipboard(lastReportText) end end)

        -- Upload via existing tmma_report endpoint (logs carry the text lines, all within 120 chars)
        local sentOk = false
        local sentMsg = ""
        local rhToken = safeGet(function() return env.RawHubPresenceToken end, nil)
        local rhBase = safeGet(function() return env.RawHubBaseUrl end, nil)
        local doHttp = (type(request) == "function" and request) or (type(http_request) == "function" and http_request)
        if type(rhToken) == "string" and #rhToken > 20 and type(rhBase) == "string" and doHttp then
            local randSuffix = string.format("%08x", math.floor(os.clock() * 1000) % 4294967295)
            local mid = "D_" .. tostring(LP.UserId % 100000) .. "_" .. randSuffix
            local payload = {
                matchId = mid,
                version = tostring(ab and ab.Version or "diag"),
                opponent = tostring(LP:GetAttribute("Opponent") or "diag"),
                durationSec = 12,
                stats = { mvDist = moveDist, tickErr = tonumber(ab and ab.TickErrorCount or 0) or 0, gText = 0 },
                logs = info,
            }
            local body = HttpService:JSONEncode(payload)
            local okR, res = pcall(doHttp, {
                Url = rhBase .. "/v1/tmma_report",
                Method = "POST",
                Headers = {
                    ["Content-Type"] = "application/json",
                    ["Authorization"] = "Bearer " .. rhToken,
                    ["x-ll-user"] = tostring(LP.UserId),
                    ["x-ll-hwid"] = "rawhub:" .. tostring(LP.UserId) .. ":" .. tostring(game.GameId or "0"),
                },
                Body = body,
            })
            local code = safeGet(function() return res.StatusCode end, 0)
            local resBody = safeGet(function() return res.Body end, "")
            sentOk = okR and code == 200
            sentMsg = tostring(code) .. " " .. shortStr(resBody, 60)
            if sentOk then
                lastMatchId = mid
            end
        else
            sentMsg = "No cloud token yet (run RawHub loader once or fight in TMMA)"
        end

        if sentOk then
            status.Text = "SENT! ID: " .. lastMatchId .. "\nAlso copied to clipboard."
        else
            status.Text = "NOT SENT (" .. shortStr(sentMsg, 40) .. ")\nTap COPY and paste to dev."
        end
        startBtn.Text = "START"
        running = false
    end)
end

startBtn.Activated:Connect(runDiag)
copyBtn.Activated:Connect(function()
    pcall(function() if type(setclipboard) == "function" and #lastReportText > 0 then setclipboard(lastReportText) end end)
    status.Text = (#lastReportText > 0 and "Copied " .. tostring(#lastReportText) .. " chars!\nPaste to dev in Discord/chat." or "Run START first.")
end)
tipLbl.Activated:Connect(function()
    status.Text = "1) Inject this while in a match.\n2) Tap START (waits 12s).\n3) Auto-sends to dev cloud!\nIf NOT SENT, tap COPY and paste text."
end)
env.RawHubDiagRun = runDiag
print("[RawHubDiag] Ready - tap START")
