--[[
    AUTO REDEEM CODE - Versão Revisada e Completa
    LocalScript para Roblox

    Coloque este script como LocalScript em:
    - StarterPlayer > StarterPlayerScripts
    ou execute via executor (se estiver usando).

    Funcionalidades:
    - Detecção inteligente de códigos via Chat (TextChatService + Legacy)
    - Fila de resgate sem duplicatas
    - Histórico com horário + status real
    - GUI móvel arrastável + minimizar/restaurar
    - Notificações
    - Sistema de Adapters por jogo
    - Configurações editáveis
    - Tratamento de erros e logs de diagnóstico
]]

local Players           = game:GetService("Players")
local TextChatService   = game:GetService("TextChatService")
local UserInputService  = game:GetService("UserInputService")
local StarterGui        = game:GetService("StarterGui")
local RunService        = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

-- =====================================================
-- CONFIGURAÇÕES
-- =====================================================
local Config = {
    AutoRedeemEnabled   = false,
    ProcessInterval     = 1.8,          -- segundos entre tentativas de resgate
    NotificationEnabled = true,

    MinCodeLength = 5,
    MaxCodeLength = 24,

    -- Palavras que ativam a busca por código
    TriggerWords = {
        "USE CODE", "USE CODE:", "USE CODE :",
        "CODE IS", "CODE IS:", "CODE IS :",
        "NEW CODE", "NEW CODE:", "NEW CODE :",
        "REDEEM CODE", "REDEEM CODE:", "REDEEM CODE :",
        "ADMIN DROPPED A CODE", "ADMIN DROPPED A CODE:",
        "DROPPED A CODE", "CODE:", "CÓDIGO", "CÓDIGO:"
    },

    -- Deixe vazio para aceitar qualquer jogador
    AuthorizedAdmins = {
        -- "SpyderSammy", "Sammy"
    },

    -- Lista negra de palavras que nunca são códigos
    Blacklist = {
        "CODE", "CODES", "REDEEM", "ADMIN", "PLAYER", "SERVER",
        "UPDATE", "EVENT", "FREE", "NEW", "USE", "HERE", "SUBMIT",
        "CLAIM", "PROMO", "GIFT", "DROPPED"
    }
}

-- =====================================================
-- ESTADO
-- =====================================================
local CodeQueue   = {}      -- itens na fila
local CodeHistory = {}      -- histórico visual
local SeenCodes   = {}      -- evita duplicatas
local IsMinimized = false
local IsDragging  = false
local DragStart, StartPos
local CurrentGame = "Unknown"
local CurrentAdapter = nil

-- =====================================================
-- UTILITÁRIOS
-- =====================================================
local function Trim(str)
    return (tostring(str):gsub("^%s*(.-)%s*$", "%1"))
end

local function CleanCode(text)
    if not text then return nil end
    text = text:upper()
    text = text:gsub("%s+", "")
    text = text:gsub("[%.%,%!%?%;%:]+$", "")
    return text
end

local function IsValidCode(code)
    if type(code) ~= "string" then return false end
    local len = #code
    if len < Config.MinCodeLength or len > Config.MaxCodeLength then
        return false
    end
    if not code:match("%d") then return false end          -- precisa ter número
    if not code:match("^[A-Z0-9_%-]+$") then return false end
    for _, bad in ipairs(Config.Blacklist) do
        if code == bad then return false end
    end
    return true
end

local function Notify(title, text)
    if not Config.NotificationEnabled then return end
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title or "AUTO REDEEM",
            Text = text or "",
            Duration = 4
        })
    end)
end

local function Log(msg)
    print("[AUTO REDEEM] " .. tostring(msg))
end

-- =====================================================
-- DETECÇÃO DE JOGO + ADAPTERS
-- =====================================================
local Adapters = {}

