-- RawHub TMMA One-Click Mobile Diagnostic v2 (CoreGui + hit-test InputBegan + Activated + Modal)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local LP = Players.LocalPlayer
local env = (type(getgenv) == "function" and getgenv()) or _G

local function getParentGui()
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok and cg then
        local ok2 = pcall(function()
            local sg = Instance.new("ScreenGui")
            sg.Name = "RawHubDiagGui"
            sg.Parent = cg
            local old = cg:FindFirstChild("RawHubDiagGui", true)
            for _, o in ipairs(cg:GetChildren()) do
                if o.Name == "RawHubDiagGui" and o ~= sg then pcall(function() o:Destroy() end) end
            end
            return sg
        end)
        if ok2 then
            local sg = cg:FindFirstChild("RawHubDiagGui")
            if sg and sg.Parent == cg then return sg end
        end
    end
    local pg = LP:WaitForChild("PlayerGui")
    for _, o in ipairs(pg:GetChildren()) do
        if o.Name == "RawHubDiagGui" then pcall(function() o:Destroy() end) end
    end
    local sg = Instance.new("ScreenGui")
    sg.Name = "RawHubDiagGui"
    sg.Parent = pg
    return sg
end

local gui = getParentGui()
pcall(function()
    for _, o in ipairs(LP.PlayerGui:GetChildren()) do
        if o ~= gui and o.Name == "RawHubDiagGui" then o:Destroy() end
    end
end)

local old = gui:FindFirstChild("RawHubDiagPanel")
if old then old:Destroy() end

local frame = Instance.new("Frame")
frame.Name = "RawHubDiagPanel"
frame.Size = UDim2.fromOffset(264, 146)
frame.Position = UDim2.new(0, 12, 0, 150)
frame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
frame.BorderSizePixel = 0
frame.Active = true
frame.ZIndex = 50
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(34, 30)
closeBtn.Position = UDim2.new(1, -38, 0, 4)
closeBtn.BackgroundColor3 = Color3.fromRGB(60, 45, 45)
closeBtn.TextColor3 = Color3.new(1, 1, 1)
closeBtn.Text = "X"
closeBtn.TextSize = 14
closeBtn.Font = Enum.Font.GothamBold
closeBtn.ZIndex = 55
closeBtn.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -46, 0, 28)
title.Position = UDim2.fromOffset(10, 4)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(255, 190, 70)
title.Text = "RAW HUB DIAG"
title.ZIndex = 52
title.Parent = frame

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -16, 0, 52)
status.Position = UDim2.fromOffset(8, 30)
status.BackgroundTransparency = 1
status.TextWrapped = true
status.Font = Enum.Font.Code
status.TextSize = 12
status.TextColor3 = Color3.fromRGB(230, 230, 235)
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextYAlignment = Enum.TextYAlignment.Top
status.Text = "Tap START now (works even with Esc menu)."
status.ZIndex = 52
status.Parent = frame

local function makeBtn(name, posX, w, color)
    local b = Instance.new("TextButton")
    b.Name = name
    b.Size = UDim2.fromOffset(w, 44)
    b.Position = UDim2.fromOffset(posX, 92)
    b.BackgroundColor3 = color
    b.TextColor3 = Color3.fromRGB(15, 15, 15)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 14
    b.Text = name
    b.ZIndex = 54
    b.AutoButtonColor = false
    b.Parent = frame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local startBtn = makeBtn("START", 8, 90, Color3.fromRGB(242, 179, 61))
local copyBtn = makeBtn("COPY", 106, 74, Color3.fromRGB(90, 190, 255))
local helpBtn = makeBtn("HELP", 188, 68, Color3.fromRGB(95, 105, 120))
helpBtn.TextColor3 = Color3.fromRGB(240, 240, 240)

local lastReportText = ""
local lastMatchId = ""
local running = false

-- Allow drag on title bar, never let a tap on buttons get swallowed
local function safeGet(fn, fallback)
    local ok, v = pcall(fn)
    if ok then return v end
    return fallback
end
local function shortStr(s, n)
    s = tostring(s or "")
    s = string.gsub(s, "[%c%[%]%{%}\"']", " ")
    return string.sub(s, 1, n or 112)
end

local runDiag, doCopy

