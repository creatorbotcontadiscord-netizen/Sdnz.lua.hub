--[[
╔══════════════════════════════════════════════════════════════════════╗
║                         JEFFZIN HUB 3.1                              ║
║                    Universal Roblox UI (Luau)                       ║
╠══════════════════════════════════════════════════════════════════════╣
║ INSTALAÇÃO                                                            ║
║ 1) Este é um LocalScript para StarterPlayer > StarterPlayerScripts.   ║
║ 2) Envie a imagem do hub para o Roblox Creator Dashboard.              ║
║ 3) Troque IMAGE_ASSET_ID pelo ID publicado: rbxassetid://123456789.   ║
║    Sem ID, o painel mostra o logotipo JZ de reserva.                   ║
║ 4) Teste primeiro no Roblox Studio.                                   ║
║ 5) Para MM2 no seu próprio jogo, defina Player atributo JeffzinRole.    ║
║    Valores: Sheriff, Murderer, Hero ou Innocent.                       ║
║ 6) Ferramentas Dev só rodam no Studio ou no jogo criado por você.       ║
║ 7) O ESP usa Highlight Occluded; não mostra através de paredes.        ║
║                                                                      ║
║ COMPATIBILIDADE                                                       ║
║ O script identifica a experiência por game.PlaceId.                  ║
║ PlaceIds suportados:                                                  ║
║   Steal a Brainrot          109983668079237                            ║
║   Brookhaven RP             4924922222                                  ║
║   Murder Mystery 2          142823291                                   ║
║   Natural Disaster Survival 189707                                      ║
║                                                                      ║
║ Este hub oferece interface, diagnósticos e módulos de depuração.      ║
║ O depurador de objetos funciona apenas no Studio/experiência própria  ║
║ e usa a tag CollectionService "JeffzinDebugTarget".                   ║
║ ESP/chams de papéis só funcionam no Studio ou em experiência própria.║
║ Os papéis vêm de atributos definidos pelo servidor do seu jogo.        ║
║ Não contém troll, kill, fling, bypass, anti-ban ou anti-kick.          ║
╚══════════════════════════════════════════════════════════════════════╝
]]

--// SERVICES
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local Stats = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

--// USER CONFIGURATION
local HUB_NAME = "JEFFZIN HUB"
local HUB_VERSION = "3.1.0"
-- Links externos (https://...) não funcionam como imagem de UI no Roblox.
-- Faça upload da imagem ao Roblox e coloque abaixo o ID retornado.
local IMAGE_ASSET_ID = "rbxassetid://COLOQUE_SEU_ID_AQUI"
-- A imagem só aparece depois que você colocar um ID publicado no Roblox.
local HAS_CUSTOM_IMAGE = IMAGE_ASSET_ID:match("%d+") ~= nil
local DEBUG_TAG = "JeffzinDebugTarget"
local ENABLE_CREATOR_DEBUG = true -- O debug ainda exige Studio ou propriedade da experiência.
local STARTING_FOV = 70
local MIN_FOV = 50
local MAX_FOV = 100

-- PlaceIds conferidos nas páginas públicas das experiências.
local GAMES = {
    [109983668079237] = {
        Name = "Steal a Brainrot",
        Subtitle = "Painel de diagnóstico e ferramentas locais",
        Tabs = {"Início", "Jogador", "Câmera", "Treinamento", "Depurador", "Configurações"}
    },
    [4924922222] = {
        Name = "Brookhaven RP",
        Subtitle = "Ferramentas de avatar e roleplay",
        Tabs = {"Início", "Jogadores (Dev)", "Avatar", "Veículos", "Casa / Roleplay", "Câmera", "Configurações"}
    },
    [142823291] = {
        Name = "Murder Mystery 2",
        Subtitle = "Diagnóstico e treinamento local",
        Tabs = {"Início", "Papéis (Dev)", "Treinamento", "Câmera", "Depurador", "Configurações"}
    },
    [189707] = {
        Name = "Natural Disaster Survival",
        Subtitle = "Diagnóstico e ferramentas de sobrevivência",
        Tabs = {"Início", "Sobrevivência", "Jogador", "Câmera", "Depurador", "Configurações"}
    }
}

local GameInfo = GAMES[game.PlaceId]
local IsCompatible = GameInfo ~= nil

--// THEME
local Theme = {
    Background = Color3.fromRGB(12, 13, 17),
    Panel = Color3.fromRGB(22, 24, 30),
    PanelAlt = Color3.fromRGB(30, 32, 40),
    PanelHover = Color3.fromRGB(42, 44, 54),
    Text = Color3.fromRGB(245, 246, 250),
    Muted = Color3.fromRGB(157, 161, 174),
    Accent = Color3.fromRGB(229, 48, 62),
    AccentDark = Color3.fromRGB(108, 24, 34),
    Green = Color3.fromRGB(75, 205, 132),
    Yellow = Color3.fromRGB(241, 190, 75),
    Red = Color3.fromRGB(235, 73, 78)
}

local State = {
    SelectedTab = "Início",
    Minimized = false,
    BackgroundEnabled = true,
    OverlayEnabled = true,
    CameraFOV = STARTING_FOV,
    OriginalFOV = nil,
    OriginalBrightness = Lighting.Brightness,
    OriginalClockTime = Lighting.ClockTime,
    BrightnessBoost = false,
    DebugEnabled = false,
    FPS = 0,
    FPSFrames = 0,
    FPSElapsed = 0,
    UIAlpha = 0.18,
    UIScale = 1,
    Connections = {},
    DebugHighlights = {},
    DebugBillboards = {},
    PlayerDebugHighlights = {},
    PlayerDebugBillboards = {},
    RoleDebugHighlights = {},
    RoleDebugBillboards = {},
    PlayerDebugEnabled = false,
    RoleFilters = {Sheriff = false, Murderer = false, Hero = false, Innocent = false},
    RoleAttributeName = "JeffzinRole",
    RoleSignalsConnected = false,
    PlayerSignalsConnected = false,
    SelectedPlayer = nil,
    ToastToken = 0,
    Destroyed = false
}

local function trackConnection(connection)
    table.insert(State.Connections, connection)
    return connection
end

local function disconnectAll()
    for _, connection in ipairs(State.Connections) do
        if connection and connection.Connected then
            connection:Disconnect()
        end
    end
    table.clear(State.Connections)
end

--// SMALL UI HELPERS
local function New(className, parent, properties)
    local object = Instance.new(className)
    for property, value in pairs(properties or {}) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local function Round(object, radius)
    New("UICorner", object, {CornerRadius = UDim.new(0, radius or 10)})
end

local function Outline(object, color, thickness, transparency)
    return New("UIStroke", object, {
        Color = color or Theme.Accent,
        Thickness = thickness or 1,
        Transparency = transparency or 0
    })
end

local function Pad(object, left, right, top, bottom)
    New("UIPadding", object, {
        PaddingLeft = UDim.new(0, left or 10),
        PaddingRight = UDim.new(0, right or 10),
        PaddingTop = UDim.new(0, top or 10),
        PaddingBottom = UDim.new(0, bottom or 10)
    })
end

local function PlayTween(object, duration, properties, style)
    if not object or not object.Parent then return nil end
    local info = TweenInfo.new(duration or 0.16, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local animation = TweenService:Create(object, info, properties)
    animation:Play()
    return animation
end

local function FormatNumber(value, decimals)
    if type(value) ~= "number" then return tostring(value) end
    return string.format("%0." .. tostring(decimals or 0) .. "f", value)
end

local function GetHumanoid()
    local character = LocalPlayer.Character
    if not character then return nil end
    return character:FindFirstChildOfClass("Humanoid")
end

local function GetRoot()
    local character = LocalPlayer.Character
    if not character then return nil end
    return character:FindFirstChild("HumanoidRootPart")
end

local function GetCamera()
    return workspace.CurrentCamera
end

local function CanUseDeveloperTools()
    if not ENABLE_CREATOR_DEBUG then return false end
    if RunService:IsStudio() then return true end
    return game.CreatorType == Enum.CreatorType.User and game.CreatorId == LocalPlayer.UserId
end

--// REMOVE OLD COPY
local oldGui = PlayerGui:FindFirstChild("JeffzinHubV2")
if oldGui then oldGui:Destroy() end

--// MAIN SCREEN GUI
local Screen = New("ScreenGui", PlayerGui, {
    Name = "JeffzinHubV2",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 80,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
})

local Main = New("Frame", Screen, {
    Name = "MainPanel",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.new(0.84, 0, 0.80, 0),
    BackgroundColor3 = Theme.Background,
    BackgroundTransparency = 0.04,
    BorderSizePixel = 0,
    ClipsDescendants = true
})
Round(Main, 17)
Outline(Main, Theme.Accent, 1.5, 0.18)
New("UISizeConstraint", Main, {
    MinSize = Vector2.new(310, 300),
    MaxSize = Vector2.new(840, 680)
})

local MainScale = New("UIScale", Main, {Scale = State.UIScale})

local BackgroundImage = New("ImageLabel", Main, {
    Name = "CustomBackground",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Image = HAS_CUSTOM_IMAGE and IMAGE_ASSET_ID or "",
    ImageTransparency = 0.76,
    ScaleType = Enum.ScaleType.Crop,
    ZIndex = 0
})
Round(BackgroundImage, 17)
-- Fundo de reserva para não deixar o painel vazio enquanto a imagem não é enviada.
if not HAS_CUSTOM_IMAGE then
    local fallbackGlow = New("Frame", Main, {
        Name = "FallbackRedGlow",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.new(0.55, 0, 1, 0),
        BackgroundColor3 = Theme.AccentDark,
        BackgroundTransparency = 0.72,
        BorderSizePixel = 0,
        ZIndex = 0
    })
    New("UIGradient", fallbackGlow, {
        Rotation = 0,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0.15)
        })
    })