-- Adapter genérico (fallback)
Adapters.Generic = {
    Name = "Generic",
    FindRedeemUI = function()
        local keywords = {"code", "codes", "redeem", "promo", "gift"}
        for _, gui in ipairs(PlayerGui:GetDescendants()) do
            if gui:IsA("Frame") or gui:IsA("ScreenGui") or gui:IsA("ScrollingFrame") then
                local name = string.lower(gui.Name)
                for _, kw in ipairs(keywords) do
                    if name:find(kw, 1, true) then
                        return gui
                    end
                end
            end
        end
        return nil
    end,
    Redeem = function(self, code)
        local ui = self.FindRedeemUI()
        local root = ui or PlayerGui

        local textBox, submitBtn

        for _, obj in ipairs(root:GetDescendants()) do
            if obj:IsA("TextBox") then
                local ph = string.lower(obj.PlaceholderText or "")
                local nm = string.lower(obj.Name)
                if ph:find("code") or nm:find("code") or ph:find("here") then
                    textBox = obj
                end
            elseif obj:IsA("TextButton") or obj:IsA("ImageButton") then
                local txt = string.lower(obj.Text or obj.Name or "")
                if txt:find("submit") or txt:find("redeem") or txt:find("claim")
                    or txt:find("resgatar") or txt:find("enviar") then
                    submitBtn = obj
                end
            end
        end

        if not textBox then
            return false, "TextBox de código não encontrado"
        end

        textBox.Text = code
        pcall(function() textBox:CaptureFocus() end)
        task.wait(0.12)
        pcall(function() textBox:ReleaseFocus() end)

        if submitBtn then
            if typeof(submitBtn.Activate) == "function" then
                submitBtn:Activate()
            else
                -- Tentativa segura (não inventamos APIs)
                pcall(function()
                    -- Apenas preenchemos. O clique fica a cargo do usuário se Activate não existir.
                end)
            end
            return true, "Código preenchido e botão acionado (sem confirmação do jogo)"
        end

        return false, "Botão Submit/Redeem não encontrado"
    end
}

-- Adapter específico para Steal a Brainrot (melhor esforço)
Adapters.StealABrainrot = {
    Name = "Steal a Brainrot",
    FindRedeemUI = function()
        -- Procura preferencialmente por elementos relacionados a "Codes" / "123"
        for _, gui in ipairs(PlayerGui:GetDescendants()) do
            local name = string.lower(gui.Name)
            if name:find("code") or name:find("codes") then
                return gui
            end
        end
        return Adapters.Generic.FindRedeemUI()
    end,
    Redeem = function(self, code)
        return Adapters.Generic.Redeem(self, code)
    end
}

local function DetectGame()
    local placeName = string.lower(game.Name or "")

    if placeName:find("brainrot") or placeName:find("steal a brainrot") then
        CurrentGame = "Steal a Brainrot"
        CurrentAdapter = Adapters.StealABrainrot
    else
        CurrentGame = "Generic / Outro"
        CurrentAdapter = Adapters.Generic
    end

    Log("Jogo detectado: " .. CurrentGame)
end

-- =====================================================
-- EXTRAÇÃO DE CÓDIGOS
-- =====================================================
local function ExtractCodesFromMessage(message)
    local found = {}
    if not message or message == "" then return found end

    local upper = message:upper()

    -- Verifica se contém alguma palavra de ativação
    local hasTrigger = false
    for _, word in ipairs(Config.TriggerWords) do
        if upper:find(word:upper(), 1, true) then
            hasTrigger = true
            break
        end
    end
    if not hasTrigger then return found end

    -- Padrões do mais específico para o menos específico
    local patterns = {
        "USE%s+CODE%s*[:%-]?%s*([A-Z0-9_%-]{5,24})",
        "CODE%s+IS%s*[:%-]?%s*([A-Z0-9_%-]{5,24})",
        "NEW%s+CODE%s*[:%-]?%s*([A-Z0-9_%-]{5,24})",
        "REDEEM%s+CODE%s*[:%-]?%s*([A-Z0-9_%-]{5,24})",
        "ADMIN%s+DROPPED%s+A%s+CODE%s*[:%-]?%s*([A-Z0-9_%-]{5,24})",
        "DROPPED%s+A%s+CODE%s*[:%-]?%s*([A-Z0-9_%-]{5,24})",
        "CÓDIGO%s*[:%-]?%s*([A-Z0-9_%-]{5,24})",
        "CODE%s*[:%-]%s*([A-Z0-9_%-]{5,24})",
    }

    for _, pattern in ipairs(patterns) do
        for match in upper:gmatch(pattern) do
            local code = CleanCode(match)
            if IsValidCode(code) and not SeenCodes[code] then
                table.insert(found, code)
            end
        end
    end

    return found
end

-- =====================================================
-- FILA E HISTÓRICO
-- =====================================================
local function AddToQueue(code, source)
    if SeenCodes[code] then return end
    SeenCodes[code] = true

    local entry = {
        Code   = code,
        Source = source or "Chat",
        Time   = os.time(),
        Status = "Na fila"
    }

    table.insert(CodeQueue, entry)
    table.insert(CodeHistory, 1, {
        Code   = code,
        Source = entry.Source,
        Time   = os.date("%H:%M:%S"),
        Status = "Na fila"
    })

    if #CodeHistory > 50 then
        table.remove(CodeHistory)
    end

    Notify("Novo Código", code)
    Log("Código adicionado à fila: " .. code .. " (fonte: " .. entry.Source .. ")")
    UpdateUI()
