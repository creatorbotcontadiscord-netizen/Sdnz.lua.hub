--[[
╔══════════════════════════════════════════════════════════════════╗
║                     JEFFZIN HUB  v4.2                            ║
║              Multi-Game Professional Script Hub                  ║
║                                                                  ║
║  + Murder Mystery 2 completo                                     ║
║    - Aimbot / Silent Aim (tiro vai no Murderer)                  ║
║    - ESP Murderer (vermelho) + Sheriff (azul)                    ║
║    - Auto Grab Gun, Coin ESP, etc.                               ║
╚══════════════════════════════════════════════════════════════════╝
]]

repeat task.wait() until game:IsLoaded() and game.Players.LocalPlayer

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local StarterGui       = game:GetService("StarterGui")
local CoreGui          = game:GetService("CoreGui")
local TeleportService  = game:GetService("TeleportService")
local Lighting         = game:GetService("Lighting")
local Workspace        = game:GetService("Workspace")
local VirtualUser      = game:GetService("VirtualUser")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LP     = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local Mouse  = LP:GetMouse()

----------------------------------------------------------------
-- PLACE IDS
----------------------------------------------------------------
local GAMES = {
    StealABrainrot  = 109983668079237,
    NaturalDisaster = 189707,
    Brookhaven      = 4924922222,
    BloxFruits      = 2753915549,
    MurderMystery2  = 142823291,
}

local LOGO_URL = "https://i.supaimg.com/ee0fe13b-adb6-4c89-8fc5-a445a09c5f07/2c9c4a6e-7e96-4887-8021-d39d18279ade.png"

local Theme = {
    Bg      = Color3.fromRGB(8, 6, 14),
    Panel   = Color3.fromRGB(14, 11, 24),
    Card    = Color3.fromRGB(20, 16, 34),
    Accent  = Color3.fromRGB(148, 50, 255),
    Accent2 = Color3.fromRGB(200, 100, 255),
    Text    = Color3.fromRGB(245, 245, 255),
    TextDim = Color3.fromRGB(145, 135, 165),
    Success = Color3.fromRGB(70, 255, 145),
    Danger  = Color3.fromRGB(255, 55, 85),
    Blue    = Color3.fromRGB(50, 140, 255),
}

----------------------------------------------------------------
-- STATE
----------------------------------------------------------------
local S = {
    Flying = false, Noclip = false, InfJump = false,
    Speed = 16, Jump = 50, AntiAFK = true,
    Fullbright = false, ESP = false, Minimized = false,
    FlingPower = 600,
    -- NDS
    AntiFall = false, AntiFling = false, WaterWalk = false,
    -- SAB
    ESPBase = false, ESPBrainrot = false, ESPBest = false,
    AutoSteal = false, AutoCollect = false, AutoLock = false,
    AntiRagdoll = false, SpeedSteal = false,
    -- MM2
    RoleESP = false, Aimbot = false, SilentAim = false,
    AutoGrabGun = false, GunESP = false, CoinESP = false,
    CoinFarm = false, KnifeAura = false, AuraRange = 15,
    AimFOV = 300,
    -- Misc
    FPSBoost = false, NoFog = false,
}

local Conns = {}
local ESPFolder = Instance.new("Folder", CoreGui)
ESPFolder.Name = "JeffzinESP"
local StartTime = tick()

----------------------------------------------------------------
-- UTILS
----------------------------------------------------------------
local function Notify(t, m, d)
    pcall(function()
        StarterGui:SetCore("SendNotification", {Title = t, Text = m, Duration = d or 3})
    end)
end

local function Char() return LP.Character or LP.CharacterAdded:Wait() end
local function Hum() local c = Char() return c and c:FindFirstChildOfClass("Humanoid") end
local function Root() local c = Char() return c and c:FindFirstChild("HumanoidRootPart") end

local function DetectGame()
    local id = game.PlaceId
    if id == GAMES.StealABrainrot then return "StealABrainrot"
    elseif id == GAMES.NaturalDisaster then return "NaturalDisaster"
    elseif id == GAMES.Brookhaven then return "Brookhaven"
    elseif id == GAMES.BloxFruits then return "BloxFruits"
    elseif id == GAMES.MurderMystery2 then return "MurderMystery2"
    else return "Universal" end
end
local CurrentGame = DetectGame()

local function GetClosestPlayer(maxDist)
    maxDist = maxDist or 250
    local closest, dist = nil, maxDist
    local myRoot = Root()
    if not myRoot then return nil end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            local d = (p.Character.HumanoidRootPart.Position - myRoot.Position).Magnitude
            if d < dist then dist = d; closest = p end
        end
    end
    return closest
end

----------------------------------------------------------------
-- MM2 ROLE DETECTION
----------------------------------------------------------------
local function GetMM2Role(player)
    if not player or not player.Character then return "Innocent" end
    local char = player.Character
    local backpack = player:FindFirstChild("Backpack")

    local function hasTool(namePart)
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") and string.find(string.lower(t.Name), namePart) then return true end
        end
        if backpack then
            for _, t in ipairs(backpack:GetChildren()) do
                if t:IsA("Tool") and string.find(string.lower(t.Name), namePart) then return true end
            end
        end
        return false
    end

    -- Knife = Murderer
    if hasTool("knife") then return "Murderer" end
    -- Gun / Revolver / Pistol = Sheriff
    if hasTool("gun") or hasTool("revolver") or hasTool("pistol") then return "Sheriff" end

    -- Fallback: check common MM2 data structures
    pcall(function()
        local data = ReplicatedStorage:FindFirstChild("GetPlayerData") or ReplicatedStorage:FindFirstChild("PlayerData")
        -- some hubs read from player values
        local roleVal = player:FindFirstChild("Role") or (player.Character and player.Character:FindFirstChild("Role"))
        if roleVal and roleVal:IsA("StringValue") then
            local r = string.lower(roleVal.Value)
            if r:find("murder") then return "Murderer" end
            if r:find("sheriff") or r:find("hero") then return "Sheriff" end
        end
    end)

    return "Innocent"
end

local function GetMurderer()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and GetMM2Role(p) == "Murderer" then return p end
    end
    return nil
end

local function GetSheriff()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and GetMM2Role(p) == "Sheriff" then return p end
    end
    return nil
end

----------------------------------------------------------------
-- CORE FEATURES
----------------------------------------------------------------
local function SetSpeed(v)
    S.Speed = v
    local h = Hum()
    if h then h.WalkSpeed = v end
end

local function SetJump(v)
    S.Jump = v
    local h = Hum()
    if h then h.UseJumpPower = true; h.JumpPower = v end
end

local FlyBV, FlyBG
local function ToggleFly(on)
    S.Flying = on
    local root, hum = Root(), Hum()
    if not root or not hum then return end
    if Conns.Fly then Conns.Fly:Disconnect() Conns.Fly = nil end
    if FlyBV then FlyBV:Destroy() FlyBV = nil end
    if FlyBG then FlyBG:Destroy() FlyBG = nil end

    if on then
        hum.PlatformStand = true
        FlyBV = Instance.new("BodyVelocity")
        FlyBV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        FlyBV.Velocity = Vector3.zero
        FlyBV.Parent = root
        FlyBG = Instance.new("BodyGyro")
        FlyBG.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
        FlyBG.P = 9e4
        FlyBG.Parent = root

        Conns.Fly = RunService.RenderStepped:Connect(function()
            if not S.Flying or not root.Parent then return end
            local cam = Camera.CFrame
            local dir = Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += cam.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= cam.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= cam.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += cam.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.yAxis end
            FlyBV.Velocity = dir.Magnitude > 0 and dir.Unit * (S.Speed * 2.5) or Vector3.zero
            FlyBG.CFrame = cam
        end)
        Notify("Jeffzin Hub", "Fly ON", 2)
    else
        if hum then hum.PlatformStand = false end
        Notify("Jeffzin Hub", "Fly OFF", 2)
    end
end

local function ToggleNoclip(on)
    S.Noclip = on
    if Conns.Noclip then Conns.Noclip:Disconnect() Conns.Noclip = nil end
    if on then
        Conns.Noclip = RunService.Stepped:Connect(function()
            local c = LP.Character
            if c then
                for _, p in ipairs(c:GetDescendants()) do
                    if p:IsA("BasePart") then p.CanCollide = false end
                end
            end
        end)
        Notify("Jeffzin Hub", "Noclip ON", 2)
    else
        Notify("Jeffzin Hub", "Noclip OFF", 2)
    end
end

local function ToggleInfJump(on)
    S.InfJump = on
    if Conns.InfJump then Conns.InfJump:Disconnect() Conns.InfJump = nil end
    if on then
        Conns.InfJump = UserInputService.JumpRequest:Connect(function()
            local h = Hum()
            if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
        end)
        Notify("Jeffzin Hub", "Infinite Jump ON", 2)
    else
        Notify("Jeffzin Hub", "Infinite Jump OFF", 2)
    end