end

local Overlay = New("Frame", Main, {
    Name = "DarkOverlay",
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Theme.Background,
    BackgroundTransparency = State.UIAlpha,
    BorderSizePixel = 0,
    ZIndex = 1
})
Round(Overlay, 17)

local Content = New("Frame", Main, {
    Name = "Content",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    ZIndex = 2
})

--// HEADER
local Header = New("Frame", Content, {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 58),
    BackgroundColor3 = Theme.Panel,
    BackgroundTransparency = 0.08,
    BorderSizePixel = 0,
    ZIndex = 3
})
Round(Header, 15)

local Logo = New("ImageLabel", Header, {
    Name = "HubLogo",
    Position = UDim2.fromOffset(9, 8),
    Size = UDim2.fromOffset(42, 42),
    BackgroundColor3 = Theme.PanelAlt,
    Image = HAS_CUSTOM_IMAGE and IMAGE_ASSET_ID or "",
    ScaleType = Enum.ScaleType.Crop,
    ZIndex = 4
})
Round(Logo, 10)
Outline(Logo, Theme.Accent, 1, 0.25)
local LogoFallback = New("TextLabel", Logo, {
    Name = "LogoFallback",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Text = HAS_CUSTOM_IMAGE and "" or "JZ",
    TextColor3 = Theme.Text,
    TextSize = 17,
    Font = Enum.Font.GothamBlack,
    ZIndex = 5
})

New("TextLabel", Header, {
    Position = UDim2.fromOffset(60, 6),
    Size = UDim2.new(0.46, 0, 0, 25),
    BackgroundTransparency = 1,
    Text = HUB_NAME,
    TextColor3 = Theme.Text,
    TextSize = 17,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 4
})

local GameSubtitle = New("TextLabel", Header, {
    Position = UDim2.fromOffset(61, 30),
    Size = UDim2.new(0.52, 0, 0, 17),
    BackgroundTransparency = 1,
    Text = GameInfo and GameInfo.Name or "Experiência não reconhecida",
    TextColor3 = Theme.Muted,
    TextSize = 10,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 4
})

local FPSLabel = New("TextLabel", Header, {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -126, 0.5, 0),
    Size = UDim2.fromOffset(55, 26),
    BackgroundTransparency = 1,
    Text = "-- FPS",
    TextColor3 = Theme.Green,
    TextSize = 10,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Right,
    ZIndex = 4
})

local MinimizeButton = New("TextButton", Header, {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -49, 0.5, 0),
    Size = UDim2.fromOffset(34, 34),
    BackgroundColor3 = Theme.PanelAlt,
    Text = "—",
    TextColor3 = Theme.Text,
    TextSize = 20,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    ZIndex = 5
})
Round(MinimizeButton, 9)

local CloseButton = New("TextButton", Header, {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -9, 0.5, 0),
    Size = UDim2.fromOffset(34, 34),
    BackgroundColor3 = Theme.AccentDark,
    Text = "×",
    TextColor3 = Theme.Text,
    TextSize = 23,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    ZIndex = 5
})
Round(CloseButton, 9)

--// BODY / SIDEBAR / PAGE
local Body = New("Frame", Content, {
    Position = UDim2.fromOffset(0, 66),
    Size = UDim2.new(1, 0, 1, -72),
    BackgroundTransparency = 1,
    ZIndex = 3
})

local Sidebar = New("ScrollingFrame", Body, {
    Name = "Sidebar",
    Position = UDim2.fromOffset(9, 0),
    Size = UDim2.new(0, 142, 1, 0),
    BackgroundColor3 = Theme.Panel,
    BackgroundTransparency = 0.06,
    BorderSizePixel = 0,
    ScrollBarThickness = 2,
    ScrollBarImageColor3 = Theme.Accent,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(),
    ZIndex = 4
})
Round(Sidebar, 12)
Pad(Sidebar, 7, 7, 8, 8)
local SidebarLayout = New("UIListLayout", Sidebar, {
    Padding = UDim.new(0, 7),
    SortOrder = Enum.SortOrder.LayoutOrder
})

local Page = New("ScrollingFrame", Body, {
    Name = "PageContent",
    Position = UDim2.new(0, 159, 0, 0),
    Size = UDim2.new(1, -168, 1, 0),
    BackgroundColor3 = Theme.Panel,
    BackgroundTransparency = 0.06,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Theme.Accent,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(),
    ZIndex = 4
})
Round(Page, 12)
Pad(Page, 12, 12, 12, 14)
local PageLayout = New("UIListLayout", Page, {
    Padding = UDim.new(0, 9),
    SortOrder = Enum.SortOrder.LayoutOrder
})

--// FOOTER
local Footer = New("TextLabel", Content, {
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.new(0, 12, 1, -2),
    Size = UDim2.new(1, -24, 0, 12),
    BackgroundTransparency = 1,
    Text = "JEFFZIN HUB  •  " .. HUB_VERSION .. "  •  " .. (IsCompatible and "COMPATÍVEL" or "NÃO COMPATÍVEL"),
    TextColor3 = Theme.Muted,
    TextSize = 8,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Right,
    ZIndex = 5
})

--// TOAST NOTIFICATIONS
local Toast = New("TextLabel", Screen, {
    Name = "Toast",
    AnchorPoint = Vector2.new(0.5, 1),
    Position = UDim2.new(0.5, 0, 1, -17),
    Size = UDim2.new(0, 290, 0, 39),
    BackgroundColor3 = Theme.PanelAlt,
    BackgroundTransparency = 0.04,
    Text = "",
    TextColor3 = Theme.Text,
    TextSize = 12,
    Font = Enum.Font.GothamSemibold,
    Visible = false,
    ZIndex = 40
})
Round(Toast, 10)
Outline(Toast, Theme.Accent, 1, 0.20)