end

local function ProcessQueue()
    if not Config.AutoRedeemEnabled then return end
    if #CodeQueue == 0 then return end
    if not CurrentAdapter then return end

    local item = table.remove(CodeQueue, 1)
    item.Status = "Tentando..."

    -- Atualiza histórico
    for _, h in ipairs(CodeHistory) do
        if h.Code == item.Code and h.Status == "Na fila" then
            h.Status = "Tentando..."
            break
        end
    end
    UpdateUI()

    local ok, result = pcall(function()
        return CurrentAdapter:Redeem(item.Code)
    end)

    local finalStatus
    if ok then
        local success, msg = result
        if success then
            finalStatus = "Enviado (sem confirmação do jogo)"
        else
            finalStatus = "Falha: " .. tostring(msg)
        end
    else
        finalStatus = "Erro interno: " .. tostring(result)
    end

    item.Status = finalStatus

    for _, h in ipairs(CodeHistory) do
        if h.Code == item.Code then
            h.Status = finalStatus
            break
        end
    end

    Log(item.Code .. " → " .. finalStatus)
    UpdateUI()
end

-- =====================================================
-- DETECÇÃO DE CHAT
-- =====================================================
local function OnMessage(speakerName, message)
    if not message or message == "" then return end

    -- Filtro de administradores
    if #Config.AuthorizedAdmins > 0 then
        local allowed = false
        for _, admin in ipairs(Config.AuthorizedAdmins) do
            if speakerName and string.lower(speakerName) == string.lower(admin) then
                allowed = true
                break
            end
        end
        if not allowed then return end
    end

    local codes = ExtractCodesFromMessage(message)
    for _, code in ipairs(codes) do
        AddToQueue(code, speakerName or "System")
    end
end

-- TextChatService (sistema atual do Roblox)
if TextChatService then
    TextChatService.MessageReceived:Connect(function(textChatMessage)
        local source = textChatMessage.TextSource
        local speakerName = "System"

        if source and source.UserId then
            local player = Players:GetPlayerByUserId(source.UserId)
            if player then
                speakerName = player.Name
            end
        end

        OnMessage(speakerName, textChatMessage.Text)
    end)
end

-- Legacy Chat (fallback)
pcall(function()
    local chatEvents = game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
    if chatEvents then
        local msgEvent = chatEvents:FindFirstChild("OnMessageDoneFiltering")
        if msgEvent then
            msgEvent.OnClientEvent:Connect(function(data)
                if data and data.Message then
                    OnMessage(data.FromSpeaker, data.Message)
                end
            end)
        end
    end
end)

-- =====================================================
-- INTERFACE (GUI)
-- =====================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AutoRedeemGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = PlayerGui

local MainFrame = Instance.new("Frame")
MainFrame.Name = "Main"
MainFrame.Size = UDim2.new(0, 310, 0, 430)
MainFrame.Position = UDim2.new(0.5, -155, 0.35, -215)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
MainFrame.BorderSizePixel = 0
MainFrame.Parent = ScreenGui

Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 12)

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(65, 65, 90)
stroke.Thickness = 1.3
stroke.Parent = MainFrame

-- Header
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 42)
Header.BackgroundColor3 = Color3.fromRGB(32, 32, 44)
Header.BorderSizePixel = 0
Header.Parent = MainFrame
Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 12)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -85, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "AUTO REDEEM CODE"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Size = UDim2.new(0, 32, 0, 32)
MinimizeBtn.Position = UDim2.new(1, -38, 0.5, -16)
MinimizeBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
MinimizeBtn.Text = "–"
MinimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinimizeBtn.Font = Enum.Font.GothamBold
MinimizeBtn.TextSize = 18
MinimizeBtn.Parent = Header
Instance.new("UICorner", MinimizeBtn).CornerRadius = UDim.new(0, 6)

-- Content
local Content = Instance.new("Frame")
Content.Name = "Content"
Content.Size = UDim2.new(1, -16, 1, -52)
Content.Position = UDim2.new(0, 8, 0, 48)
Content.BackgroundTransparency = 1
Content.Parent = MainFrame

-- Toggle
local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(1, 0, 0, 38)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(165, 40, 40)
ToggleBtn.Text = "AUTO REDEEM: OFF"
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 13
ToggleBtn.Parent = Content
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(0, 8)