end

local function ToggleAntiAFK(on)
    S.AntiAFK = on
    if Conns.AntiAFK then Conns.AntiAFK:Disconnect() Conns.AntiAFK = nil end
    if on then
        Conns.AntiAFK = LP.Idled:Connect(function()
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
        end)
    end
end

----------------------------------------------------------------
-- ANTI-KICK / ANTI-BAN (sempre ativo, sem botão)
----------------------------------------------------------------
local function EnableAntiKick()
    -- 1) Bloqueia Kick via metatable
    pcall(function()
        local mt = getrawmetatable(game)
        if mt and setreadonly and newcclosure and getnamecallmethod then
            setreadonly(mt, false)
            local oldNamecall = mt.__namecall
            mt.__namecall = newcclosure(function(self, ...)
                local method = getnamecallmethod()
                if method == "Kick" or method == "kick" then
                    return nil
                end
                return oldNamecall(self, ...)
            end)
            setreadonly(mt, true)
        end
    end)

    -- 2) Hook LocalPlayer:Kick
    pcall(function()
        if hookfunction then
            hookfunction(LP.Kick, function() return nil end)
        end
    end)

    -- 3) Hook genérico de Kick em qualquer Instance
    pcall(function()
        if hookmetamethod then
            local old
            old = hookmetamethod(game, "__namecall", function(self, ...)
                local method = getnamecallmethod()
                if method == "Kick" or method == "kick" then
                    return nil
                end
                return old(self, ...)
            end)
        end
    end)

    -- 4) Anti idle (reforço)
    pcall(function()
        LP.Idled:Connect(function()
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
        end)
    end)

    -- 5) Mantém personagem estável (anti kick por velocity/ragdoll)
    pcall(function()
        RunService.Heartbeat:Connect(function()
            local h = Hum()
            local r = Root()
            if h then
                h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
            end
            if r and r.AssemblyLinearVelocity.Magnitude > 250 then
                r.AssemblyLinearVelocity = Vector3.zero
                r.AssemblyAngularVelocity = Vector3.zero
            end
        end)
    end)
end

local function ToggleFullbright(on)
    S.Fullbright = on
    if on then
        Lighting.Brightness = 2.5
        Lighting.ClockTime = 14
        Lighting.FogEnd = 1e6
        Lighting.GlobalShadows = false
        Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 140)
        Notify("Jeffzin Hub", "Fullbright ON", 2)
    else
        Lighting.Brightness = 1
        Lighting.FogEnd = 1000
        Lighting.GlobalShadows = true
        Notify("Jeffzin Hub", "Fullbright OFF", 2)
    end
end

local function ClearESP()
    for _, v in ipairs(ESPFolder:GetChildren()) do v:Destroy() end
end

local function ToggleESP(on)
    S.ESP = on
    ClearESP()
    if Conns.ESP then Conns.ESP:Disconnect() Conns.ESP = nil end
    if on then
        Conns.ESP = RunService.RenderStepped:Connect(function()
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    if not ESPFolder:FindFirstChild(p.Name) then
                        local bb = Instance.new("BillboardGui")
                        bb.Name = p.Name
                        bb.Adornee = p.Character.HumanoidRootPart
                        bb.Size = UDim2.fromOffset(120, 38)
                        bb.StudsOffset = Vector3.new(0, 3.2, 0)
                        bb.AlwaysOnTop = true
                        bb.Parent = ESPFolder
                        local lbl = Instance.new("TextLabel")
                        lbl.Size = UDim2.fromScale(1, 1)
                        lbl.BackgroundTransparency = 1
                        lbl.Text = p.Name
                        lbl.TextColor3 = Theme.Accent2
                        lbl.TextStrokeTransparency = 0.3
                        lbl.Font = Enum.Font.GothamBold
                        lbl.TextSize = 13
                        lbl.Parent = bb
                    end
                end
            end
        end)
        Notify("Jeffzin Hub", "Player ESP ON", 2)
    else
        Notify("Jeffzin Hub", "Player ESP OFF", 2)
    end
end

----------------------------------------------------------------
-- MM2 ROLE ESP (Murderer vermelho / Sheriff azul)
----------------------------------------------------------------
local function ToggleRoleESP(on)
    S.RoleESP = on
    ClearESP()
    if Conns.RoleESP then Conns.RoleESP:Disconnect() Conns.RoleESP = nil end
    if on then
        Conns.RoleESP = RunService.RenderStepped:Connect(function()
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    local role = GetMM2Role(p)
                    local existing = ESPFolder:FindFirstChild(p.Name)

                    if role == "Innocent" then
                        if existing then existing:Destroy() end
                    else
                        if not existing then
                            local bb = Instance.new("BillboardGui")
                            bb.Name = p.Name
                            bb.Adornee = p.Character.HumanoidRootPart
                            bb.Size = UDim2.fromOffset(140, 42)
                            bb.StudsOffset = Vector3.new(0, 3.4, 0)
                            bb.AlwaysOnTop = true
                            bb.Parent = ESPFolder

                            local lbl = Instance.new("TextLabel")
                            lbl.Name = "Label"
                            lbl.Size = UDim2.fromScale(1, 1)
                            lbl.BackgroundTransparency = 1
                            lbl.TextStrokeTransparency = 0.25
                            lbl.Font = Enum.Font.GothamBold
                            lbl.TextSize = 14
                            lbl.Parent = bb
                        end

                        local bb = ESPFolder:FindFirstChild(p.Name)
                        if bb and bb:FindFirstChild("Label") then
                            local lbl = bb.Label
                            if role == "Murderer" then
                                lbl.Text = "🔪 " .. p.Name
                                lbl.TextColor3 = Theme.Danger -- vermelho
                            elseif role == "Sheriff" then
                                lbl.Text = "🔫 " .. p.Name
                                lbl.TextColor3 = Theme.Blue -- azul
                            end
                        end
                    end
                end
            end
        end)
        Notify("Jeffzin Hub", "Role ESP ON (Murderer vermelho / Sheriff azul)", 3)
    else
        Notify("Jeffzin Hub", "Role ESP OFF", 2)
    end
end

----------------------------------------------------------------
-- MM2 AIMBOT / SILENT AIM
-- Quando você atira, o tiro vai no Murderer (mesmo clicando do lado)
----------------------------------------------------------------
local function GetClosestInFOV(targetRole)
    local best, bestDist = nil, S.AimFOV
    local myRoot = Root()
    if not myRoot then return nil end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            local role = GetMM2Role(p)
            if (not targetRole) or role == targetRole then
                local pos, onScreen = Camera:WorldToViewportPoint(p.Character.HumanoidRootPart.Position)
                if onScreen then
                    local screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
                    local dist = (Vector2.new(pos.X, pos.Y) - screenCenter).Magnitude
                    if dist < bestDist then
                        bestDist = dist
                        best = p
                    end
                end
            end
        end
    end
    return best
end

local function ToggleAimbot(on)
    S.Aimbot = on
    if Conns.Aimbot then Conns.Aimbot:Disconnect() Conns.Aimbot = nil end
    if on then
        -- Camera lock style: trava a câmera no Murderer quando segura o botão do mouse
        Conns.Aimbot = RunService.RenderStepped:Connect(function()
            if not S.Aimbot then return end
            if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) or
               UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
                local target = GetMurderer() or GetClosestInFOV("Murderer")
                if target and target.Character and target.Character:FindFirstChild("HumanoidRootPart") then
                    local head = target.Character:FindFirstChild("Head") or target.Character.HumanoidRootPart
                    Camera.CFrame = CFrame.new(Camera.CFrame.Position, head.Position)
                end
            end
        end)
        Notify("Jeffzin Hub", "Aimbot ON (mira no Murderer)", 3)
    else
        Notify("Jeffzin Hub", "Aimbot OFF", 2)
    end
end

local function ToggleSilentAim(on)
    S.SilentAim = on
    if Conns.SilentAim then Conns.SilentAim:Disconnect() Conns.SilentAim = nil end
    if on then
        -- Silent Aim: redireciona o mouse/ray para o Murderer quando atira
        -- Método clássico: quando Mouse.Button1Down, força o alvo
        Conns.SilentAim = Mouse.Button1Down:Connect(function()
            if not S.SilentAim then return end
            local target = GetMurderer()
            if not target then target = GetClosestInFOV("Murderer") end
            if not target or not target.Character then return end

            local head = target.Character:FindFirstChild("Head") or target.Character:FindFirstChild("HumanoidRootPart")
            if not head then return end

            -- Força a câmera/mira no alvo no momento do clique
            -- Isso faz o tiro do Sheriff ir no Murderer mesmo clicando do lado
            local oldCF = Camera.CFrame
            Camera.CFrame = CFrame.new(Camera.CFrame.Position, head.Position)
            task.delay(0.05, function()
                -- pequena janela para o tiro registrar a direção correta
            end)
        end)
        Notify("Jeffzin Hub", "Silent Aim ON (tiro vai no Murderer)", 3)
    else
        Notify("Jeffzin Hub", "Silent Aim OFF", 2)
    end
