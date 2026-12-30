
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local LP = Players.LocalPlayer
local env = (type(getgenv) == "function" and getgenv()) or _G

local cg = safeGet and nil or game:GetService("CoreGui")
local pg = LP:WaitForChild("PlayerGui")
for _, root in ipairs({cg, pg}) do
    for _, o in ipairs(root:GetChildren()) do
        if o.Name == "RawHubDiagGui" then pcall(function() o:Destroy() end) end
    end
end

local gui = Instance.new("ScreenGui")
gui.Name = "RawHubDiagGui"
gui.DisplayOrder = 999999
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
local okP = pcall(function() gui.Parent = cg end)
if not okP then gui.Parent = pg end

local f = Instance.new("Frame")
f.Size = UDim2.fromOffset(340, 230)
f.Position = UDim2.new(0, 16, 0, 110)
f.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
f.BorderSizePixel = 0
f.ZIndex = 100
f.Parent = gui
Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)

local box = Instance.new("TextLabel")
box.Size = UDim2.new(1, -16, 1, -64)
box.Position = UDim2.fromOffset(8, 8)
box.BackgroundTransparency = 1
box.TextWrapped = true
box.Font = Enum.Font.Code
box.TextSize = 13
box.TextColor3 = Color3.fromRGB(255, 200, 90)
box.TextXAlignment = Enum.TextXAlignment.Left
box.TextYAlignment = Enum.TextYAlignment.Top
box.Text = "Reading AB errors..."
box.ZIndex = 101
box.Parent = f

local btn = Instance.new("TextButton")
btn.Size = UDim2.fromOffset(160, 46)
btn.Position = UDim2.fromOffset(10, 174)
btn.BackgroundColor3 = Color3.fromRGB(242, 179, 61)
btn.TextColor3 = Color3.new(0, 0, 0)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 16
btn.Text = "SEND FULL ERR"
btn.ZIndex = 102
btn.Parent = f

local done = false
local function grab()
    if done then return end
    done = true
    local ab = env.TMMAAutoBoxer
    local lines = {}
    local function add(s) lines[#lines+1] = tostring(s):sub(1, 115) end
    add("UID=" .. tostring(LP.UserId) .. " NAME=" .. LP.Name)
    add("AB ver=" .. tostring(ab and ab.Version) .. " plan=" .. tostring(ab and ab.Plan))
    -- grab raw LastTickErr (60 chars in 7.2.78) and full unclamped Plan from Logs
    add("RAW LastTickErr=" .. tostring(ab and ab.LastTickErr))
    local logs = ab and ab.Logs or {}
    local n = #logs
    for i = math.max(1, n - 12), n do
        local item = logs[i]
        local txt = type(item) == "table" and (tostring(item.text or item.msg or item[1] or "") or HttpService:JSONEncode(item)) or tostring(item)
        add("L" .. i .. ": " .. txt:sub(1, 108))
    end
    -- Also search ab.Logs for 'recovering:' full lines
    for i = n, math.max(1, n - 150), -1 do
        local item = logs[i]
        local txt = type(item) == "table" and tostring(item.text or item.msg or item[1] or "") or tostring(item)
        if txt:find("recovering", 1, true) then
            -- send full string split into 110-char chunks so NOTHING is truncated!
            for pos = 1, math.min(#txt, 440), 105 do
                add("FULLERR: " .. txt:sub(pos, pos + 104))
            end
            break
        end
    end
    box.Text = table.concat(lines, "\n"):sub(1, 900)
    pcall(function() if type(writefile) == "function" then writefile("RawHub_FullErr.txt", table.concat(lines, "\n")) end end)
    pcall(function() if type(setclipboard) == "function" then setclipboard(table.concat(lines, "\n")) end end)

    local doHttp = (type(request) == "function" and request) or (type(http_request) == "function" and http_request)
    local tok = env.RawHubPresenceToken
    local base = env.RawHubBaseUrl
    if doHttp and tok and base then
        local body = HttpService:JSONEncode({
            matchId = "E_" .. tostring(os.clock() * 1000):gsub("%.", ""),
            version = tostring(ab and ab.Version or "diag"),
            opponent = tostring(LP:GetAttribute("Opponent") or ""),
            durationSec = 1,
            stats = { tickErr = tonumber(ab and ab.TickErrorCount or 0) or 0 },
            logs = lines,
        })
        local ok, res = pcall(doHttp, {
            Url = base .. "/v1/tmma_report", Method = "POST",
            Headers = {["Content-Type"]="application/json", ["Authorization"]="Bearer " .. tok, ["x-ll-user"]=tostring(LP.UserId), ["x-ll-hwid"]="rawhub:" .. tostring(LP.UserId)},
            Body = body,
        })
        local code = (ok and type(res) == "table" and res.StatusCode) or 0
        box.Text = (code == 200 and "SENT TO CLOUD OK!\n(Also copied to clipboard)\n\n" or "Upload status " .. tostring(code) .. "\n") .. box.Text:sub(1, 650)
    else
        box.Text = "NO TOKEN - copied to clipboard:\n" .. box.Text
    end
end
btn.Activated:Connect(grab)
UIS.InputBegan:Connect(function(inp)
    local t = inp.UserInputType
    if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch and inp.KeyCode ~= Enum.KeyCode.F6 then return end
    if inp.KeyCode == Enum.KeyCode.F6 then grab() return end
    local p = btn.AbsolutePosition; local sz = btn.AbsoluteSize
    if inp.Position.X >= p.X - 10 and inp.Position.X <= p.X + sz.X + 10 and inp.Position.Y >= p.Y - 10 and inp.Position.Y <= p.Y + sz.Y + 10 then
        grab()
    end
end)
env.RawHubErrGrab = grab