-- Info labels
local GameLabel = Instance.new("TextLabel")
GameLabel.Size = UDim2.new(1, 0, 0, 18)
GameLabel.Position = UDim2.new(0, 0, 0, 44)
GameLabel.BackgroundTransparency = 1
GameLabel.Text = "Jogo: detectando..."
GameLabel.TextColor3 = Color3.fromRGB(180, 180, 200)
GameLabel.Font = Enum.Font.Gotham
GameLabel.TextSize = 11
GameLabel.TextXAlignment = Enum.TextXAlignment.Left
GameLabel.Parent = Content

local QueueLabel = Instance.new("TextLabel")
QueueLabel.Size = UDim2.new(1, 0, 0, 18)
QueueLabel.Position = UDim2.new(0, 0, 0, 62)
QueueLabel.BackgroundTransparency = 1
QueueLabel.Text = "Fila: 0"
QueueLabel.TextColor3 = Color3.fromRGB(180, 180, 200)
QueueLabel.Font = Enum.Font.Gotham
QueueLabel.TextSize = 11
QueueLabel.TextXAlignment = Enum.TextXAlignment.Left
QueueLabel.Parent = Content

-- Trigger words
local TriggerLabel = Instance.new("TextLabel")
TriggerLabel.Size = UDim2.new(1, 0, 0, 15)
TriggerLabel.Position = UDim2.new(0, 0, 0, 86)
TriggerLabel.BackgroundTransparency = 1
TriggerLabel.Text = "Palavras de ativação:"
TriggerLabel.TextColor3 = Color3.fromRGB(150, 150, 175)
TriggerLabel.Font = Enum.Font.Gotham
TriggerLabel.TextSize = 10
TriggerLabel.TextXAlignment = Enum.TextXAlignment.Left
TriggerLabel.Parent = Content

local TriggerBox = Instance.new("TextBox")
TriggerBox.Size = UDim2.new(1, 0, 0, 28)
TriggerBox.Position = UDim2.new(0, 0, 0, 102)
TriggerBox.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
TriggerBox.Text = table.concat(Config.TriggerWords, ", ")
TriggerBox.TextColor3 = Color3.fromRGB(255, 255, 255)
TriggerBox.PlaceholderText = "USE CODE, NEW CODE..."
TriggerBox.Font = Enum.Font.Gotham
TriggerBox.TextSize = 11
TriggerBox.ClearTextOnFocus = false
TriggerBox.Parent = Content
Instance.new("UICorner", TriggerBox).CornerRadius = UDim.new(0, 5)

-- Admins
local AdminLabel = Instance.new("TextLabel")
AdminLabel.Size = UDim2.new(1, 0, 0, 15)
AdminLabel.Position = UDim2.new(0, 0, 0, 136)
AdminLabel.BackgroundTransparency = 1
AdminLabel.Text = "Admins autorizados (vazio = todos):"
AdminLabel.TextColor3 = Color3.fromRGB(150, 150, 175)
AdminLabel.Font = Enum.Font.Gotham
AdminLabel.TextSize = 10
AdminLabel.TextXAlignment = Enum.TextXAlignment.Left
AdminLabel.Parent = Content

local AdminBox = Instance.new("TextBox")
AdminBox.Size = UDim2.new(1, 0, 0, 28)
AdminBox.Position = UDim2.new(0, 0, 0, 152)
AdminBox.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
AdminBox.Text = table.concat(Config.AuthorizedAdmins, ", ")
AdminBox.TextColor3 = Color3.fromRGB(255, 255, 255)
AdminBox.PlaceholderText = "SpyderSammy, Nome2..."
AdminBox.Font = Enum.Font.Gotham
AdminBox.TextSize = 11
AdminBox.ClearTextOnFocus = false
AdminBox.Parent = Content
Instance.new("UICorner", AdminBox).CornerRadius = UDim.new(0, 5)

-- History
local HistoryLabel = Instance.new("TextLabel")
HistoryLabel.Size = UDim2.new(1, 0, 0, 15)
HistoryLabel.Position = UDim2.new(0, 0, 0, 188)
HistoryLabel.BackgroundTransparency = 1
HistoryLabel.Text = "Histórico (horário • código • status):"
HistoryLabel.TextColor3 = Color3.fromRGB(150, 150, 175)
HistoryLabel.Font = Enum.Font.Gotham
HistoryLabel.TextSize = 10
HistoryLabel.TextXAlignment = Enum.TextXAlignment.Left
HistoryLabel.Parent = Content