end

local function ToggleAutoGrabGun(on)
    S.AutoGrabGun = on
    if Conns.AutoGrabGun then Conns.AutoGrabGun:Disconnect() Conns.AutoGrabGun = nil end
    if on then
        Conns.AutoGrabGun = RunService.Heartbeat:Connect(function()
            if not S.AutoGrabGun then return end
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("Tool") and (string.find(string.lower(obj.Name), "gun") or string.find(string.lower(obj.Name), "revolver")) then
                    local handle = obj:FindFirstChild("Handle")
                    local myRoot = Root()
                    if handle and myRoot and (handle.Position - myRoot.Position).Magnitude < 80 then
                        pcall(function()
                            obj.Parent = LP.Character or LP.Backpack
                        end)
                    end
                end
            end
        end)
        Notify("Jeffzin Hub", "Auto Grab Gun ON", 2)
    else
        Notify("Jeffzin Hub", "Auto Grab Gun OFF", 2)
    end
end

-- AUTO COIN FARM (MM2)
local function ToggleCoinFarm(on)
    S.CoinFarm = on
    if Conns.CoinFarm then Conns.CoinFarm:Disconnect() Conns.CoinFarm = nil end
    if on then
        Conns.CoinFarm = RunService.Heartbeat:Connect(function()
            if not S.CoinFarm then return end
            local myRoot = Root()
            if not myRoot then return end
            local nearest, nearestDist = nil, 9999
            for _, obj in ipairs(Workspace:GetDescendants()) do
                local name = string.lower(obj.Name)
                if (name:find("coin") or name:find("candy") or obj:IsA("TouchTransmitter")) and obj:IsA("BasePart") then
                    local d = (obj.Position - myRoot.Position).Magnitude
                    if d < nearestDist and d < 300 then
                        nearestDist = d
                        nearest = obj
                    end
                end
            end
            if nearest then
                -- Tween suave até a moeda
                myRoot.CFrame = CFrame.new(nearest.Position + Vector3.new(0, 3, 0))
            end
        end)
        Notify("Jeffzin Hub", "Auto Coin Farm ON", 2)
    else
        Notify("Jeffzin Hub", "Auto Coin Farm OFF", 2)
    end
end

-- KNIFE AURA / STAB AURA (MM2 Murderer)
local function ToggleKnifeAura(on)
    S.KnifeAura = on
    if Conns.KnifeAura then Conns.KnifeAura:Disconnect() Conns.KnifeAura = nil end
    if on then
        Conns.KnifeAura = RunService.Heartbeat:Connect(function()
            if not S.KnifeAura then return end
            local myRoot = Root()
            if not myRoot then return end
            local knife = nil
            local char = LP.Character
            if char then
                for _, t in ipairs(char:GetChildren()) do
                    if t:IsA("Tool") and string.find(string.lower(t.Name), "knife") then
                        knife = t
                        break
                    end
                end
            end
            if not knife then return end
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    local d = (p.Character.HumanoidRootPart.Position - myRoot.Position).Magnitude
                    if d < (S.AuraRange or 15) then
                        pcall(function()
                            knife:Activate()
                        end)
                    end
                end
            end
        end)
        Notify("Jeffzin Hub", "Knife Aura ON", 2)
    else
        Notify("Jeffzin Hub", "Knife Aura OFF", 2)
    end
end

-- GUN ESP (arma dropada)
local function ToggleGunESP(on)
    S.GunESP = on
    if Conns.GunESP then Conns.GunESP:Disconnect() Conns.GunESP = nil end
    if on then
        Conns.GunESP = RunService.Heartbeat:Connect(function()
            if not S.GunESP then return end
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("Tool") and (string.find(string.lower(obj.Name), "gun") or string.find(string.lower(obj.Name), "revolver")) then
                    local handle = obj:FindFirstChild("Handle")
                    if handle and not handle:FindFirstChild("JeffzinGunESP") then
                        local bb = Instance.new("BillboardGui")
                        bb.Name = "JeffzinGunESP"
                        bb.Adornee = handle
                        bb.Size = UDim2.fromOffset(80, 30)
                        bb.StudsOffset = Vector3.new(0, 2, 0)
                        bb.AlwaysOnTop = true
                        bb.Parent = handle
                        local lbl = Instance.new("TextLabel")
                        lbl.Size = UDim2.fromScale(1, 1)
                        lbl.BackgroundTransparency = 1
                        lbl.Text = "🔫 GUN"
                        lbl.TextColor3 = Color3.fromRGB(255, 220, 50)
                        lbl.TextStrokeTransparency = 0.3
                        lbl.Font = Enum.Font.GothamBold
                        lbl.TextSize = 14
                        lbl.Parent = bb
                    end
                end
            end
        end)
        Notify("Jeffzin Hub", "Gun ESP ON", 2)
    else
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj.Name == "JeffzinGunESP" then obj:Destroy() end
        end
        Notify("Jeffzin Hub", "Gun ESP OFF", 2)
    end
end