local function Notify(message, duration)
    if State.Destroyed or not Toast.Parent then return end
    State.ToastToken += 1
    local token = State.ToastToken
    Toast.Text = tostring(message)
    Toast.TextTransparency = 0
    Toast.Visible = true
    Toast.BackgroundTransparency = 0.04
    task.delay(duration or 2.3, function()
        if token == State.ToastToken and Toast.Parent then
            PlayTween(Toast, 0.2, {TextTransparency = 1, BackgroundTransparency = 1})
            task.wait(0.22)
            if token == State.ToastToken and Toast.Parent then
                Toast.Visible = false
                Toast.TextTransparency = 0
            end
        end
    end)
end

--// COMPONENTS FOR PAGES
local function ClearPage()
    for _, child in ipairs(Page:GetChildren()) do
        if child:IsA("GuiObject") and child ~= PageLayout then
            child:Destroy()
        end
    end
    Page.CanvasPosition = Vector2.zero
end

local function SectionTitle(text)
    return New("TextLabel", Page, {
        Size = UDim2.new(1, -3, 0, 28),
        BackgroundTransparency = 1,
        Text = string.upper(text),
        TextColor3 = Theme.Text,
        TextSize = 14,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left
    })
end

local function InfoCard(title, detail, accentColor)
    local card = New("Frame", Page, {
        Size = UDim2.new(1, -3, 0, 59),
        BackgroundColor3 = Theme.PanelAlt,
        BorderSizePixel = 0
    })
    Round(card, 9)
    New("Frame", card, {
        Size = UDim2.new(0, 3, 1, -16),
        Position = UDim2.fromOffset(0, 8),
        BackgroundColor3 = accentColor or Theme.Accent,
        BorderSizePixel = 0
    })
    New("TextLabel", card, {
        Position = UDim2.fromOffset(12, 7),
        Size = UDim2.new(1, -22, 0, 20),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = Theme.Text,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    New("TextLabel", card, {
        Position = UDim2.fromOffset(12, 30),
        Size = UDim2.new(1, -22, 0, 19),
        BackgroundTransparency = 1,
        Text = detail,
        TextColor3 = Theme.Muted,
        TextSize = 10,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    return card
end

local function ActionButton(title, description, callback)
    local button = New("TextButton", Page, {
        Size = UDim2.new(1, -3, 0, 57),
        BackgroundColor3 = Theme.PanelAlt,
        Text = "",
        AutoButtonColor = false,
        BorderSizePixel = 0
    })
    Round(button, 9)
    local titleLabel = New("TextLabel", button, {
        Position = UDim2.fromOffset(11, 6),
        Size = UDim2.new(1, -34, 0, 21),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = Theme.Text,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    New("TextLabel", button, {
        Position = UDim2.fromOffset(11, 29),
        Size = UDim2.new(1, -35, 0, 18),
        BackgroundTransparency = 1,
        Text = description,
        TextColor3 = Theme.Muted,
        TextSize = 10,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    New("TextLabel", button, {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(18, 22),
        BackgroundTransparency = 1,
        Text = "›",
        TextColor3 = Theme.Accent,
        TextSize = 24,
        Font = Enum.Font.GothamBold
    })
    button.Activated:Connect(function()
        PlayTween(button, 0.10, {BackgroundColor3 = Theme.PanelHover})
        task.delay(0.13, function()
            if button.Parent then PlayTween(button, 0.14, {BackgroundColor3 = Theme.PanelAlt}) end
        end)
        if callback then
            local success, err = pcall(callback)
            if not success then
                warn("[JEFFZIN HUB] " .. tostring(err))
                Notify("Não foi possível concluir esta ação")
            end
        end
    end)
    return button
end

local function ToggleRow(title, description, initialValue, callback)
    local value = initialValue == true
    local row = New("Frame", Page, {
        Size = UDim2.new(1, -3, 0, 59),
        BackgroundColor3 = Theme.PanelAlt,
        BorderSizePixel = 0
    })
    Round(row, 9)
    New("TextLabel", row, {
        Position = UDim2.fromOffset(11, 7),
        Size = UDim2.new(1, -83, 0, 20),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = Theme.Text,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    New("TextLabel", row, {
        Position = UDim2.fromOffset(11, 30),
        Size = UDim2.new(1, -83, 0, 18),
        BackgroundTransparency = 1,
        Text = description,
        TextColor3 = Theme.Muted,
        TextSize = 10,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    local switch = New("TextButton", row, {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(44, 25),
        BackgroundColor3 = value and Theme.Accent or Color3.fromRGB(73, 76, 85),
        Text = "",
        AutoButtonColor = false
    })
    Round(switch, 20)
    local knob = New("Frame", switch, {
        Position = value and UDim2.new(1, -22, 0, 3) or UDim2.fromOffset(3, 3),
        Size = UDim2.fromOffset(19, 19),
        BackgroundColor3 = Theme.Text,
        BorderSizePixel = 0
    })
    Round(knob, 20)

    local function update()
        PlayTween(switch, 0.13, {BackgroundColor3 = value and Theme.Accent or Color3.fromRGB(73, 76, 85)})
        PlayTween(knob, 0.13, {Position = value and UDim2.new(1, -22, 0, 3) or UDim2.fromOffset(3, 3)})
        if callback then callback(value) end
    end
    switch.Activated:Connect(function()
        value = not value
        update()
    end)
    return function() return value end
end

local function ValueButton(title, detail, buttonText, callback)
    local row = New("Frame", Page, {
        Size = UDim2.new(1, -3, 0, 58),
        BackgroundColor3 = Theme.PanelAlt,
        BorderSizePixel = 0
    })
    Round(row, 9)
    New("TextLabel", row, {
        Position = UDim2.fromOffset(11, 7),
        Size = UDim2.new(1, -100, 0, 20),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = Theme.Text,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    New("TextLabel", row, {
        Position = UDim2.fromOffset(11, 30),
        Size = UDim2.new(1, -100, 0, 17),
        BackgroundTransparency = 1,
        Text = detail,
        TextColor3 = Theme.Muted,
        TextSize = 10,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    local action = New("TextButton", row, {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -9, 0.5, 0),
        Size = UDim2.fromOffset(73, 32),
        BackgroundColor3 = Theme.AccentDark,
        Text = buttonText,
        TextColor3 = Theme.Text,
        TextSize = 10,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false
    })
    Round(action, 8)
    action.Activated:Connect(function()
        if callback then callback() end
    end)
    return action
end

--// CAMERA SETTINGS
local function SetFOV(value)
    local camera = GetCamera()
    if not camera then
        Notify("Câmera ainda não disponível")
        return
    end
    State.CameraFOV = math.clamp(value, MIN_FOV, MAX_FOV)
    camera.FieldOfView = State.CameraFOV
    Notify("Campo de visão: " .. tostring(State.CameraFOV))
end

local function RestoreCamera()
    local camera = GetCamera()
    if camera then
        camera.FieldOfView = State.OriginalFOV or STARTING_FOV
    end
    State.CameraFOV = State.OriginalFOV or STARTING_FOV
    Notify("Câmera restaurada")
end

--// PLAYER DIAGNOSTICS
local function CharacterDetails()
    local humanoid = GetHumanoid()
    local root = GetRoot()
    if not humanoid then
        Notify("Personagem ainda não carregado")
        return
    end
    local health = math.floor(humanoid.Health + 0.5)
    local maxHealth = math.floor(humanoid.MaxHealth + 0.5)
    local speed = FormatNumber(humanoid.WalkSpeed, 1)
    local position = root and root.Position or Vector3.zero
    Notify("HP " .. health .. "/" .. maxHealth .. " • Velocidade " .. speed)
    print("[JEFFZIN HUB] Posição local:", position)
end

local function CheckSeat()
    local humanoid = GetHumanoid()
    if not humanoid then
        Notify("Personagem não carregado")
        return
    end
    local seat = humanoid.SeatPart
    if seat then
        Notify("Ocupando: " .. seat.Name)
    else
        Notify("Você não está sentado")
    end
end

--// DEBUG VISUALIZER: ONLY TAGGED OBJECTS IN OWN/STUDIO EXPERIENCES
local function ClearDebugVisuals()
    for _, object in ipairs(State.DebugHighlights) do
        if object and object.Parent then object:Destroy() end
    end
    for _, object in ipairs(State.DebugBillboards) do
        if object and object.Parent then object:Destroy() end
    end
    table.clear(State.DebugHighlights)
    table.clear(State.DebugBillboards)
end

local function RefreshDebugVisuals()
    ClearDebugVisuals()
    if not CanUseDeveloperTools() then
        Notify("Depurador disponível apenas no Studio ou na sua experiência")
        return 0
    end

    local tagged = CollectionService:GetTagged(DEBUG_TAG)
    local count = 0
    for _, target in ipairs(tagged) do
        if target and target:IsDescendantOf(workspace) then
            local adornment = target:IsA("Model") or target:IsA("BasePart")
            if adornment then
                local highlight = Instance.new("Highlight")
                highlight.Name = "JeffzinDebugHighlight"
                highlight.Adornee = target
                highlight.FillColor = Theme.Accent
                highlight.OutlineColor = Theme.Text
                highlight.FillTransparency = 0.78
                highlight.OutlineTransparency = 0.08
                highlight.DepthMode = Enum.HighlightDepthMode.Occluded
                highlight.Parent = target
                table.insert(State.DebugHighlights, highlight)
                count += 1
            end
        end
    end
    return count
end

local function DebugPage()
    SectionTitle("DEPURADOR DA SUA EXPERIÊNCIA")
    if not CanUseDeveloperTools() then
        InfoCard("Acesso limitado", "Disponível no Studio ou no jogo que você criou", Theme.Yellow)
        InfoCard("Como funciona", "Marque objetos com a tag " .. DEBUG_TAG, Theme.Yellow)
        return
    end
    InfoCard("Tag de depuração", DEBUG_TAG)
    InfoCard("Escopo", "Somente objetos marcados no seu próprio mapa")
    ToggleRow("Realçar objetos marcados", "Cria contornos nos objetos com a tag acima", State.DebugEnabled, function(enabled)
        State.DebugEnabled = enabled
        if enabled then
            local count = RefreshDebugVisuals()
            Notify("Objetos marcados: " .. tostring(count))
        else
            ClearDebugVisuals()
            Notify("Visualização de depuração desligada")
        end
    end)
    ActionButton("Atualizar objetos", "Procura novamente a tag no Workspace", function()
        local count = RefreshDebugVisuals()
        State.DebugEnabled = true
        Notify("Depurador atualizado: " .. tostring(count) .. " objeto(s)")
    end)
    ActionButton("Limpar contornos", "Remove os destaques criados pelo hub", function()
        ClearDebugVisuals()
        State.DebugEnabled = false
        Notify("Contornos removidos")
    end)
end


--// GAME-SPECIFIC DEVELOPER VISUALS
-- These tools are limited to Studio or an experience created by the local user.
-- Role labels are read ONLY from the explicit, server-replicated JeffzinRole attribute.
-- No role is inferred from hidden game state or from third-party game internals.

local ROLE_STYLES = {
    Sheriff = {Label = "SHERIFF", Color = Color3.fromRGB(70, 155, 255)},
    Murderer = {Label = "MURDERER", Color = Color3.fromRGB(245, 65, 75)},
    Hero = {Label = "HERO", Color = Color3.fromRGB(255, 205, 65)},
    Innocent = {Label = "INNOCENT", Color = Color3.fromRGB(75, 210, 130)}
}

local function CanUseGameDebug()
    return IsCompatible and CanUseDeveloperTools()
end

local function DestroyList(list)
    for _, object in ipairs(list) do
        if object and object.Parent then
            object:Destroy()
        end
    end
    table.clear(list)
end

local function ClearRoleVisuals()
    DestroyList(State.RoleDebugHighlights)
    DestroyList(State.RoleDebugBillboards)
end

local function ClearPlayerVisuals()
    DestroyList(State.PlayerDebugHighlights)
    DestroyList(State.PlayerDebugBillboards)
end

local function GetJeffzinRole(targetPlayer)
    if not targetPlayer then return nil end
    local value = targetPlayer:GetAttribute(State.RoleAttributeName)
    if value == nil and targetPlayer.Character then
        value = targetPlayer.Character:GetAttribute(State.RoleAttributeName)
    end
    if type(value) ~= "string" then return nil end

    local normalized = string.lower(string.gsub(value, "%s+", ""))
    local aliases = {
        sheriff = "Sheriff",
        murderer = "Murderer",
        murder = "Murderer",
        hero = "Hero",
        innocent = "Innocent",
        innocents = "Innocent"
    }
    return aliases[normalized]
end

local function AddCharacterHighlight(targetCharacter, roleStyle, nameText, highlightList, billboardList)
    if not targetCharacter or not targetCharacter.Parent then return false end
    local adorneePart = targetCharacter:FindFirstChild("Head")
        or targetCharacter:FindFirstChild("HumanoidRootPart")
    if not adorneePart then return false end

    local highlight = Instance.new("Highlight")
    highlight.Name = "JeffzinHub_DebugHighlight"
    highlight.Adornee = targetCharacter
    highlight.FillColor = roleStyle.Color
    highlight.OutlineColor = roleStyle.Color
    highlight.FillTransparency = 0.56
    highlight.OutlineTransparency = 0.05
    -- Occluded keeps the visual fair and readable; it does not reveal through walls.
    highlight.DepthMode = Enum.HighlightDepthMode.Occluded
    highlight.Parent = targetCharacter
    table.insert(highlightList, highlight)

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "JeffzinHub_DebugLabel"
    billboard.Adornee = adorneePart
    billboard.Size = UDim2.fromOffset(150, 26)
    billboard.StudsOffset = Vector3.new(0, 2.7, 0)
    billboard.AlwaysOnTop = false
    billboard.MaxDistance = 180
    billboard.Parent = targetCharacter

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundColor3 = Color3.fromRGB(15, 16, 20)
    label.BackgroundTransparency = 0.20
    label.Text = roleStyle.Label .. "  •  " .. nameText
    label.TextColor3 = roleStyle.Color
    label.TextStrokeTransparency = 0.45
    label.TextSize = 11
    label.Font = Enum.Font.GothamBold
    label.Parent = billboard
    Instance.new("UICorner", label).CornerRadius = UDim.new(0, 7)
    table.insert(billboardList, billboard)
    return true
end

local function RefreshRoleVisuals()
    ClearRoleVisuals()
    if not CanUseGameDebug() then
        Notify("Papéis de teste: disponível apenas no Studio ou no seu jogo")
        return 0
    end

    local anyEnabled = false
    for _, enabled in pairs(State.RoleFilters) do
        if enabled then anyEnabled = true break end
    end
    if not anyEnabled then return 0 end

    local count = 0
    for _, targetPlayer in ipairs(Players:GetPlayers()) do
        if targetPlayer ~= LocalPlayer then
            local roleName = GetJeffzinRole(targetPlayer)
            local style = roleName and ROLE_STYLES[roleName]
            if style and State.RoleFilters[roleName] and targetPlayer.Character then
                if AddCharacterHighlight(
                    targetPlayer.Character,
                    style,
                    targetPlayer.DisplayName,
                    State.RoleDebugHighlights,
                    State.RoleDebugBillboards
                ) then
                    count += 1
                end
            end
        end
    end
    return count
end

local function BindRoleDebugSignals()
    if State.RoleSignalsConnected then return end
    State.RoleSignalsConnected = true

    local function bindPlayer(targetPlayer)
        trackConnection(targetPlayer:GetAttributeChangedSignal(State.RoleAttributeName):Connect(function()
            if State.SelectedTab == "Papéis (Dev)" then
                RefreshRoleVisuals()
            end
        end))
        trackConnection(targetPlayer.CharacterAdded:Connect(function()
            task.delay(0.6, function()
                if not State.Destroyed and State.SelectedTab == "Papéis (Dev)" then
                    RefreshRoleVisuals()
                end
            end)
        end))
    end

    for _, targetPlayer in ipairs(Players:GetPlayers()) do
        bindPlayer(targetPlayer)
    end
    trackConnection(Players.PlayerAdded:Connect(function(targetPlayer)
        bindPlayer(targetPlayer)
    end))
    trackConnection(Players.PlayerRemoving:Connect(function()
        task.defer(function()
            if not State.Destroyed and State.SelectedTab == "Papéis (Dev)" then
                RefreshRoleVisuals()
            end
        end)
    end))
end

local function RefreshPlayerVisuals()
    ClearPlayerVisuals()
    if not CanUseGameDebug() then
        Notify("ESP de teste disponível apenas no Studio ou no seu jogo")
        return 0
    end

    local count = 0
    local style = {Label = "PLAYER", Color = Color3.fromRGB(80, 190, 245)}
    for _, targetPlayer in ipairs(Players:GetPlayers()) do
        if targetPlayer ~= LocalPlayer and targetPlayer.Character then
            if AddCharacterHighlight(
                targetPlayer.Character,
                style,
                targetPlayer.DisplayName,
                State.PlayerDebugHighlights,
                State.PlayerDebugBillboards
            ) then
                count += 1
            end
        end
    end
    return count
end

local function BindPlayerDebugSignals()
    if State.PlayerSignalsConnected then return end
    State.PlayerSignalsConnected = true

    local function bindPlayer(targetPlayer)
        trackConnection(targetPlayer.CharacterAdded:Connect(function()
            task.delay(0.6, function()
                if not State.Destroyed and State.PlayerDebugEnabled then
                    RefreshPlayerVisuals()
                end
            end)
        end))
    end

    for _, targetPlayer in ipairs(Players:GetPlayers()) do
        if targetPlayer ~= LocalPlayer then bindPlayer(targetPlayer) end
    end
    trackConnection(Players.PlayerAdded:Connect(function(targetPlayer)
        bindPlayer(targetPlayer)
        task.defer(function()
            if not State.Destroyed and State.PlayerDebugEnabled then
                RefreshPlayerVisuals()
            end
        end)
    end))
    trackConnection(Players.PlayerRemoving:Connect(function()
        task.defer(function()
            if not State.Destroyed and State.PlayerDebugEnabled then
                RefreshPlayerVisuals()
            end
        end)
    end))
end

local function ShowBrookhavenPlayers()
    SectionTitle("JOGADORES • FERRAMENTAS DE DESENVOLVIMENTO")
    if not CanUseGameDebug() then
        InfoCard("Acesso restrito", "Visualização de jogadores só funciona no Studio ou em uma experiência sua", Theme.Yellow)
        InfoCard("Compatibilidade", "Não altera nem controla jogadores de experiências públicas de terceiros", Theme.Yellow)
        return
    end

    InfoCard("Experiência", GameInfo.Name)
    InfoCard("Jogadores conectados", tostring(#Players:GetPlayers()))
    ToggleRow("ESP de jogadores (Dev)", "Contorno discreto para testar seu próprio mapa", State.PlayerDebugEnabled, function(enabled)
        State.PlayerDebugEnabled = enabled
        if enabled then
            BindPlayerDebugSignals()
            local count = RefreshPlayerVisuals()
            Notify("Jogadores realçados: " .. tostring(count))
        else
            ClearPlayerVisuals()
            Notify("ESP de teste desligado")
        end
    end)
    ActionButton("Atualizar lista", "Reconstrói a lista de jogadores conectados", function()
        ShowTab("Jogadores (Dev)")
    end)
    ActionButton("Ir para ponto de teste", "Usa uma peça marcada JeffzinTestSpawn no seu mapa", function()
        if not CanUseGameDebug() then return end
        local root = GetRoot()
        if not root then Notify("Personagem não carregado") return end
        local spawnPoints = CollectionService:GetTagged("JeffzinTestSpawn")
        for _, spawnPoint in ipairs(spawnPoints) do
            if spawnPoint:IsA("BasePart") and spawnPoint:IsDescendantOf(workspace) then
                root.CFrame = spawnPoint.CFrame + Vector3.new(0, 3, 0)
                Notify("Teleportado ao ponto de teste do seu mapa")
                return
            end
        end
        Notify("Nenhum ponto JeffzinTestSpawn foi marcado")
    end)

    SectionTitle("SELECIONAR JOGADOR PARA OBSERVAR")
    local count = 0
    for _, targetPlayer in ipairs(Players:GetPlayers()) do
        if targetPlayer ~= LocalPlayer then
            count += 1
            local targetName = targetPlayer.DisplayName .. "  (" .. targetPlayer.Name .. ")"
            ActionButton("Ver " .. targetName, "Somente acompanha a câmera; não move o jogador", function()
                local targetHumanoid = targetPlayer.Character and targetPlayer.Character:FindFirstChildOfClass("Humanoid")
                local camera = GetCamera()
                if camera and targetHumanoid then
                    State.SelectedPlayer = targetPlayer
                    camera.CameraSubject = targetHumanoid
                    Notify("Observando " .. targetPlayer.DisplayName)
                else
                    Notify("Personagem do jogador indisponível")
                end
            end)
        end
    end
    if count == 0 then
        InfoCard("Lista vazia", "Não há outros jogadores nesta sessão", Theme.Yellow)
    end
    ActionButton("Voltar a observar meu personagem", "Restaura a câmera para você", function()
        local camera = GetCamera()
        local humanoid = GetHumanoid()
        if camera and humanoid then
            camera.CameraSubject = humanoid
            State.SelectedPlayer = nil
            Notify("Câmera restaurada")
        end
    end)
end

local function ShowRoleDebug()
    SectionTitle("MURDER MYSTERY • TESTE DE PAPÉIS")
    if not CanUseGameDebug() then
        InfoCard("Modo de desenvolvimento bloqueado", "Este painel não revela papéis em partidas públicas de terceiros", Theme.Yellow)
        InfoCard("Para testar seu próprio jogo", "O servidor deve definir o atributo JeffzinRole nos jogadores", Theme.Yellow)
        InfoCard("Valores reconhecidos", "Sheriff • Murderer • Hero • Innocent")
        return
    end

    BindRoleDebugSignals()
    InfoCard("Origem dos papéis", "Atributo replicado: " .. State.RoleAttributeName, Theme.Green)
    InfoCard("Modo visual", "Contorno + preenchimento; oculto atrás de paredes", Theme.Green)

    ToggleRow("ESP Sheriff", "Realça jogadores com JeffzinRole = Sheriff", State.RoleFilters.Sheriff, function(enabled)
        State.RoleFilters.Sheriff = enabled
        Notify("Filtro Sheriff " .. (enabled and "ativado" or "desativado"))
        local total = RefreshRoleVisuals()
        if enabled then Notify("Papéis realçados: " .. tostring(total)) end
    end)
    ToggleRow("Chams Murderer", "Realce de teste do papel Murderer no seu jogo", State.RoleFilters.Murderer, function(enabled)
        State.RoleFilters.Murderer = enabled
        local total = RefreshRoleVisuals()
        Notify("Filtro Murderer " .. (enabled and "ativado" or "desativado") .. " • " .. tostring(total) .. " marcado(s)")
    end)
    ToggleRow("ESP Hero", "Realça jogadores com JeffzinRole = Hero", State.RoleFilters.Hero, function(enabled)
        State.RoleFilters.Hero = enabled
        local total = RefreshRoleVisuals()
        Notify("Filtro Hero " .. (enabled and "ativado" or "desativado") .. " • " .. tostring(total) .. " marcado(s)")
    end)
    ToggleRow("ESP Inocentes", "Realça jogadores com JeffzinRole = Innocent", State.RoleFilters.Innocent, function(enabled)
        State.RoleFilters.Innocent = enabled
        local total = RefreshRoleVisuals()
        Notify("Filtro Innocent " .. (enabled and "ativado" or "desativado") .. " • " .. tostring(total) .. " marcado(s)")
    end)
    ActionButton("Atualizar papéis agora", "Relê os atributos definidos pelo servidor do seu jogo", function()
        local total = RefreshRoleVisuals()
        Notify("Atualizado: " .. tostring(total) .. " jogador(es) com papel visível")
    end)
    ActionButton("Limpar todos os realces", "Remove os Highlights e etiquetas criados pelo hub", function()
        for roleName in pairs(State.RoleFilters) do
            State.RoleFilters[roleName] = false
        end
        ClearRoleVisuals()
        Notify("Realces de papéis removidos")
        task.defer(function()
            if State.SelectedTab == "Papéis (Dev)" then ShowTab("Papéis (Dev)") end
        end)
    end)
    InfoCard("Integração necessária", "No script do servidor do seu jogo: player:SetAttribute(\"JeffzinRole\", \"Sheriff\")")
end

--// TAB CONTENT
local function ShowHome()
    SectionTitle("PAINEL PRINCIPAL")
    InfoCard("Experiência", GameInfo.Name)
    InfoCard("PlaceId detectado", tostring(game.PlaceId), Theme.Green)
    InfoCard("Jogador", LocalPlayer.DisplayName .. "  (" .. LocalPlayer.Name .. ")")
    InfoCard("Versão do hub", HUB_VERSION)
    InfoCard("Estado", "Compatibilidade confirmada", Theme.Green)
    ActionButton("Diagnóstico do personagem", "Mostra HP, velocidade e posição no Output", CharacterDetails)
    ActionButton("Verificar assento", "Confere se o personagem está em um assento", CheckSeat)
    ActionButton("Atualizar FPS", "O contador no cabeçalho é atualizado automaticamente", function()
        Notify("FPS atual: " .. tostring(State.FPS))
    end)
end

local function ShowPlayer()
    SectionTitle("JOGADOR")
    local humanoid = GetHumanoid()
    if humanoid then
        InfoCard("Vida", FormatNumber(humanoid.Health, 0) .. " / " .. FormatNumber(humanoid.MaxHealth, 0))
        InfoCard("Velocidade de caminhada", FormatNumber(humanoid.WalkSpeed, 1))
        InfoCard("Pulo", humanoid.UseJumpPower and (FormatNumber(humanoid.JumpPower, 1) .. " JumpPower") or (FormatNumber(humanoid.JumpHeight, 1) .. " JumpHeight"))
        InfoCard("Estado", tostring(humanoid:GetState()))
    else
        InfoCard("Personagem", "Aguardando o personagem carregar", Theme.Yellow)
    end
    ActionButton("Atualizar diagnóstico", "Lê novamente os valores locais", CharacterDetails)
    ActionButton("Verificar assento", "Mostra o nome do assento ocupado", CheckSeat)
    ActionButton("Centralizar câmera", "Foca a câmera no seu próprio personagem", function()
        local camera = GetCamera()
        local currentHumanoid = GetHumanoid()
        if camera and currentHumanoid then
            camera.CameraSubject = currentHumanoid
            Notify("Câmera focada no personagem")
        else
            Notify("Personagem ou câmera indisponível")
        end
    end)
end

local function ShowCamera()
    SectionTitle("CÂMERA")
    local camera = GetCamera()
    local currentFOV = camera and math.floor(camera.FieldOfView + 0.5) or State.CameraFOV
    InfoCard("Campo de visão atual", tostring(currentFOV) .. "°")
    ValueButton("Diminuir FOV", "Reduz o campo de visão local", "− 5", function()
        SetFOV(State.CameraFOV - 5)
    end)
    ValueButton("Aumentar FOV", "Aumenta o campo de visão local", "+ 5", function()
        SetFOV(State.CameraFOV + 5)
    end)
    ValueButton("Restaurar câmera", "Volta ao FOV que estava no início", "RESTAURAR", RestoreCamera)
    InfoCard("Limites", tostring(MIN_FOV) .. "° até " .. tostring(MAX_FOV) .. "°")
end

local function ShowTraining()
    SectionTitle("TREINAMENTO LOCAL")
    InfoCard("Uso", "Ferramentas visuais e de diagnóstico locais")
    ActionButton("Verificar personagem", "Lê os dados do seu personagem", CharacterDetails)
    ActionButton("Centralizar câmera", "Foca no seu próprio personagem", function()
        local camera = GetCamera()
        local humanoid = GetHumanoid()
        if camera and humanoid then
            camera.CameraSubject = humanoid
            Notify("Câmera centralizada")
        else
            Notify("Personagem ainda não carregado")
        end
    end)
    ActionButton("Abrir depurador", "O depurador é limitado à sua experiência", function()
        if CanUseDeveloperTools() then
            Notify("Use a aba Depurador para continuar")
        else
            Notify("Depurador indisponível nesta sessão")
        end
    end)
end

local function ShowAvatar()
    SectionTitle("AVATAR / ROLEPLAY")
    local character = LocalPlayer.Character
    local humanoid = GetHumanoid()
    InfoCard("Avatar", character and character.Name or "Não carregado")
    InfoCard("Tipo de rig", humanoid and tostring(humanoid.RigType) or "Indisponível")
    InfoCard("Estado", humanoid and tostring(humanoid:GetState()) or "Indisponível")
    ActionButton("Diagnóstico do avatar", "Mostra informações no painel de notificações", CharacterDetails)
    ActionButton("Centralizar câmera", "Retorna a câmera ao personagem", function()
        local camera = GetCamera()
        if camera and humanoid then
            camera.CameraSubject = humanoid
            Notify("Câmera centralizada")
        else
            Notify("Avatar ainda não carregado")
        end
    end)
end

local function ShowVehicles()
    SectionTitle("VEÍCULOS")
    InfoCard("Verificação de assento", "Detecta assentos ocupados pelo seu personagem")
    ActionButton("Verificar veículo / assento", "Mostra o nome do SeatPart, se existir", CheckSeat)
    ActionButton("Atualizar personagem", "Lê novamente o estado do Humanoid", CharacterDetails)
    InfoCard("Nota", "O hub não cria veículos nem altera veículos de jogos de terceiros", Theme.Yellow)
end

local function ShowRoleplay()
    SectionTitle("CASA / ROLEPLAY")
    InfoCard("Ferramentas de roleplay", "Painel informativo e diagnóstico local")
    ActionButton("Mostrar nome do personagem", "Exibe seu DisplayName no painel", function()
        Notify("Seu nome: " .. LocalPlayer.DisplayName)
    end)
    ActionButton("Verificar posição", "Mostra coordenadas no Output do Studio", function()
        local root = GetRoot()
        if root then
            print("[JEFFZIN HUB] Sua posição:", root.Position)
            Notify("Posição enviada ao Output do Studio")
        else
            Notify("Personagem não carregado")
        end
    end)
    InfoCard("Compatibilidade", "Ações de casa dependem de sistemas criados pelo desenvolvedor do jogo")
    InfoCard("Depuração de mapa", "Use a tag JeffzinDebugTarget nos objetos que deseja inspecionar")
end

local function ShowSurvival()
    SectionTitle("SOBREVIVÊNCIA")
    local humanoid = GetHumanoid()
    local root = GetRoot()
    if humanoid then
        InfoCard("Vida atual", FormatNumber(humanoid.Health, 0) .. " / " .. FormatNumber(humanoid.MaxHealth, 0), humanoid.Health > 0 and Theme.Green or Theme.Red)
        InfoCard("Estado do personagem", tostring(humanoid:GetState()))
    else
        InfoCard("Personagem", "Aguardando carregamento", Theme.Yellow)
    end
    if root then
        InfoCard("Posição local", FormatNumber(root.Position.X, 0) .. ", " .. FormatNumber(root.Position.Y, 0) .. ", " .. FormatNumber(root.Position.Z, 0))
    end
    ActionButton("Atualizar estado", "Atualiza o diagnóstico local", CharacterDetails)
    ActionButton("Centralizar câmera", "Foca no seu personagem", function()
        local camera = GetCamera()
        local hum = GetHumanoid()
        if camera and hum then
            camera.CameraSubject = hum
            Notify("Câmera centralizada")
        else
            Notify("Câmera indisponível")
        end
    end)
    InfoCard("Dica", "Use os avisos e elementos oficiais do jogo para reagir aos desastres", Theme.Yellow)
end

local function ShowSettings()
    SectionTitle("CONFIGURAÇÕES")
    ToggleRow("Imagem de fundo", "Mostra ou esconde a imagem personalizada", State.BackgroundEnabled, function(enabled)
        State.BackgroundEnabled = enabled
        BackgroundImage.Visible = enabled
        Notify(enabled and "Imagem ativada" or "Imagem escondida")
    end)
    ToggleRow("Camada escura", "Controla o contraste por cima da imagem", State.OverlayEnabled, function(enabled)
        State.OverlayEnabled = enabled
        Overlay.Visible = enabled
        Notify(enabled and "Camada escura ativada" or "Camada escura desativada")
    end)
    ToggleRow("Brilho local", "Aumenta o brilho apenas na sua tela", State.BrightnessBoost, function(enabled)
        State.BrightnessBoost = enabled
        if enabled then
            Lighting.Brightness = math.max(State.OriginalBrightness, 3)
            Lighting.ClockTime = 14
        else
            Lighting.Brightness = State.OriginalBrightness
            Lighting.ClockTime = State.OriginalClockTime
        end
        Notify(enabled and "Brilho local ativado" or "Iluminação restaurada")
    end)
    ValueButton("Diminuir tamanho da interface", "Reduz a escala do painel", "−", function()
        State.UIScale = math.clamp(State.UIScale - 0.05, 0.80, 1.10)
        MainScale.Scale = State.UIScale
        Notify("Escala: " .. FormatNumber(State.UIScale * 100, 0) .. "%")
    end)
    ValueButton("Aumentar tamanho da interface", "Aumenta a escala do painel", "+", function()
        State.UIScale = math.clamp(State.UIScale + 0.05, 0.80, 1.10)
        MainScale.Scale = State.UIScale
        Notify("Escala: " .. FormatNumber(State.UIScale * 100, 0) .. "%")
    end)
    ActionButton("Restaurar configurações", "Volta às preferências iniciais desta sessão", function()
        State.BackgroundEnabled = true
        State.OverlayEnabled = true
        State.BrightnessBoost = false
        State.UIScale = 1
        BackgroundImage.Visible = true
        Overlay.Visible = true
        Overlay.BackgroundTransparency = State.UIAlpha
        Lighting.Brightness = State.OriginalBrightness
        Lighting.ClockTime = State.OriginalClockTime
        MainScale.Scale = 1
        State.CameraFOV = State.OriginalFOV or STARTING_FOV
        local camera = GetCamera()
        if camera then camera.FieldOfView = State.CameraFOV end
        Notify("Configurações restauradas")
        task.defer(function()
            if State.SelectedTab == "Configurações" then ShowSettings() end
        end)
    end)
    InfoCard("Armazenamento", "Preferências são mantidas nesta sessão; não há DataStore no cliente")
end

local TAB_BUILDERS = {
    ["Início"] = ShowHome,
    ["Jogador"] = ShowPlayer,
    ["Câmera"] = ShowCamera,
    ["Treinamento"] = ShowTraining,
    ["Jogadores (Dev)"] = ShowBrookhavenPlayers,
    ["Papéis (Dev)"] = ShowRoleDebug,
    ["Avatar"] = ShowAvatar,
    ["Veículos"] = ShowVehicles,
    ["Casa / Roleplay"] = ShowRoleplay,
    ["Sobrevivência"] = ShowSurvival,
    ["Depurador"] = DebugPage,
    ["Configurações"] = ShowSettings
}

--// SIDEBAR SEARCH
local SearchBox = New("TextBox", Sidebar, {
    Name = "TabSearch",
    Size = UDim2.new(1, 0, 0, 34),
    BackgroundColor3 = Theme.PanelAlt,
    Text = "",
    PlaceholderText = "Buscar aba...",
    PlaceholderColor3 = Theme.Muted,
    TextColor3 = Theme.Text,
    TextSize = 10,
    Font = Enum.Font.Gotham,
    ClearTextOnFocus = false,
    LayoutOrder = 0
})
Round(SearchBox, 8)

local TabButtons = {}
local function ShowTab(tabName)
    if not IsCompatible then return end
    local builder = TAB_BUILDERS[tabName]
    if not builder then
        Notify("Esta aba ainda não possui módulo")
        return
    end
    State.SelectedTab = tabName
    for name, button in pairs(TabButtons) do
        PlayTween(button, 0.12, {
            BackgroundColor3 = name == tabName and Theme.AccentDark or Theme.PanelAlt
        })
    end
    ClearPage()
    local ok, err = pcall(builder)
    if not ok then
        warn("[JEFFZIN HUB] Erro na aba " .. tabName .. ": " .. tostring(err))
        ClearPage()
        SectionTitle("ERRO AO ABRIR ABA")
        InfoCard("Detalhes", tostring(err), Theme.Red)
    end
end

local function BuildTabs()
    for tabIndex, tabName in ipairs(GameInfo.Tabs) do
        local button = New("TextButton", Sidebar, {
            Name = "Tab_" .. string.gsub(tabName, "%W", ""),
            Size = UDim2.new(1, 0, 0, 39),
            BackgroundColor3 = Theme.PanelAlt,
            Text = "  ◈   " .. tabName,
            TextColor3 = Theme.Text,
            TextSize = 10,
            Font = Enum.Font.GothamSemibold,
            TextXAlignment = Enum.TextXAlignment.Left,
            AutoButtonColor = false,
            LayoutOrder = tabIndex
        })
        Round(button, 8)
        TabButtons[tabName] = button
        button.Activated:Connect(function()
            ShowTab(tabName)
        end)
    end
end

local function ApplySearch()
    local query = string.lower(SearchBox.Text or "")
    for tabName, button in pairs(TabButtons) do
        button.Visible = query == "" or string.find(string.lower(tabName), query, 1, true) ~= nil
    end
end
SearchBox:GetPropertyChangedSignal("Text"):Connect(ApplySearch)

--// FLOATING MINIMIZED BUTTON
local FloatingButton = New("ImageButton", Screen, {
    Name = "JeffzinFloatingButton",
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 15, 0.5, 0),
    Size = UDim2.fromOffset(60, 60),
    BackgroundColor3 = Theme.Panel,
    Image = HAS_CUSTOM_IMAGE and IMAGE_ASSET_ID or "",
    ScaleType = Enum.ScaleType.Crop,
    Visible = false,
    AutoButtonColor = false,
    ZIndex = 30
})
Round(FloatingButton, 100)
Outline(FloatingButton, Theme.Accent, 2, 0.05)
local FloatingFallback = New("TextLabel", FloatingButton, {
    Name = "FloatingLogoFallback",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Text = HAS_CUSTOM_IMAGE and "" or "JZ",
    TextColor3 = Theme.Text,
    TextSize = 21,
    Font = Enum.Font.GothamBlack,
    ZIndex = 31
})

--// WINDOW CONTROLS
local function MinimizeHub()
    if State.Minimized or State.Destroyed then return end
    State.Minimized = true
    PlayTween(Main, 0.16, {BackgroundTransparency = 1})
    task.delay(0.12, function()
        if Main.Parent and State.Minimized then
            Main.Visible = false
            FloatingButton.Visible = true
        end
    end)
    Notify("JEFFZIN HUB minimizado")
end

local function RestoreHub()
    if not State.Minimized or State.Destroyed then return end
    State.Minimized = false
    FloatingButton.Visible = false
    Main.Visible = true
    Main.BackgroundTransparency = 1
    PlayTween(Main, 0.16, {BackgroundTransparency = 0.04})
    Notify("JEFFZIN HUB restaurado")
end

MinimizeButton.Activated:Connect(MinimizeHub)
FloatingButton.Activated:Connect(RestoreHub)
CloseButton.Activated:Connect(function()
    Screen:Destroy()
end)

--// DRAG MAIN PANEL (HEADER)
local Dragging = false
local DragStart = nil
local StartPosition = nil
local DragInput = nil

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        local x = input.Position.X
        -- Avoid starting a drag on the minimize/close controls.
        local closeStart = CloseButton.AbsolutePosition.X - 4
        local minStart = MinimizeButton.AbsolutePosition.X - 4
        if x < minStart then
            Dragging = true
            DragStart = input.Position
            StartPosition = Main.Position
            DragInput = input
        end
    end
end)

Header.InputEnded:Connect(function(input)
    if input == DragInput then Dragging = false end
end)

trackConnection(UserInputService.InputChanged:Connect(function(input)
    if not Dragging then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        local delta = input.Position - DragStart
        Main.Position = UDim2.new(
            StartPosition.X.Scale, StartPosition.X.Offset + delta.X,
            StartPosition.Y.Scale, StartPosition.Y.Offset + delta.Y
        )
    end
end))

trackConnection(UserInputService.InputEnded:Connect(function(input)
    if input == DragInput or input.UserInputType == Enum.UserInputType.MouseButton1 then
        Dragging = false
        DragInput = nil
    end
end))

--// FLOATING BUTTON DRAGGING
local FloatDragging = false
local FloatDragStart
local FloatStartPos
FloatingButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        FloatDragging = true
        FloatDragStart = input.Position
        FloatStartPos = FloatingButton.Position
    end
end)
FloatingButton.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        FloatDragging = false
    end
end)
trackConnection(UserInputService.InputChanged:Connect(function(input)
    if FloatDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - FloatDragStart
        FloatingButton.Position = UDim2.new(
            FloatStartPos.X.Scale, FloatStartPos.X.Offset + delta.X,
            FloatStartPos.Y.Scale, FloatStartPos.Y.Offset + delta.Y
        )
    end
end))

--// KEYBOARD SHORTCUT: RIGHT CONTROL
trackConnection(UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.RightControl then
        if State.Minimized then RestoreHub() else MinimizeHub() end
    end
end))

--// FPS COUNTER
trackConnection(RunService.RenderStepped:Connect(function(deltaTime)
    State.FPSFrames += 1
    State.FPSElapsed += deltaTime
    if State.FPSElapsed >= 0.5 then
        State.FPS = math.floor(State.FPSFrames / State.FPSElapsed + 0.5)
        FPSLabel.Text = tostring(State.FPS) .. " FPS"
        State.FPSFrames = 0
        State.FPSElapsed = 0
    end
end))

--// RESPONSIVE LAYOUT
local function UpdateResponsiveLayout()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    if viewport.X <= 560 then
        Main.Size = UDim2.new(0.97, 0, 0.78, 0)
        Sidebar.Size = UDim2.new(0, 112, 1, 0)
        Page.Position = UDim2.new(0, 125, 0, 0)
        Page.Size = UDim2.new(1, -134, 1, 0)
        FPSLabel.Visible = false
    else
        Main.Size = UDim2.new(0.84, 0, 0.80, 0)
        Sidebar.Size = UDim2.new(0, 142, 1, 0)
        Page.Position = UDim2.new(0, 159, 0, 0)
        Page.Size = UDim2.new(1, -168, 1, 0)
        FPSLabel.Visible = true
    end
end

local function BindCamera()
    local camera = workspace.CurrentCamera
    if camera then
        State.OriginalFOV = State.OriginalFOV or camera.FieldOfView
        if State.CameraFOV == STARTING_FOV then
            State.CameraFOV = camera.FieldOfView
        end
    end
    UpdateResponsiveLayout()
end

BindCamera()
trackConnection(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(BindCamera))
if workspace.CurrentCamera then
    trackConnection(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateResponsiveLayout))
end

--// CHARACTER RESPAWN SUPPORT
trackConnection(LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.5)
    if not State.Destroyed then
        Notify("Personagem carregado novamente")
        if State.SelectedTab ~= "Início" and IsCompatible then
            ShowTab(State.SelectedTab)
        end
        if State.RoleFilters and State.SelectedTab == "Papéis (Dev)" then
            RefreshRoleVisuals()
        end
    end
end))

--// CLEANUP
Screen.Destroying:Connect(function()
    State.Destroyed = true
    disconnectAll()
    ClearDebugVisuals()
    ClearRoleVisuals()
    ClearPlayerVisuals()
    if State.BrightnessBoost then
        Lighting.Brightness = State.OriginalBrightness
        Lighting.ClockTime = State.OriginalClockTime
    end
    local camera = GetCamera()
    if camera and State.OriginalFOV then
        camera.FieldOfView = State.OriginalFOV
    end
end)

--// INCOMPATIBLE EXPERIENCE SCREEN
local function ShowIncompatible()
    Main.Visible = false
    Sidebar.Visible = false
    Body.Visible = false
    Footer.Text = "JEFFZIN HUB  •  SCRIPT NÃO COMPATÍVEL"
    local Warning = New("Frame", Screen, {
        Name = "CompatibilityWarning",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(0, 320, 0, 176),
        BackgroundColor3 = Theme.Background,
        BorderSizePixel = 0,
        ZIndex = 50
    })
    Round(Warning, 15)
    Outline(Warning, Theme.Accent, 1.7, 0.08)
    New("ImageLabel", Warning, {
        Position = UDim2.fromOffset(12, 12),
        Size = UDim2.fromOffset(42, 42),
        BackgroundColor3 = Theme.PanelAlt,
        Image = HAS_CUSTOM_IMAGE and IMAGE_ASSET_ID or "",
        ScaleType = Enum.ScaleType.Crop,
        ZIndex = 51
    })
    New("TextLabel", Warning, {
        Position = UDim2.fromOffset(63, 12),
        Size = UDim2.new(1, -75, 0, 42),
        BackgroundTransparency = 1,
        Text = HUB_NAME,
        TextColor3 = Theme.Text,
        TextSize = 17,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 51
    })
    New("TextLabel", Warning, {
        Position = UDim2.fromOffset(13, 65),
        Size = UDim2.new(1, -26, 0, 48),
        BackgroundTransparency = 1,
        Text = "SCRIPT NÃO COMPATÍVEL\nPlaceId detectado: " .. tostring(game.PlaceId),
        TextColor3 = Theme.Red,
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        TextWrapped = true,
        ZIndex = 51
    })
    New("TextLabel", Warning, {
        Position = UDim2.fromOffset(13, 111),
        Size = UDim2.new(1, -26, 0, 23),
        BackgroundTransparency = 1,
        Text = "Nenhum módulo de jogo foi carregado.",
        TextColor3 = Theme.Muted,
        TextSize = 10,
        Font = Enum.Font.Gotham,
        ZIndex = 51
    })
    local CloseWarning = New("TextButton", Warning, {
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -12, 1, -10),
        Size = UDim2.fromOffset(86, 29),
        BackgroundColor3 = Theme.AccentDark,
        Text = "FECHAR",
        TextColor3 = Theme.Text,
        TextSize = 10,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false,
        ZIndex = 52
    })
    Round(CloseWarning, 8)
    CloseWarning.Activated:Connect(function()
        Screen:Destroy()
    end)
end

--// STARTUP
if IsCompatible then
    BuildTabs()
    ShowTab("Início")
    Notify(HUB_NAME .. " carregado: " .. GameInfo.Name)
    print("[" .. HUB_NAME .. "] v" .. HUB_VERSION .. " | " .. GameInfo.Name .. " | PlaceId " .. game.PlaceId)
else
    ShowIncompatible()
    warn("[" .. HUB_NAME .. "] SCRIPT NÃO COMPATÍVEL | PlaceId " .. game.PlaceId)
end