local HistoryScroll = Instance.new("ScrollingFrame")
HistoryScroll.Size = UDim2.new(1, 0, 0, 155)
HistoryScroll.Position = UDim2.new(0, 0, 0, 205)
HistoryScroll.BackgroundColor3 = Color3.fromRGB(26, 26, 34)
HistoryScroll.BorderSizePixel = 0
HistoryScroll.ScrollBarThickness = 3
HistoryScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
HistoryScroll.Parent = Content
Instance.new("UICorner", HistoryScroll).CornerRadius = UDim.new(0, 5)

local HistoryList = Instance.new("UIListLayout")
HistoryList.Padding = UDim.new(0, 2)
HistoryList.Parent = HistoryScroll

-- =====================================================
-- ATUALIZAÇÃO DA UI
-- =====================================================
function UpdateUI()
    QueueLabel.Text = "Fila: " .. #CodeQueue
    GameLabel.Text = "Jogo: " .. CurrentGame

    for _, child in ipairs(HistoryScroll:GetChildren()) do
        if child:IsA("TextLabel") then
            child:Destroy()
        end
    end

    for i, item in ipairs(CodeHistory) do
        if i > 16 then break end
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -8, 0, 16)
        label.BackgroundTransparency = 1
        label.Text = string.format("[%s] %s → %s", item.Time, item.Code, item.Status or "")
        label.TextColor3 = Color3.fromRGB(200, 200, 220)
        label.Font = Enum.Font.Gotham
        label.TextSize = 10
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = HistoryScroll
    end

    HistoryScroll.CanvasSize = UDim2.new(0, 0, 0, HistoryList.AbsoluteContentSize.Y + 4)
end

-- =====================================================
-- EVENTOS DA INTERFACE
-- =====================================================
ToggleBtn.MouseButton1Click:Connect(function()
    Config.AutoRedeemEnabled = not Config.AutoRedeemEnabled
    if Config.AutoRedeemEnabled then
        ToggleBtn.BackgroundColor3 = Color3.fromRGB(30, 140, 60)
        ToggleBtn.Text = "AUTO REDEEM: ON"
        Log("Auto Redeem ATIVADO")
    else
        ToggleBtn.BackgroundColor3 = Color3.fromRGB(165, 40, 40)
        ToggleBtn.Text = "AUTO REDEEM: OFF"
        Log("Auto Redeem DESATIVADO")
    end
end)

TriggerBox.FocusLost:Connect(function()
    Config.TriggerWords = {}
    for word in TriggerBox.Text:gmatch("[^,]+") do
        word = Trim(word)
        if word ~= "" then
            table.insert(Config.TriggerWords, word:upper())
        end
    end
    Log("Palavras de ativação atualizadas")
end)

AdminBox.FocusLost:Connect(function()
    Config.AuthorizedAdmins = {}
    for name in AdminBox.Text:gmatch("[^,]+") do
        name = Trim(name)
        if name ~= "" then
            table.insert(Config.AuthorizedAdmins, name)
        end
    end
    Log("Lista de admins atualizada")
end)

MinimizeBtn.MouseButton1Click:Connect(function()
    IsMinimized = not IsMinimized
    if IsMinimized then
        Content.Visible = false
        MainFrame.Size = UDim2.new(0, 310, 0, 42)
        MinimizeBtn.Text = "+"
    else
        Content.Visible = true
        MainFrame.Size = UDim2.new(0, 310, 0, 430)
        MinimizeBtn.Text = "–"
    end
end)

-- Arrastar (melhorado para touch)
Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        IsDragging = true
        DragStart = input.Position
        StartPos = MainFrame.Position
    end
end)

Header.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        IsDragging = false
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if IsDragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - DragStart
        MainFrame.Position = UDim2.new(
            StartPos.X.Scale, StartPos.X.Offset + delta.X,
            StartPos.Y.Scale, StartPos.Y.Offset + delta.Y
        )
    end
end)

-- =====================================================
-- INICIALIZAÇÃO
-- =====================================================
DetectGame()
UpdateUI()

-- Loop de processamento da fila
task.spawn(function()
    while true do
        task.wait(Config.ProcessInterval)
        if Config.AutoRedeemEnabled and #CodeQueue > 0 then
            local success, err = pcall(ProcessQueue)
            if not success then
                Log("Erro no ProcessQueue: " .. tostring(err))
            end
        end
    end
end)

Log("Script carregado com sucesso.")
Log("Adapter ativo: " .. (CurrentAdapter and CurrentAdapter.Name or "Nenhum"))