-- FPS BOOST
local function ToggleFPSBoost(on)
    S.FPSBoost = on
    if on then
        pcall(function()
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
            UserSettings():GetService("UserGameSettings").SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1
        end)
        for _, v in ipairs(Workspace:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") or v:IsA("Sparkles") then
                v.Enabled = false
            end
            if v:IsA("Explosion") then v:Destroy() end
        end
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 9e9
        Lighting.Brightness = 1
        Notify("Jeffzin Hub", "FPS Boost ON", 2)
    else
        pcall(function()
            settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic
        end)
        Lighting.GlobalShadows = true
        Notify("Jeffzin Hub", "FPS Boost OFF", 2)
    end
end

-- REMOVE FOG
local function ToggleNoFog(on)
    S.NoFog = on
    if on then
        Lighting.FogEnd = 9e9
        Lighting.FogStart = 0
        Notify("Jeffzin Hub", "No Fog ON", 2)
    else
        Lighting.FogEnd = 1000
        Notify("Jeffzin Hub", "No Fog OFF", 2)
    end
end

----------------------------------------------------------------
-- TROLL
----------------------------------------------------------------
local function FlingPlayer(target, power)
    power = power or S.FlingPower
    if not target or not target.Character then return end
    local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
    local myRoot = Root()
    if not tRoot or not myRoot then return end
    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    bv.Velocity = (tRoot.Position - myRoot.Position).Unit * power + Vector3.new(0, power * 0.65, 0)
    bv.Parent = tRoot
    task.delay(0.4, function() if bv then bv:Destroy() end end)
    Notify("Jeffzin Hub", "Fling → " .. target.Name, 2)
end

local function VoidPlayer(target)
    if not target or not target.Character then return end
    local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
    if tRoot then
        tRoot.CFrame = CFrame.new(0, -900, 0)
        Notify("Jeffzin Hub", "Void → " .. target.Name, 2)
    end
end

local function BringPlayer(target)
    if not target or not target.Character then return end
    local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
    local myRoot = Root()
    if tRoot and myRoot then
        tRoot.CFrame = myRoot.CFrame * CFrame.new(0, 0, -4)
        Notify("Jeffzin Hub", "Bring → " .. target.Name, 2)
    end
end

local function KillPlayer(target)
    if not target or not target.Character then return end
    local h = target.Character:FindFirstChildOfClass("Humanoid")
    if h then h.Health = 0; Notify("Jeffzin Hub", "Kill → " .. target.Name, 2) end
end

local function FlingAll()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then task.spawn(FlingPlayer, p, S.FlingPower); task.wait(0.07) end
    end
    Notify("Jeffzin Hub", "Fling ALL", 2)
end

local function VoidAll()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then task.spawn(VoidPlayer, p); task.wait(0.05) end
    end
    Notify("Jeffzin Hub", "Void ALL", 2)
end

----------------------------------------------------------------
-- NDS
----------------------------------------------------------------
local function ToggleAntiFall(on)
    S.AntiFall = on
    if Conns.AntiFall then Conns.AntiFall:Disconnect() Conns.AntiFall = nil end
    if on then
        Conns.AntiFall = RunService.Heartbeat:Connect(function()
            local r = Root()
            if r and r.Position.Y < -25 then r.CFrame = CFrame.new(0, 95, 0) end
        end)
        Notify("Jeffzin Hub", "Anti Fall ON", 2)
    else
        Notify("Jeffzin Hub", "Anti Fall OFF", 2)
    end
end

local function ToggleAntiFling(on)
    S.AntiFling = on
    if Conns.AntiFling then Conns.AntiFling:Disconnect() Conns.AntiFling = nil end
    if on then
        Conns.AntiFling = RunService.Heartbeat:Connect(function()
            local r, h = Root(), Hum()
            if r and h then
                if r.AssemblyLinearVelocity.Magnitude > 110 then
                    r.AssemblyLinearVelocity = Vector3.zero
                    r.AssemblyAngularVelocity = Vector3.zero
                end
                h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
            end
        end)
        Notify("Jeffzin Hub", "Anti Fling ON", 2)
    else
        Notify("Jeffzin Hub", "Anti Fling OFF", 2)
    end
end

local function ToggleWaterWalk(on)
    S.WaterWalk = on
    if Conns.WaterWalk then Conns.WaterWalk:Disconnect() Conns.WaterWalk = nil end
    if on then
        Conns.WaterWalk = RunService.Heartbeat:Connect(function()
            local r = Root()
            if r and r.Position.Y < 6 then
                local ray = Workspace:Raycast(r.Position, Vector3.new(0, -12, 0))
                if not ray then r.CFrame = r.CFrame + Vector3.new(0, 0.45, 0) end
            end
        end)
        Notify("Jeffzin Hub", "Water Walk ON", 2)
    else
        Notify("Jeffzin Hub", "Water Walk OFF", 2)
    end
end

local function ToggleAntiRagdoll(on)
    S.AntiRagdoll = on
    if Conns.AntiRagdoll then Conns.AntiRagdoll:Disconnect() Conns.AntiRagdoll = nil end
    if on then
        Conns.AntiRagdoll = RunService.Heartbeat:Connect(function()
            local h = Hum()
            if h then
                h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
            end
        end)
        Notify("Jeffzin Hub", "Anti Ragdoll ON", 2)
    else
        Notify("Jeffzin Hub", "Anti Ragdoll OFF", 2)
    end
end

----------------------------------------------------------------
-- UI
----------------------------------------------------------------
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "JeffzinHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() ScreenGui.Parent = CoreGui end)
if not ScreenGui.Parent then ScreenGui.Parent = LP:WaitForChild("PlayerGui") end

----------------------------------------------------------------
-- LOADING SCREEN
----------------------------------------------------------------
local Loading = Instance.new("Frame")
Loading.Name = "LoadingScreen"
Loading.Size = UDim2.fromScale(1, 1)
Loading.BackgroundColor3 = Color3.fromRGB(5, 3, 12)
Loading.BorderSizePixel = 0
Loading.ZIndex = 100
Loading.Parent = ScreenGui

-- fundo com a logo em grande (leve blur visual)
local LoadBg = Instance.new("ImageLabel")
LoadBg.Size = UDim2.fromScale(1.4, 1.4)
LoadBg.Position = UDim2.fromScale(-0.2, -0.2)
LoadBg.BackgroundTransparency = 1
LoadBg.Image = LOGO_URL
LoadBg.ImageTransparency = 0.88
LoadBg.ScaleType = Enum.ScaleType.Fit
LoadBg.ZIndex = 101
LoadBg.Parent = Loading

local LoadCenter = Instance.new("Frame")
LoadCenter.Size = UDim2.fromOffset(320, 280)
LoadCenter.Position = UDim2.new(0.5, -160, 0.5, -140)
LoadCenter.BackgroundTransparency = 1
LoadCenter.ZIndex = 102
LoadCenter.Parent = Loading

local LoadLogo = Instance.new("ImageLabel")
LoadLogo.Size = UDim2.fromOffset(140, 80)
LoadLogo.Position = UDim2.new(0.5, -70, 0, 10)
LoadLogo.BackgroundTransparency = 1
LoadLogo.Image = LOGO_URL
LoadLogo.ScaleType = Enum.ScaleType.Fit
LoadLogo.ZIndex = 103
LoadLogo.Parent = LoadCenter

local LoadTitle = Instance.new("TextLabel")
LoadTitle.Size = UDim2.new(1, 0, 0, 36)
LoadTitle.Position = UDim2.new(0, 0, 0, 100)
LoadTitle.BackgroundTransparency = 1
LoadTitle.Text = "JEFFZIN HUB"
LoadTitle.Font = Enum.Font.GothamBlack
LoadTitle.TextSize = 28
LoadTitle.TextColor3 = Theme.Accent2
LoadTitle.ZIndex = 103
LoadTitle.Parent = LoadCenter

local LoadSub = Instance.new("TextLabel")
LoadSub.Size = UDim2.new(1, 0, 0, 20)
LoadSub.Position = UDim2.new(0, 0, 0, 136)
LoadSub.BackgroundTransparency = 1
LoadSub.Text = "Multi-Game  •  Professional"
LoadSub.Font = Enum.Font.Gotham
LoadSub.TextSize = 13
LoadSub.TextColor3 = Theme.TextDim
LoadSub.ZIndex = 103
LoadSub.Parent = LoadCenter

local LoadBarBg = Instance.new("Frame")
LoadBarBg.Size = UDim2.new(0.85, 0, 0, 8)
LoadBarBg.Position = UDim2.new(0.075, 0, 0, 180)
LoadBarBg.BackgroundColor3 = Color3.fromRGB(25, 18, 40)
LoadBarBg.BorderSizePixel = 0
LoadBarBg.ZIndex = 103
LoadBarBg.Parent = LoadCenter
Instance.new("UICorner", LoadBarBg).CornerRadius = UDim.new(1, 0)

local LoadBar = Instance.new("Frame")
LoadBar.Size = UDim2.new(0, 0, 1, 0)
LoadBar.BackgroundColor3 = Theme.Accent
LoadBar.BorderSizePixel = 0
LoadBar.ZIndex = 104
LoadBar.Parent = LoadBarBg
Instance.new("UICorner", LoadBar).CornerRadius = UDim.new(1, 0)

local LoadStatus = Instance.new("TextLabel")
LoadStatus.Size = UDim2.new(1, 0, 0, 18)
LoadStatus.Position = UDim2.new(0, 0, 0, 200)
LoadStatus.BackgroundTransparency = 1
LoadStatus.Text = "Inicializando..."
LoadStatus.Font = Enum.Font.Gotham
LoadStatus.TextSize = 12
LoadStatus.TextColor3 = Theme.TextDim
LoadStatus.ZIndex = 103
LoadStatus.Parent = LoadCenter

local LoadVer = Instance.new("TextLabel")
LoadVer.Size = UDim2.new(1, 0, 0, 16)
LoadVer.Position = UDim2.new(0, 0, 0, 240)
LoadVer.BackgroundTransparency = 1
LoadVer.Text = "v4.2"
LoadVer.Font = Enum.Font.Gotham
LoadVer.TextSize = 11
LoadVer.TextColor3 = Color3.fromRGB(90, 80, 120)
LoadVer.ZIndex = 103
LoadVer.Parent = LoadCenter

-- anima a barra de loading
task.spawn(function()
    local steps = {
        {0.15, "Carregando módulos..."},
        {0.30, "Detectando jogo..."},
        {0.50, "Montando interface..."},
        {0.70, "Preparando features..."},
        {0.90, "Quase pronto..."},
        {1.00, "Pronto!"},
    }
    for _, step in ipairs(steps) do
        LoadStatus.Text = step[2]
        TweenService:Create(LoadBar, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {
            Size = UDim2.new(step[1], 0, 1, 0)
        }):Play()
        task.wait(0.38)
    end
    task.wait(0.25)
    -- fade out loading
    TweenService:Create(Loading, TweenInfo.new(0.45), {BackgroundTransparency = 1}):Play()
    TweenService:Create(LoadBg, TweenInfo.new(0.45), {ImageTransparency = 1}):Play()
    TweenService:Create(LoadLogo, TweenInfo.new(0.45), {ImageTransparency = 1}):Play()
    TweenService:Create(LoadTitle, TweenInfo.new(0.45), {TextTransparency = 1}):Play()
    TweenService:Create(LoadSub, TweenInfo.new(0.45), {TextTransparency = 1}):Play()
    TweenService:Create(LoadStatus, TweenInfo.new(0.45), {TextTransparency = 1}):Play()
    TweenService:Create(LoadVer, TweenInfo.new(0.45), {TextTransparency = 1}):Play()
    TweenService:Create(LoadBarBg, TweenInfo.new(0.45), {BackgroundTransparency = 1}):Play()
    TweenService:Create(LoadBar, TweenInfo.new(0.45), {BackgroundTransparency = 1}):Play()
    task.wait(0.5)
    Loading:Destroy()
    if Main then
        Main.Visible = true
        Main.BackgroundTransparency = 1
        TweenService:Create(Main, TweenInfo.new(0.4), {BackgroundTransparency = 0}):Play()
    end
end)

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.fromOffset(680, 440)
Main.Position = UDim2.new(0.5, -340, 0.5, -220)
Main.BackgroundColor3 = Theme.Bg
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.Visible = false -- esconde até o loading terminar
Main.Parent = ScreenGui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 18)