runDiag = function()
    if running then return end
    running = true
    startBtn.Text = "WAIT"
    startBtn.BackgroundColor3 = Color3.fromRGB(150, 120, 40)
    local ab = env.TMMAAutoBoxer
    local ti = safeGet(function() return require(LP.PlayerScripts:FindFirstChild("TouchInput")) end, nil)
    local Controls = safeGet(function() return require(game:GetService("ReplicatedStorage").Combat.Controls) end, nil)
    local samples = {}
    local p0 = nil
    local tick0 = ab and ab.TickCount or -1

    task.spawn(function()
        for i = 1, 24 do
            if not frame.Parent then running = false return end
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
                shortStr(ab and ab.Plan, 24),
                safeGet(function() return ab.DesiredWorldMove.Magnitude end, -1),
                posText
            )
            status.Text = string.format("Sampling %d/24... you can open Esc or fight.", i)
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
        add(string.format("CHAR pos=%s move12sDist=%.1f pb=%s inBout=%s", root and string.format("%.1f,%.1f,%.1f", root.Position.X, root.Position.Y, root.Position.Z) or "none", moveDist, tostring(ch and ch:GetAttribute("PhysicsBody") ~= nil), tostring(ch and ch:GetAttribute("InBout"))))
        add(string.format("CHATTR Head=%s Body=%s Stam=%s GB=%s Rocked=%s", tostring(ch and ch:GetAttribute("Head")), tostring(ch and ch:GetAttribute("Body")), tostring(ch and ch:GetAttribute("Stamina")), tostring(ch and ch:GetAttribute("GuardBroken")), tostring(ch and ch:GetAttribute("Rocked"))))
        add(string.format("LPATTR PrepAt=%s SearchMode=%s CreatorOpen=%s EmoteWheel=%s Hold=%s", tostring(LP:GetAttribute("PrepAt")), tostring(LP:GetAttribute("SearchMode")), tostring(LP:GetAttribute("CreatorOpen")), tostring(LP:GetAttribute("EmoteWheel")), tostring(ch and ch:GetAttribute("MatchHold"))))
        for _, s in ipairs(samples) do add(s) end

        lastReportText = table.concat(info, "\n")
        status.Text = "Saving & uploading..."
        pcall(function() if type(writefile) == "function" then writefile("RawHub_Diag.txt", lastReportText) end end)
        pcall(function() if type(setclipboard) == "function" then setclipboard(lastReportText) end end)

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
            sentOk = okR and code == 200
            if sentOk then lastMatchId = mid end
            sentMsg = tostring(code)
        else
            sentMsg = "No token (run loader once)"
        end

        if sentOk then
            status.Text = "SENT! ID:\n" .. lastMatchId .. "\n(Copied too)"
        else
            status.Text = "NOT SENT: " .. shortStr(sentMsg, 22) .. "\nTap COPY & paste to dev."
        end
        startBtn.Text = "START"
        startBtn.BackgroundColor3 = Color3.fromRGB(242, 179, 61)
        running = false
    end)
end

doCopy = function()
    if #lastReportText > 0 then
        pcall(function() if type(setclipboard) == "function" then setclipboard(lastReportText) end end)
        status.Text = "COPIED! (" .. tostring(#lastReportText) .. " chars)\nPaste to dev."
    else
        status.Text = "Nothing yet. Tap START first."
    end
end

closeBtn.Activated:Connect(function() gui:Destroy() end)
startBtn.Activated:Connect(runDiag)
copyBtn.Activated:Connect(doCopy)
helpBtn.Activated:Connect(function()
    status.Text = "Tap START -> wait 12s -> if SENT tell dev. Or press F6 key."
end)

-- Universal absolute hit-test listener (works even when Esc menu is open or touch controller steals InputBegan)
local conns = {}
table.insert(conns, UIS.InputBegan:Connect(function(input, _)
    local t = input.UserInputType
    if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
    if not frame.Parent then return end
    local pos = input.Position
    local function inside(btn)
        local p = btn.AbsolutePosition
        local s = btn.AbsoluteSize
        -- generous 8px padding around buttons so fat fingers / scaled displays still hit
        return pos.X >= p.X - 8 and pos.X <= p.X + s.X + 8 and pos.Y >= p.Y - 8 and pos.Y <= p.Y + s.Y + 8
    end
    if inside(startBtn) then
        task.spawn(runDiag)
    elseif inside(copyBtn) then
        task.spawn(doCopy)
    elseif inside(helpBtn) then
        status.Text = "Tap START -> wait 12s -> SENT? tell dev."
    elseif inside(closeBtn) then
        pcall(function() gui:Destroy() end)
    end
end))

-- Also support hotkeys: F6 = START, F7 (if not used) skip, F5 = COPY (in case keyboard works on emulator)
table.insert(conns, UIS.InputBegan:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.F6 then task.spawn(runDiag)
    elseif input.KeyCode == Enum.KeyCode.F5 then doCopy() end
end))

-- Make it rock-solid modal so underlying game touch buttons do not eat touches inside panel bounds
local modal = Instance.new("TextButton")
modal.Size = UDim2.fromOffset(1, 1)
modal.Position = UDim2.fromOffset(0, 0)
modal.BackgroundTransparency = 1
modal.Text = ""
modal.Modal = false
modal.ZIndex = 45
modal.Parent = frame

env.RawHubDiagRun = runDiag
print("[RawHubDiag] v2 loaded - tap START or press F6")