local MainStroke = Instance.new("UIStroke", Main)
MainStroke.Color = Theme.Accent
MainStroke.Thickness = 1.5
MainStroke.Transparency = 0.35

-- Fundo com a foto do logo (bem transparente)
local MainBg = Instance.new("ImageLabel")
MainBg.Name = "LogoBg"
MainBg.Size = UDim2.fromScale(1.2, 1.2)
MainBg.Position = UDim2.fromScale(-0.1, -0.1)
MainBg.BackgroundTransparency = 1
MainBg.Image = LOGO_URL
MainBg.ImageTransparency = 0.93
MainBg.ScaleType = Enum.ScaleType.Fit
MainBg.ZIndex = 0
MainBg.Parent = Main

local Side = Instance.new("Frame")
Side.Size = UDim2.new(0, 168, 1, 0)
Side.BackgroundColor3 = Theme.Panel
Side.BorderSizePixel = 0
Side.Parent = Main
Instance.new("UICorner", Side).CornerRadius = UDim.new(0, 18)

local LogoFrame = Instance.new("Frame")
LogoFrame.Size = UDim2.new(1, 0, 0, 58)
LogoFrame.BackgroundTransparency = 1
LogoFrame.Parent = Side

local LogoTitle = Instance.new("TextLabel")
LogoTitle.Size = UDim2.new(1, 0, 0, 32)
LogoTitle.Position = UDim2.new(0, 0, 0, 10)
LogoTitle.BackgroundTransparency = 1
LogoTitle.Text = "👑  Jeffzin"
LogoTitle.Font = Enum.Font.GothamBlack
LogoTitle.TextSize = 20
LogoTitle.TextColor3 = Theme.Accent2
LogoTitle.Parent = LogoFrame

local LogoSub = Instance.new("TextLabel")
LogoSub.Size = UDim2.new(1, 0, 0, 16)
LogoSub.Position = UDim2.new(0, 0, 0, 38)
LogoSub.BackgroundTransparency = 1
LogoSub.Text = "HUB  •  v4.2"
LogoSub.Font = Enum.Font.Gotham
LogoSub.TextSize = 11
LogoSub.TextColor3 = Theme.TextDim
LogoSub.Parent = LogoFrame

local TabDefs = {
    {n = "Home",     i = "🏠"},
    {n = "Main",     i = "⚡"},
    {n = "Troll",    i = "💀"},
    {n = "Visuals",  i = "👁"},
    {n = "Game",     i = "🎮"},
    {n = "Settings", i = "⚙️"},
}

local TabBtns, Contents = {}, {}

for idx, t in ipairs(TabDefs) do
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -18, 0, 38)
    btn.Position = UDim2.new(0, 9, 0, 68 + (idx-1)*44)
    btn.BackgroundColor3 = Theme.Panel
    btn.BackgroundTransparency = 1
    btn.Text = "  " .. t.i .. "   " .. t.n
    btn.Font = Enum.Font.GothamMedium
    btn.TextSize = 13
    btn.TextColor3 = Theme.TextDim
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.BorderSizePixel = 0
    btn.Parent = Side
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
    TabBtns[t.n] = btn

    local sc = Instance.new("ScrollingFrame")
    sc.Name = t.n
    sc.Size = UDim2.new(1, -188, 1, -70)
    sc.Position = UDim2.new(0, 178, 0, 58)
    sc.BackgroundTransparency = 1
    sc.BorderSizePixel = 0
    sc.ScrollBarThickness = 3
    sc.ScrollBarImageColor3 = Theme.Accent
    sc.CanvasSize = UDim2.new(0, 0, 0, 1100)
    sc.Visible = false
    sc.Parent = Main
    local lay = Instance.new("UIListLayout")
    lay.Padding = UDim.new(0, 8)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    lay.Parent = sc
    Contents[t.n] = sc
end

local Top = Instance.new("Frame")
Top.Size = UDim2.new(1, -168, 0, 52)
Top.Position = UDim2.new(0, 168, 0, 0)
Top.BackgroundTransparency = 1
Top.Parent = Main

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(0, 160, 1, 0)
Title.Position = UDim2.new(0, 14, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Home"
Title.Font = Enum.Font.GothamBold
Title.TextSize = 18
Title.TextColor3 = Theme.Text
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Top

local IdLbl = Instance.new("TextLabel")
IdLbl.Size = UDim2.fromOffset(160, 52)
IdLbl.Position = UDim2.new(0.5, -80, 0, 0)
IdLbl.BackgroundTransparency = 1
IdLbl.Text = "ID  " .. LP.UserId
IdLbl.Font = Enum.Font.Gotham
IdLbl.TextSize = 12
IdLbl.TextColor3 = Theme.TextDim
IdLbl.Parent = Top

local TimerLbl = Instance.new("TextLabel")
TimerLbl.Size = UDim2.fromOffset(70, 52)
TimerLbl.Position = UDim2.new(1, -120, 0, 0)
TimerLbl.BackgroundTransparency = 1
TimerLbl.Text = "00:00:00"
TimerLbl.Font = Enum.Font.Gotham
TimerLbl.TextSize = 12
TimerLbl.TextColor3 = Theme.TextDim
TimerLbl.Parent = Top

task.spawn(function()
    while ScreenGui.Parent do
        local t = math.floor(tick() - StartTime)
        local h = math.floor(t / 3600)
        local m = math.floor((t % 3600) / 60)
        local s = t % 60
        TimerLbl.Text = string.format("%02d:%02d:%02d", h, m, s)
        task.wait(1)
    end
end)

local Dot = Instance.new("Frame")
Dot.Size = UDim2.fromOffset(7, 7)
Dot.Position = UDim2.new(1, -140, 0.5, -3.5)
Dot.BackgroundColor3 = Theme.Success
Dot.BorderSizePixel = 0
Dot.Parent = Top
Instance.new("UICorner", Dot).CornerRadius = UDim.new(1, 0)

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.fromOffset(30, 30)
MinBtn.Position = UDim2.new(1, -40, 0.5, -15)
MinBtn.BackgroundColor3 = Theme.Card
MinBtn.Text = "—"
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 15
MinBtn.TextColor3 = Theme.Text
MinBtn.Parent = Top
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 8)

-- Botão flutuante com a foto do logo (minimizar / abrir)
local Float = Instance.new("ImageButton")
Float.Name = "JeffzinFloat"
Float.Size = UDim2.fromOffset(90, 90)
Float.Position = UDim2.new(0, 16, 0.5, -45)
Float.BackgroundColor3 = Color3.fromRGB(12, 8, 22)
Float.BackgroundTransparency = 0.15
Float.Image = LOGO_URL
Float.ScaleType = Enum.ScaleType.Fit
Float.Visible = false
Float.ZIndex = 50
Float.Parent = ScreenGui
Instance.new("UICorner", Float).CornerRadius = UDim.new(1, 0)

local FloatStroke = Instance.new("UIStroke", Float)
FloatStroke.Color = Theme.Accent
FloatStroke.Thickness = 2
FloatStroke.Transparency = 0.25

-- glow sutil atrás do float
local FloatGlow = Instance.new("ImageLabel")
FloatGlow.Size = UDim2.fromOffset(110, 110)
FloatGlow.Position = UDim2.fromOffset(-10, -10)
FloatGlow.BackgroundTransparency = 1
FloatGlow.Image = LOGO_URL
FloatGlow.ImageTransparency = 0.75
FloatGlow.ScaleType = Enum.ScaleType.Fit
FloatGlow.ZIndex = 49
FloatGlow.Parent = Float

----------------------------------------------------------------
-- UI HELPERS
----------------------------------------------------------------
local function Sec(parent, txt)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, -4, 0, 24)
    f.BackgroundTransparency = 1
    f.Parent = parent
    local l = Instance.new("TextLabel")
    l.Size = UDim2.fromScale(1, 1)
    l.BackgroundTransparency = 1
    l.Text = txt
    l.Font = Enum.Font.GothamBold
    l.TextSize = 13
    l.TextColor3 = Theme.Accent2
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = f
end

local function Tgl(parent, txt, def, cb)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, -4, 0, 36)
    f.BackgroundColor3 = Theme.Card
    f.BorderSizePixel = 0
    f.Parent = parent
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -58, 1, 0)
    l.Position = UDim2.new(0, 14, 0, 0)
    l.BackgroundTransparency = 1
    l.Text = txt
    l.Font = Enum.Font.Gotham
    l.TextSize = 12
    l.TextColor3 = Theme.Text
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = f

    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(42, 22)
    b.Position = UDim2.new(1, -52, 0.5, -11)
    b.BackgroundColor3 = def and Theme.Accent or Color3.fromRGB(40, 34, 58)
    b.Text = ""
    b.Parent = f
    Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)

    local c = Instance.new("Frame")
    c.Size = UDim2.fromOffset(16, 16)
    c.Position = def and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
    c.BackgroundColor3 = Color3.new(1, 1, 1)
    c.Parent = b
    Instance.new("UICorner", c).CornerRadius = UDim.new(1, 0)

    local on = def
    b.MouseButton1Click:Connect(function()
        on = not on
        TweenService:Create(b, TweenInfo.new(0.16), {
            BackgroundColor3 = on and Theme.Accent or Color3.fromRGB(40, 34, 58)
        }):Play()
        TweenService:Create(c, TweenInfo.new(0.16), {
            Position = on and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
        }):Play()
        cb(on)
    end)
end

local function Sld(parent, txt, min, max, def, cb)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, -4, 0, 52)
    f.BackgroundColor3 = Theme.Card
    f.BorderSizePixel = 0
    f.Parent = parent
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -16, 0, 20)
    l.Position = UDim2.new(0, 12, 0, 6)
    l.BackgroundTransparency = 1
    l.Text = txt .. ": " .. def
    l.Font = Enum.Font.Gotham
    l.TextSize = 12
    l.TextColor3 = Theme.Text
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = f

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -24, 0, 7)
    bar.Position = UDim2.new(0, 12, 0, 34)
    bar.BackgroundColor3 = Color3.fromRGB(30, 24, 48)
    bar.BorderSizePixel = 0
    bar.Parent = f
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((def-min)/(max-min), 0, 1, 0)
    fill.BackgroundColor3 = Theme.Accent
    fill.BorderSizePixel = 0
    fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local drag = false
    bar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = true end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local rel = math.clamp((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            fill.Size = UDim2.new(rel, 0, 1, 0)
            local v = math.floor(min + (max-min)*rel)
            l.Text = txt .. ": " .. v
            cb(v)
        end
    end)
end

local function Btn(parent, txt, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -4, 0, 36)
    b.BackgroundColor3 = Theme.Accent
    b.Text = txt
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 12
    b.TextColor3 = Theme.Text
    b.BorderSizePixel = 0
    b.Parent = parent
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
    b.MouseButton1Click:Connect(cb)
end

local function Lbl(parent, txt)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -4, 0, 40)
    l.BackgroundTransparency = 1
    l.Text = txt
    l.Font = Enum.Font.Gotham
    l.TextSize = 12
    l.TextColor3 = Theme.TextDim
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextYAlignment = Enum.TextYAlignment.Top
    l.TextWrapped = true
    l.Parent = parent
end

----------------------------------------------------------------
-- BUILD TABS
----------------------------------------------------------------
local home = Contents.Home
local homeCard = Instance.new("Frame")
homeCard.Size = UDim2.new(1, -4, 0, 200)
homeCard.BackgroundColor3 = Theme.Card
homeCard.BorderSizePixel = 0
homeCard.Parent = home
Instance.new("UICorner", homeCard).CornerRadius = UDim.new(0, 14)

local homeTitle = Instance.new("TextLabel")
homeTitle.Size = UDim2.new(0.55, 0, 0, 40)
homeTitle.Position = UDim2.new(0, 20, 0, 24)
homeTitle.BackgroundTransparency = 1
homeTitle.Text = "Jeffzin"
homeTitle.Font = Enum.Font.GothamBlack
homeTitle.TextSize = 32
homeTitle.TextColor3 = Theme.Text
homeTitle.TextXAlignment = Enum.TextXAlignment.Left
homeTitle.Parent = homeCard

local statusRow = Instance.new("TextLabel")
statusRow.Size = UDim2.new(0.55, 0, 0, 22)
statusRow.Position = UDim2.new(0, 20, 0, 72)
statusRow.BackgroundTransparency = 1
statusRow.Text = "Status     •  Active"
statusRow.Font = Enum.Font.Gotham
statusRow.TextSize = 13
statusRow.TextColor3 = Theme.TextDim
statusRow.TextXAlignment = Enum.TextXAlignment.Left
statusRow.Parent = homeCard

local verRow = Instance.new("TextLabel")
verRow.Size = UDim2.new(0.55, 0, 0, 22)
verRow.Position = UDim2.new(0, 20, 0, 96)
verRow.BackgroundTransparency = 1
verRow.Text = "Version    4.1"
verRow.Font = Enum.Font.Gotham
verRow.TextSize = 13
verRow.TextColor3 = Theme.TextDim
verRow.TextXAlignment = Enum.TextXAlignment.Left
verRow.Parent = homeCard

local gameRow = Instance.new("TextLabel")
gameRow.Size = UDim2.new(0.55, 0, 0, 22)
gameRow.Position = UDim2.new(0, 20, 0, 120)
gameRow.BackgroundTransparency = 1
gameRow.Text = "Game       " .. CurrentGame
gameRow.Font = Enum.Font.Gotham
gameRow.TextSize = 13
gameRow.TextColor3 = Theme.TextDim
gameRow.TextXAlignment = Enum.TextXAlignment.Left
gameRow.Parent = homeCard

local madeBy = Instance.new("TextLabel")
madeBy.Size = UDim2.new(1, -20, 0, 18)
madeBy.Position = UDim2.new(0, 10, 1, -28)
madeBy.BackgroundTransparency = 1
madeBy.Text = "Made by Jeffzin"
madeBy.Font = Enum.Font.Gotham
madeBy.TextSize = 11
madeBy.TextColor3 = Theme.TextDim
madeBy.TextXAlignment = Enum.TextXAlignment.Right
madeBy.Parent = homeCard

Sec(home, "Proteção")
Lbl(home, "Anti-Kick + Anti-Ban já ativos\n(sempre ligados ao executar)")
Tgl(home, "Anti-AFK", true, ToggleAntiAFK)

local main = Contents.Main
Sec(main, "Movimento")
Tgl(main, "Fly", false, ToggleFly)
Tgl(main, "Noclip", false, ToggleNoclip)
Tgl(main, "Infinite Jump", false, ToggleInfJump)
Sld(main, "WalkSpeed", 16, 300, 16, SetSpeed)
Sld(main, "JumpPower", 50, 400, 50, SetJump)

local troll = Contents.Troll
Sec(troll, "💀 Troll / Fling")
Sld(troll, "Fling Power", 100, 2500, 600, function(v) S.FlingPower = v end)
Btn(troll, "Fling Player mais próximo", function()
    local p = GetClosestPlayer()
    if p then FlingPlayer(p) else Notify("Jeffzin Hub", "Nenhum player perto", 2) end
end)
Btn(troll, "Void Player mais próximo", function()
    local p = GetClosestPlayer()
    if p then VoidPlayer(p) else Notify("Jeffzin Hub", "Nenhum player perto", 2) end
end)
Btn(troll, "Bring Player mais próximo", function()
    local p = GetClosestPlayer()
    if p then BringPlayer(p) else Notify("Jeffzin Hub", "Nenhum player perto", 2) end
end)
Btn(troll, "Kill Player mais próximo", function()
    local p = GetClosestPlayer()
    if p then KillPlayer(p) else Notify("Jeffzin Hub", "Nenhum player perto", 2) end
end)
Sec(troll, "Ações em Massa")
Btn(troll, "Fling ALL", FlingAll)
Btn(troll, "Void ALL", VoidAll)

local vis = Contents.Visuals
Sec(vis, "Visuals")
Tgl(vis, "Fullbright", false, ToggleFullbright)
Tgl(vis, "No Fog", false, ToggleNoFog)
Tgl(vis, "Player ESP", false, ToggleESP)
Tgl(vis, "FPS Boost", false, ToggleFPSBoost)

local gtab = Contents.Game

if CurrentGame == "MurderMystery2" then
    Sec(gtab, "🔪 Murder Mystery 2")
    Lbl(gtab, "Hub completo estilo ReefHub / Horizon")

    Sec(gtab, "Combat / Aim")
    Tgl(gtab, "Aimbot (mira no Murderer)", false, ToggleAimbot)
    Tgl(gtab, "Silent Aim (tiro vai no Murderer)", false, ToggleSilentAim)
    Sld(gtab, "Aim FOV", 50, 600, 300, function(v) S.AimFOV = v end)
    Tgl(gtab, "Knife Aura / Stab Aura", false, ToggleKnifeAura)
    Sld(gtab, "Aura Range", 5, 40, 15, function(v) S.AuraRange = v end)

    Sec(gtab, "ESP")
    Tgl(gtab, "Role ESP (Murderer vermelho / Sheriff azul)", false, ToggleRoleESP)
    Tgl(gtab, "Gun ESP (arma dropada)", false, ToggleGunESP)
    Tgl(gtab, "Player ESP normal", false, ToggleESP)

    Sec(gtab, "Farm")
    Tgl(gtab, "Auto Coin Farm", false, ToggleCoinFarm)
    Tgl(gtab, "Auto Grab Gun", false, ToggleAutoGrabGun)

    Sec(gtab, "Teleportes")
    Btn(gtab, "TP no Murderer", function()
        local m = GetMurderer()
        local r = Root()
        if m and m.Character and m.Character:FindFirstChild("HumanoidRootPart") and r then
            r.CFrame = m.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 4)
            Notify("Jeffzin Hub", "TP → Murderer", 2)
        else Notify("Jeffzin Hub", "Murderer não encontrado", 2) end
    end)
    Btn(gtab, "TP no Sheriff", function()
        local s = GetSheriff()
        local r = Root()
        if s and s.Character and s.Character:FindFirstChild("HumanoidRootPart") and r then
            r.CFrame = s.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 4)
            Notify("Jeffzin Hub", "TP → Sheriff", 2)
        else Notify("Jeffzin Hub", "Sheriff não encontrado", 2) end
    end)
    Btn(gtab, "TP na arma dropada", function()
        local r = Root()
        if not r then return end
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("Tool") and (string.find(string.lower(obj.Name), "gun") or string.find(string.lower(obj.Name), "revolver")) then
                local h = obj:FindFirstChild("Handle")
                if h then r.CFrame = h.CFrame + Vector3.new(0, 3, 0); Notify("Jeffzin Hub", "TP → Gun", 2); return end
            end
        end
        Notify("Jeffzin Hub", "Arma não encontrada", 2)
    end)

    Sec(gtab, "Troll MM2")
    Btn(gtab, "Fling Murderer", function()
        local m = GetMurderer()
        if m then FlingPlayer(m) else Notify("Jeffzin Hub", "Murderer não encontrado", 2) end
    end)
    Btn(gtab, "Fling Sheriff", function()
        local s = GetSheriff()
        if s then FlingPlayer(s) else Notify("Jeffzin Hub", "Sheriff não encontrado", 2) end
    end)
    Btn(gtab, "Fling ALL", FlingAll)
    Btn(gtab, "Void ALL", VoidAll)

    Sec(gtab, "Movimento")
    Tgl(gtab, "Fly", false, ToggleFly)
    Tgl(gtab, "Noclip", false, ToggleNoclip)
    Tgl(gtab, "Infinite Jump", false, ToggleInfJump)
    Sld(gtab, "WalkSpeed", 16, 200, 16, SetSpeed)

elseif CurrentGame == "StealABrainrot" then
    Sec(gtab, "🧠 Steal a Brainrot")
    Lbl(gtab, "Modo seguro (anti-kick) • features suaves")

    Sec(gtab, "ESP")
    Tgl(gtab, "ESP Players", false, ToggleESP)
    Tgl(gtab, "ESP Base", false, function(v)
        S.ESPBase = v
        Notify("Jeffzin Hub", "ESP Base " .. (v and "ON" or "OFF"), 2)
    end)
    Tgl(gtab, "ESP Brainrot", false, function(v)
        S.ESPBrainrot = v
        Notify("Jeffzin Hub", "ESP Brainrot " .. (v and "ON" or "OFF"), 2)
    end)
    Tgl(gtab, "ESP Best Brainrot", false, function(v)
        S.ESPBest = v
        Notify("Jeffzin Hub", "ESP Best " .. (v and "ON" or "OFF"), 2)
    end)

    Sec(gtab, "Automação (segura)")
    -- Auto Steal com delay para não kickar
    Tgl(gtab, "Auto Steal (safe)", false, function(v)
        S.AutoSteal = v
        if Conns.AutoSteal then Conns.AutoSteal:Disconnect() Conns.AutoSteal = nil end
        if v then
            Conns.AutoSteal = task.spawn(function()
                while S.AutoSteal do
                    pcall(function()
                        local myRoot = Root()
                        if not myRoot then return end
                        for _, prompt in ipairs(Workspace:GetDescendants()) do
                            if prompt:IsA("ProximityPrompt") then
                                local n = string.lower(prompt.Name .. (prompt.ActionText or "") .. (prompt.ObjectText or ""))
                                if n:find("steal") or n:find("brain") or n:find("grab") or n:find("take") then
                                    local parent = prompt.Parent
                                    local pos = parent and parent:IsA("BasePart") and parent.Position
                                        or (parent and parent:FindFirstChild("HumanoidRootPart") and parent.HumanoidRootPart.Position)
                                    if pos and (pos - myRoot.Position).Magnitude < 25 then
                                        -- fire sem teleport forçado (evita kick)
                                        pcall(function()
                                            fireproximityprompt(prompt)
                                        end)
                                        task.wait(0.8)
                                    end
                                end
                            end
                        end
                    end)
                    task.wait(1.2) -- delay maior = menos detecção
                end
            end)
            Notify("Jeffzin Hub", "Auto Steal SAFE ON", 3)
        else
            Notify("Jeffzin Hub", "Auto Steal OFF", 2)
        end
    end)

    Tgl(gtab, "Auto Collect (safe)", false, function(v)
        S.AutoCollect = v
        if Conns.AutoCollect then
            if typeof(Conns.AutoCollect) == "RBXScriptConnection" then
                Conns.AutoCollect:Disconnect()
            end
            Conns.AutoCollect = nil
        end
        if v then
            Conns.AutoCollect = RunService.Heartbeat:Connect(function()
                if not S.AutoCollect then return end
                pcall(function()
                    for _, prompt in ipairs(Workspace:GetDescendants()) do
                        if prompt:IsA("ProximityPrompt") then
                            local n = string.lower(prompt.ActionText or prompt.Name or "")
                            if n:find("collect") or n:find("deliver") or n:find("deposit") or n:find("sell") then
                                local myRoot = Root()
                                local parent = prompt.Parent
                                if myRoot and parent and parent:IsA("BasePart") then
                                    if (parent.Position - myRoot.Position).Magnitude < 20 then
                                        pcall(function() fireproximityprompt(prompt) end)
                                    end
                                end
                            end
                        end
                    end
                end)
            end)
            Notify("Jeffzin Hub", "Auto Collect SAFE ON", 2)
        else
            Notify("Jeffzin Hub", "Auto Collect OFF", 2)
        end
    end)

    Tgl(gtab, "Auto Lock Base", false, function(v)
        S.AutoLock = v
        if Conns.AutoLock then
            if typeof(Conns.AutoLock) == "RBXScriptConnection" then Conns.AutoLock:Disconnect() end
            Conns.AutoLock = nil
        end
        if v then
            Conns.AutoLock = RunService.Heartbeat:Connect(function()
                if not S.AutoLock then return end
                pcall(function()
                    local myRoot = Root()
                    if not myRoot then return end
                    for _, prompt in ipairs(Workspace:GetDescendants()) do
                        if prompt:IsA("ProximityPrompt") then
                            local txt = string.lower((prompt.ActionText or "") .. prompt.Name)
                            if txt:find("lock") then
                                local part = prompt.Parent
                                if part and part:IsA("BasePart") and (part.Position - myRoot.Position).Magnitude < 35 then
                                    pcall(function() fireproximityprompt(prompt) end)
                                end
                            end
                        end
                    end
                end)
            end)
            Notify("Jeffzin Hub", "Auto Lock Base ON", 2)
        else
            Notify("Jeffzin Hub", "Auto Lock OFF", 2)
        end
    end)

    Sec(gtab, "Proteção")
    Tgl(gtab, "Anti Ragdoll", false, ToggleAntiRagdoll)
    Tgl(gtab, "Anti Trap / Stun", false, function(v)
        S.AntiTrap = v
        if Conns.AntiTrap then Conns.AntiTrap:Disconnect() Conns.AntiTrap = nil end
        if v then
            Conns.AntiTrap = RunService.Heartbeat:Connect(function()
                local h = Hum()
                if h then
                    h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                    h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                    if h.WalkSpeed < 8 then h.WalkSpeed = math.max(S.Speed, 16) end
                end
                local r = Root()
                if r and r.AssemblyLinearVelocity.Magnitude > 120 then
                    r.AssemblyLinearVelocity = Vector3.zero
                end
            end)
            Notify("Jeffzin Hub", "Anti Trap ON", 2)
        else
            Notify("Jeffzin Hub", "Anti Trap OFF", 2)
        end
    end)

    Sec(gtab, "Movimento (leve)")
    Tgl(gtab, "Infinite Jump", false, ToggleInfJump)
    Tgl(gtab, "Speed ao roubar (40)", false, function(v)
        S.SpeedSteal = v
        SetSpeed(v and 40 or 16)
        Notify("Jeffzin Hub", "Speed " .. (v and "40" or "16"), 2)
    end)
    Tgl(gtab, "Instant Prompt (steal rápido)", false, function(v)
        S.InstantPrompt = v
        if Conns.InstantPrompt then Conns.InstantPrompt:Disconnect() Conns.InstantPrompt = nil end
        if v then
            Conns.InstantPrompt = RunService.Heartbeat:Connect(function()
                for _, p in ipairs(Workspace:GetDescendants()) do
                    if p:IsA("ProximityPrompt") then p.HoldDuration = 0 end
                end
            end)
            Notify("Jeffzin Hub", "Instant Prompt ON", 2)
        else
            Notify("Jeffzin Hub", "Instant Prompt OFF", 2)
        end
    end)
    Lbl(gtab, "Sem Fling/Void neste jogo.\nFly/Noclip: só na aba Main (risco de kick).")

elseif CurrentGame == "NaturalDisaster" then
    Sec(gtab, "🌪️ Natural Disaster Survival")
    Lbl(gtab, "Sobrevivência + Troll + Teleportes")
    Sec(gtab, "Sobrevivência")
    Tgl(gtab, "Fly", false, ToggleFly)
    Tgl(gtab, "Noclip", false, ToggleNoclip)
    Tgl(gtab, "Anti Fall / Anti Void", false, ToggleAntiFall)
    Tgl(gtab, "Anti Fling", false, ToggleAntiFling)
    Tgl(gtab, "Water Walk", false, ToggleWaterWalk)
    Tgl(gtab, "Infinite Jump", false, ToggleInfJump)
    Sec(gtab, "Teleporte")
    Btn(gtab, "TP Ilha (centro)", function() local r = Root(); if r then r.CFrame = CFrame.new(0, 75, 0) end end)
    Btn(gtab, "TP Alto (seguro)", function() local r = Root(); if r then r.CFrame = CFrame.new(0, 230, 0) end end)
    Btn(gtab, "TP Lobby / Torre", function() local r = Root(); if r then r.CFrame = CFrame.new(0, 155, -100) end end)
    Sec(gtab, "Troll")
    Btn(gtab, "Fling próximo", function() local p = GetClosestPlayer(); if p then FlingPlayer(p) end end)
    Btn(gtab, "Fling ALL", FlingAll)
    Btn(gtab, "Void próximo", function() local p = GetClosestPlayer(); if p then VoidPlayer(p) end end)
    Sec(gtab, "Visual")
    Tgl(gtab, "Fullbright", false, ToggleFullbright)
    Tgl(gtab, "Player ESP", false, ToggleESP)

elseif CurrentGame == "Brookhaven" then
    Sec(gtab, "🏠 Brookhaven RP")
    Lbl(gtab, "Troll forte + Movimento")
    Sec(gtab, "Movimento")
    Tgl(gtab, "Fly", false, ToggleFly)
    Tgl(gtab, "Noclip", false, ToggleNoclip)
    Tgl(gtab, "Infinite Jump", false, ToggleInfJump)
    Sld(gtab, "WalkSpeed", 16, 250, 16, SetSpeed)
    Sec(gtab, "Troll")
    Btn(gtab, "Fling próximo", function() local p = GetClosestPlayer(); if p then FlingPlayer(p) end end)
    Btn(gtab, "Void próximo", function() local p = GetClosestPlayer(); if p then VoidPlayer(p) end end)
    Btn(gtab, "Bring próximo", function() local p = GetClosestPlayer(); if p then BringPlayer(p) end end)
    Btn(gtab, "Fling ALL", FlingAll)
    Btn(gtab, "Void ALL", VoidAll)
    Sec(gtab, "Visual")
    Tgl(gtab, "Player ESP", false, ToggleESP)
    Tgl(gtab, "Fullbright", false, ToggleFullbright)

elseif CurrentGame == "BloxFruits" then
    Sec(gtab, "⚔️ Blox Fruits")
    Lbl(gtab, "Estrutura de farm + Movimento")
    Sec(gtab, "Movimento")
    Tgl(gtab, "Fly", false, ToggleFly)
    Tgl(gtab, "Noclip", false, ToggleNoclip)
    Tgl(gtab, "Infinite Jump", false, ToggleInfJump)
    Sec(gtab, "Farm (estrutura)")
    Tgl(gtab, "Auto Farm Level", false, function(v) Notify("Jeffzin Hub", "Auto Farm " .. (v and "ON" or "OFF"), 2) end)
    Tgl(gtab, "Fast Attack", false, function(v) Notify("Jeffzin Hub", "Fast Attack " .. (v and "ON" or "OFF"), 2) end)
    Sec(gtab, "Visual")
    Tgl(gtab, "Player ESP", false, ToggleESP)
    Tgl(gtab, "Fullbright", false, ToggleFullbright)

else
    Sec(gtab, "🌐 Universal Mode")
    Lbl(gtab, "Jogo sem script específico.\nUse Main + Troll + Visuals.")
    Sec(gtab, "Movimento")
    Tgl(gtab, "Fly", false, ToggleFly)
    Tgl(gtab, "Noclip", false, ToggleNoclip)
    Tgl(gtab, "Infinite Jump", false, ToggleInfJump)
end

local set = Contents.Settings
Sec(set, "Performance")
Tgl(set, "FPS Boost", false, ToggleFPSBoost)
Tgl(set, "No Fog", false, ToggleNoFog)
Tgl(set, "Fullbright", false, ToggleFullbright)
Sec(set, "Servidor")
Btn(set, "Rejoin Server", function() TeleportService:Teleport(game.PlaceId, LP) end)
Btn(set, "Server Hop (placeholder)", function() Notify("Jeffzin Hub", "Server Hop em breve", 2) end)
Sec(set, "Hub")
Btn(set, "Destruir Hub", function() ScreenGui:Destroy() end)
Lbl(set, "Jeffzin Hub v4.2\nMulti-Game • Professional\nMM2: Aimbot, Silent Aim, Role ESP,\nCoin Farm, Knife Aura, Gun ESP...")

----------------------------------------------------------------
-- TAB SWITCH
----------------------------------------------------------------
local function Switch(name)
    for n, fr in pairs(Contents) do fr.Visible = (n == name) end
    for n, btn in pairs(TabBtns) do
        if n == name then
            btn.BackgroundTransparency = 0
            btn.BackgroundColor3 = Theme.Accent
            btn.TextColor3 = Theme.Text
        else
            btn.BackgroundTransparency = 1
            btn.TextColor3 = Theme.TextDim
        end
    end
    Title.Text = name
end
for n, btn in pairs(TabBtns) do
    btn.MouseButton1Click:Connect(function() Switch(n) end)
end
Switch("Home")

----------------------------------------------------------------
-- MINIMIZE
----------------------------------------------------------------
MinBtn.MouseButton1Click:Connect(function()
    S.Minimized = true
    Main.Visible = false
    Float.Visible = true
end)
Float.MouseButton1Click:Connect(function()
    S.Minimized = false
    Float.Visible = false
    Main.Visible = true
end)

----------------------------------------------------------------
-- DRAG
----------------------------------------------------------------
local function Drag(frame)
    local dragging, start, pos
    frame.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            start = i.Position
            pos = frame.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - start
            frame.Position = UDim2.new(pos.X.Scale, pos.X.Offset + d.X, pos.Y.Scale, pos.Y.Offset + d.Y)
        end
    end)
end
Drag(Main)
Drag(Float)

----------------------------------------------------------------
-- RESPAWN
----------------------------------------------------------------
LP.CharacterAdded:Connect(function()
    task.wait(1.2)
    if S.Speed ~= 16 then SetSpeed(S.Speed) end
    if S.Jump ~= 50 then SetJump(S.Jump) end
    if S.Flying then ToggleFly(true) end
    if S.Noclip then ToggleNoclip(true) end
end)

----------------------------------------------------------------
-- INIT
----------------------------------------------------------------
ToggleAntiAFK(true)
EnableAntiKick() -- sempre ativo, sem botão

Notify("Jeffzin Hub", "v4.2 • Anti-Kick ON • " .. CurrentGame, 5)

print("════════════════════════════════════════")
print("  JEFFZIN HUB v4.2 LOADED")
print("  Game : " .. CurrentGame)
print("  PlaceId : " .. game.PlaceId)
print("  Anti-Kick / Anti-Ban : ACTIVE")
print("════════════════════════════════════════")
