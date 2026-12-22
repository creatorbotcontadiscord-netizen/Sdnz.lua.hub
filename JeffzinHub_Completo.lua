-- jeffzin Gui | hub v3.0 (1 script)
-- Cole no executor dentro do jogo. Detecta o place sozinho.
-- Jogos: Natural Disaster Survival | Murder Mystery 2 | Brookhaven RP | Blox Fruits | Universal
--
-- Client real: fly, speed, pulo, noclip, invis, ESP, fling (exceto BF), hitbox, carros,
-- teleporte, god local, auto farm level + quest (BF), auto execute.
-- Servidor (ban/kick/kill/dinheiro real) NAO e falsificado.
-- Uso privado. Anti-cheat pode kickar — usa por sua conta.

local LOGO_ID = 133392720000621
local IMG_RATIO = 2
local ACCENT = Color3.fromRGB(255, 65, 80)
local ACCENT2 = Color3.fromRGB(170, 20, 45)
local CARD = Color3.fromRGB(44, 24, 28)
local OFF = Color3.fromRGB(85, 58, 62)
local MUTED = Color3.fromRGB(210, 185, 190)
local WIN_W, WIN_H = 620, 430
local CONFIG_FILE = "JeffzinHub_Config.json"

local ROLE_COLOR = {
	Murder = Color3.fromRGB(255, 55, 65),
	Sheriff = Color3.fromRGB(70, 150, 255),
	Hero = Color3.fromRGB(255, 210, 55),
	Innocent = Color3.fromRGB(55, 215, 105),
	Lobby = Color3.fromRGB(170, 170, 180),
}

-- PlaceIds / UniverseIds oficiais (só esses + nome do jogo)
local PLACE = {
	NDS = {
		places = { [189707] = true },
		universes = { [65241] = true },
		title = "Natural Disaster Survival",
	},
	MM2 = {
		places = { [142823291] = true },
		universes = { [66654135] = true },
		title = "Murder Mystery 2",
	},
	BH = {
		places = { [4924922222] = true },
		universes = { [1686885941] = true },
		title = "Brookhaven RP",
	},
	-- Blox Fruits: Sea 1 / Sea 2 / Sea 3
	BF = {
		places = {
			[2753915549] = true, -- First Sea
			[4442272183] = true, -- Second Sea
			[7449423635] = true, -- Third Sea
		},
		universes = { [994732206] = true },
		title = "Blox Fruits",
	},
}

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer
if not player then
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	player = Players.LocalPlayer
end

function callOldCleanup()
	local fn = shared.__JEFFZIN_CLEAN or _G.__JEFFZIN_CLEAN
	if type(fn) == "function" then
		pcall(fn)
	end
end
callOldCleanup()

-- marca sessao (auto execute / evita double load no mesmo servidor)
pcall(function()
	local genv = getgenv and getgenv() or _G
	genv.__JEFFZIN_RUNNING = true
	genv.__JEFFZIN_BOOTING = false
end)

local Alive = true
local conns = {}
function track(c)
	table.insert(conns, c)
	return c
end

local GAME = "UNI"
local GAME_NAME = "Universal"
local savedCF = nil
local flingGen = 0
local goUp, goDown = false, false
local flyConn = nil
local activeSlider = nil
local dragWin = nil
local friendCache = {}
local roleMap = {}
local sheriffId = nil
local lastDisaster = ""
local lightBackup = nil
local gravity0 = workspace.Gravity
local invisParts = {}
local invisHum = nil
local hitboxOrig = setmetatable({}, { __mode = "k" })
local espMap = {}
local worldMarks = {}
local waypoints = {}
local platformPart = nil
local selfOutline = nil
local visuals = {}

local State = {
	Fly = false,
	FlySpeed = 60,
	SpeedOn = false,
	Speed = 16,
	JumpOn = false,
	Jump = 50,
	Noclip = false,
	InfJump = false,
	God = false,
	Invis = false,
	AntiAFK = true,
	AntiVoid = false,
	VoidY = -20,
	AntiFling = false,
	Platform = false,
	ClickTP = false,
	AntiSit = false,
	WalkWater = false,
	NoPlayerCollide = false,
	SoftLand = false,
	KnifeAura = false,
	BFAutoBoss = false,
	AutoUnflip = false,
	ESP = false,
	Tracers = false,
	Names = false,
	HealthBar = false,
	AutoExecute = true,
	Hitbox = false,
	HitboxSize = 8,
	ShowMurder = true,
	ShowSheriff = true,
	ShowHero = true,
	ShowInnocent = true,
	ShowLobby = false,
	GunEsp = true,
	CoinEsp = false,
	MurderAlert = true,
	AlertDist = 45,
	AutoGrabGun = false,
	AutoFarmCoins = false,
	-- Blox Fruits (so usa quando GAME == "BF")
	BFAutoFarm = false,
	BFFastAttack = false,
	BFAutoClick = false,
	BFFarmDist = 12,
	BFBringMob = false,
	BFEspFruit = true,
	BFEspChest = false,
	BFEspMob = false,
	BFAutoHaki = false,
	BFAutoObservation = false,
	BFDodge = false,
	BFAutoStats = false,
	BFStatMelee = true,
	BFStatDefense = false,
	BFStatSword = false,
	BFStatGun = false,
	BFStatFruit = false,
	BFAutoCDK = false,
	BFAutoTTK = false,
	BFAutoQuest = true,
	BFAutoChest = false,
	BFAutoStoreFruit = false,
	BindFly = "F",
	BindGod = "G",
	BindInvis = "V",
	BindNoclip = "N",
	BindUp = "E",
	BindDown = "Q",
	BindMenu = "RightShift",
	BindPanic = "End",
	Fullbright = false,
	NoFog = false,
	ClockOn = false,
	Clock = 14,
	GravityOn = false,
	Gravity = gravity0,
	Zoom = false,
	Follow = false,
	HeadSit = false,
	Spin = false,
	AutoRise = false,
	AnchorAir = false,
	CarFly = false,
	CarFlySpeed = 80,
	CarSpeedOn = false,
	CarSpeed = 80,
	RainbowCar = false,
	Selected = nil,
	Spectate = nil,
}

function isPress(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
function isMove(i)
	return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
end

function tween(o, t, p)
	TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), p):Play()
end
function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
	return c
end
function grad(o, c1, c2, rot)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(c1, c2)
	g.Rotation = rot or 0
	g.Parent = o
	return g
end
function stroke(o, thick)
	local s = Instance.new("UIStroke")
	s.Color = Color3.new(1, 1, 1)
	s.Thickness = thick or 1.5
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
	grad(s, ACCENT, ACCENT2, 45)
	return s
end

local toast
local toastToken = 0
function notify(text)
	if not toast then
		return
	end
	toastToken += 1
	local token = toastToken
	toast.Text = tostring(text)
	toast.Visible = true
	task.delay(2.6, function()
		if token == toastToken and toast then
			toast.Visible = false
		end
	end)
end

function getChar()
	return player.Character
end
function getHum()
	local c = getChar()
	return c and c:FindFirstChildOfClass("Humanoid")
end
function getHRP()
	local c = getChar()
	return c and c:FindFirstChild("HumanoidRootPart")
end

function tpCF(cf)
	local hrp = getHRP()
	if not hrp or not cf then
		notify("Sem personagem")
		return false
	end
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	hrp.CFrame = cf
	return true
end

function tpPos(pos)
	return tpCF(CFrame.new(pos))
end

function detectGame()
	local pid, gid = game.PlaceId, game.GameId
	-- 1) PlaceId / GameId exato (prioridade maxima)
	for key, info in pairs(PLACE) do
		if info.places[pid] or info.universes[gid] then
			return key, info.title
		end
	end
	-- 2) Nome do place no Marketplace (fallback)
	local ok, product = pcall(function()
		return MarketplaceService:GetProductInfo(pid)
	end)
	if ok and type(product) == "table" and type(product.Name) == "string" then
		local n = product.Name:lower()
		-- ordem importa: nomes mais especificos primeiro
		if n:find("murder mystery", 1, true) or n:find("mm2", 1, true) then
			return "MM2", product.Name
		end
		if n:find("natural disaster", 1, true) or (n:find("disaster", 1, true) and n:find("survival", 1, true)) then
			return "NDS", product.Name
		end
		if n:find("brookhaven", 1, true) then
			return "BH", product.Name
		end
		if n:find("blox fruit", 1, true) or n:find("bloxfruits", 1, true) then
			return "BF", product.Name
		end
		return "UNI", product.Name
	end
	return "UNI", "Universal"
end

GAME, GAME_NAME = detectGame()

-- Salvar / carregar config (writefile do executor se existir)
local CONFIG_KEYS = {
	"FlySpeed", "SpeedOn", "Speed", "JumpOn", "Jump", "Noclip", "InfJump", "God",
	"AntiAFK", "AntiVoid", "VoidY", "AntiFling", "Platform", "ClickTP",
	"ESP", "Tracers", "Names", "HealthBar", "Hitbox", "HitboxSize",
	"ShowMurder", "ShowSheriff", "ShowHero", "ShowInnocent", "ShowLobby",
	"GunEsp", "CoinEsp", "MurderAlert", "AlertDist", "AutoGrabGun", "AutoFarmCoins",
	"BFAutoFarm", "BFFastAttack", "BFAutoClick", "BFFarmDist", "BFBringMob",
	"BFEspFruit", "BFEspChest", "BFEspMob", "BFAutoHaki", "BFAutoObservation", "BFDodge",
	"BFAutoStats", "BFStatMelee", "BFStatDefense", "BFStatSword", "BFStatGun", "BFStatFruit",
	"BFAutoCDK", "BFAutoTTK", "BFAutoQuest", "BFAutoChest", "BFAutoStoreFruit",
	"Fullbright", "NoFog", "ClockOn", "Clock", "GravityOn", "Gravity", "Zoom",
	"AutoRise", "CarFly", "CarFlySpeed", "CarSpeedOn", "CarSpeed", "RainbowCar",
	"AutoExecute",
	"BindFly", "BindGod", "BindInvis", "BindNoclip", "BindUp", "BindDown", "BindMenu", "BindPanic",
}

function keyFromBind(name)
	local s = State[name]
	if type(s) ~= "string" or s == "" then
		return nil
	end
	local ok, code = pcall(function()
		return Enum.KeyCode[s]
	end)
	if ok then
		return code
	end
	return nil
end

local SCRIPT_FILE_NAMES = {
	"JeffzinHub_Completo.lua",
	"JeffzinHub_Completo.txt",
	"jeffzin.lua",
	"JeffzinGui_Completo.lua",
}

function getQueueOnTeleport()
	local q = nil
	pcall(function()
		q = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
	end)
	if not q then
		pcall(function()
			if getgenv and getgenv().queue_on_teleport then
				q = getgenv().queue_on_teleport
			end
		end)
	end
	return q
end

-- Quando muda de servidor / rejoin, tenta rodar o script de novo (precisa do .lua salvo no executor)
function setupAutoExecute()
	if not State.AutoExecute then
		return false
	end
	local q = getQueueOnTeleport()
	if not q then
		return false
	end
	-- Payload mais resistente: espera load, evita double-run, tenta varios nomes/pastas
	local payload = [=[
		task.spawn(function()
			local genv = getgenv and getgenv() or _G
			if genv.__JEFFZIN_BOOTING then return end
			genv.__JEFFZIN_BOOTING = true
			local okLoad = pcall(function()
				repeat task.wait() until game:IsLoaded()
				local Players = game:GetService("Players")
				repeat task.wait() until Players.LocalPlayer
				task.wait(2.5)
				if genv.__JEFFZIN_RUNNING then return end
				local names = {
					"JeffzinHub_Completo.lua",
					"JeffzinHub_Completo.txt",
					"jeffzin.lua",
					"JeffzinGui_Completo.lua",
					"scripts/JeffzinHub_Completo.lua",
					"autoexec/JeffzinHub_Completo.lua",
					"workspace/JeffzinHub_Completo.lua",
				}
				for _, n in ipairs(names) do
					local ok, src = pcall(function()
						if isfile and not isfile(n) then return nil end
						return readfile(n)
					end)
					if ok and type(src) == "string" and #src > 200 then
						local fn = loadstring(src)
						if fn then
							genv.__JEFFZIN_RUNNING = true
							fn()
							return
						end
					end
				end
			end)
			genv.__JEFFZIN_BOOTING = false
		end)
	]=]
	local ok = pcall(function()
		q(payload)
	end)
	-- alguns executors precisam registrar de novo no OnTeleport
	pcall(function()
		if queue_on_teleport then
			queue_on_teleport(payload)
		end
	end)
	return ok
end

function saveConfig()
	local data = { game = GAME, version = 1 }
	for _, k in ipairs(CONFIG_KEYS) do
		local v = State[k]
		if type(v) == "boolean" or type(v) == "number" or type(v) == "string" then
			data[k] = v
		end
	end
	local ok, json = pcall(function()
		return HttpService:JSONEncode(data)
	end)
	if not ok or type(json) ~= "string" then
		notify("Nao consegui gerar o JSON")
		return false
	end
	local wrote = false
	pcall(function()
		if writefile then
			writefile(CONFIG_FILE, json)
			wrote = true
		end
	end)
	if wrote then
		notify("Config salva (" .. CONFIG_FILE .. ")")
		return true
	end
	notify("Seu executor nao tem writefile")
	return false
end

function loadConfig(quiet)
	local raw = nil
	pcall(function()
		if isfile and isfile(CONFIG_FILE) and readfile then
			raw = readfile(CONFIG_FILE)
		elseif readfile then
			raw = readfile(CONFIG_FILE)
		end
	end)
	if type(raw) ~= "string" or #raw < 2 then
		if not quiet then
			notify("Nenhuma config salva")
		end
		return false
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok or type(data) ~= "table" then
		if not quiet then
			notify("Config invalida")
		end
		return false
	end
	for _, k in ipairs(CONFIG_KEYS) do
		local v = data[k]
		if v ~= nil and type(v) == type(State[k]) then
			State[k] = v
		end
	end
	if State.Fullbright then
		setFullbright(true)
	end
	if State.GravityOn then
		workspace.Gravity = State.Gravity
	end
	applyMove()
	for name in pairs(visuals) do
		syncVisual(name)
	end
	if not quiet then
		notify("Config carregada")
	end
	return true
end

function syncVisual(name)
	local fn = visuals[name]
	if fn then
		fn(State[name] and true or false)
	end
end

function stopFly()
	State.Fly = false
	if flyConn then
		flyConn:Disconnect()
		flyConn = nil
	end
	local hum = getHum()
	local hrp = getHRP()
	if hum then
		hum.PlatformStand = false
	end
	if hrp then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end
	goUp, goDown = false, false
	syncVisual("Fly")
end

function startFly()
	local hrp = getHRP()
	local hum = getHum()
	if not hrp or not hum then
		return false
	end
	State.Fly = true
	hum.PlatformStand = true
	if flyConn then
		flyConn:Disconnect()
	end
	flyConn = RunService.RenderStepped:Connect(function()
		if not State.Fly or not Alive then
			return
		end
		local char = getChar()
		hrp = getHRP()
		hum = getHum()
		if not hrp or not hum or not char then
			return
		end
		local cam = workspace.CurrentCamera
		local dir = Vector3.zero
		local rel = cam.CFrame:VectorToObjectSpace(hum.MoveDirection)
		if rel.Magnitude > 0.05 then
			rel = rel.Unit
			dir = cam.CFrame.LookVector * -rel.Z + cam.CFrame.RightVector * rel.X
		end
		if goUp then
			dir += Vector3.yAxis
		end
		if goDown then
			dir -= Vector3.yAxis
		end
		if dir.Magnitude > 0.05 then
			dir = dir.Unit
		else
			dir = Vector3.zero
		end
		hrp.AssemblyLinearVelocity = dir * State.FlySpeed
		local flat = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
		if flat.Magnitude < 0.08 then
			flat = Vector3.new(cam.CFrame.LookVector.X, 0.15, cam.CFrame.LookVector.Z + 0.01)
		end
		hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + flat)
		hum.PlatformStand = true
	end)
	syncVisual("Fly")
	return true
end

function returnSaved()
	flingGen += 1
	local hrp = getHRP()
	local hum = getHum()
	if hum then
		hum.PlatformStand = false
	end
	if hrp then
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.AssemblyLinearVelocity = Vector3.zero
		local spin = hrp:FindFirstChild("JeffzinSpin")
		if spin then
			spin:Destroy()
		end
	end
	if savedCF then
		tpCF(savedCF)
		savedCF = nil
		return true
	end
	return false
end

function toggleFly()
	if State.Fly then
		stopFly()
		return
	end
	if savedCF then
		returnSaved()
		notify("Voltou pra onde estava")
	end
	if not startFly() then
		notify("Espera o personagem nascer")
	end
end

function applyMove()
	local hum = getHum()
	if not hum or State.Fly then
		return
	end
	if State.SpeedOn then
		hum.WalkSpeed = State.Speed
	end
	if State.JumpOn then
		hum.UseJumpPower = true
		hum.JumpPower = State.Jump
	end
end

function setInvis(on, quiet)
	local char = getChar()
	local hum = getHum()
	if not on then
		State.Invis = false
		for inst, val in pairs(invisParts) do
			if typeof(inst) == "Instance" and inst.Parent then
				pcall(function()
					if inst:IsA("BasePart") or inst:IsA("Decal") or inst:IsA("Texture") then
						inst.Transparency = val
					elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("BillboardGui") then
						inst.Enabled = val
					end
				end)
			end
		end
		table.clear(invisParts)
		if invisHum and invisHum.Parent then
			invisHum.NameDisplayDistance = 100
			invisHum.HealthDisplayDistance = 100
		end
		invisHum = nil
		if selfOutline then
			selfOutline.Enabled = false
		end
		if not quiet then
			syncVisual("Invis")
		end
		return
	end
	if not char then
		if not quiet then
			State.Invis = false
			syncVisual("Invis")
		end
		return
	end
	State.Invis = true
	if hum then
		invisHum = hum
		hum.NameDisplayDistance = 0
		hum.HealthDisplayDistance = 0
	end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			if invisParts[d] == nil then
				invisParts[d] = d.Transparency
			end
			d.Transparency = 1
		elseif d:IsA("Decal") or d:IsA("Texture") then
			if invisParts[d] == nil then
				invisParts[d] = d.Transparency
			end
			d.Transparency = 1
		elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then
			if invisParts[d] == nil then
				invisParts[d] = d.Enabled
			end
			d.Enabled = false
		end
	end
	if selfOutline then
		selfOutline.Adornee = char
		selfOutline.Enabled = true
	end
	if not quiet then
		syncVisual("Invis")
	end
end

function restoreHitboxes()
	for part, data in pairs(hitboxOrig) do
		if part and part.Parent and data then
			pcall(function()
				part.Size = data.Size
				part.Transparency = data.Transparency
				part.CanCollide = data.CanCollide
				part.Massless = data.Massless
			end)
		end
	end
	table.clear(hitboxOrig)
end

function applyHitbox(plr)
	if plr == player or not State.Hitbox then
		return
	end
	local char = plr.Character
	if not char then
		return
	end
	local size = math.clamp(tonumber(State.HitboxSize) or 8, 2, 40)
	-- hitbox estavel: aumenta Head + HRP + torso sem cubo gigante em tudo
	for _, name in ipairs({ "Head", "HumanoidRootPart", "UpperTorso", "Torso", "LowerTorso" }) do
		local part = char:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			pcall(function()
				if not hitboxOrig[part] then
					hitboxOrig[part] = {
						Size = part.Size,
						Transparency = part.Transparency,
						CanCollide = part.CanCollide,
						Massless = part.Massless,
					}
				end
				local base = hitboxOrig[part].Size
				if name == "Head" then
					part.Size = Vector3.new(size * 0.75, size * 0.75, size * 0.75)
				elseif name == "HumanoidRootPart" then
					part.Size = Vector3.new(size * 0.9, size * 1.1, size * 0.55)
				else
					part.Size = Vector3.new(math.max(base.X, size * 0.85), math.max(base.Y, size * 1.0), math.max(base.Z, size * 0.5))
				end
				part.Transparency = 0.65
				part.CanCollide = false
				part.Massless = true
				part.CanQuery = true
			end)
		end
	end
end

function playerHasTool(plr, word)
	local function scan(parent)
		if not parent then
			return false
		end
		for _, c in ipairs(parent:GetChildren()) do
			if c:IsA("Tool") and c.Name:lower():find(word, 1, true) then
				return true
			end
		end
		return false
	end
	return scan(plr:FindFirstChildOfClass("Backpack")) or scan(plr.Character)
end

function detectRoleFromPlayer(plr)
	-- 0) ReplicatedStorage / common MM2 containers
	pcall(function()
		local rs = game:GetService("ReplicatedStorage")
		for _, name in ipairs({ "GetPlayerData", "PlayerData", "Data", "Roles", "Round" }) do
			local f = rs:FindFirstChild(name, true)
			if f then
				-- ignore deep, tools are more reliable
			end
		end
	end)
	-- 1) tools (Knife / Gun) — metodo mais estavel nos scripts abertos
	local hasK = playerHasTool(plr, "knife")
	local hasG = playerHasTool(plr, "gun")
	if hasK then
		return "Murder"
	end
	if hasG then
		return "Sheriff"
	end
	-- 2) atributo
	local char = plr.Character
	if char then
		local roleAttr = char:GetAttribute("Role") or char:GetAttribute("role")
		if type(roleAttr) == "string" then
			local r = roleAttr:lower()
			if r:find("murder", 1, true) then return "Murder" end
			if r:find("sheriff", 1, true) then return "Sheriff" end
			if r:find("hero", 1, true) then return "Hero" end
			if r:find("innocent", 1, true) then return "Innocent" end
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			local hr = hum:GetAttribute("Role") or hum:GetAttribute("role")
			if type(hr) == "string" then
				local r = hr:lower()
				if r:find("murder", 1, true) then return "Murder" end
				if r:find("sheriff", 1, true) then return "Sheriff" end
				if r:find("hero", 1, true) then return "Hero" end
			end
		end
	end
	-- 3) PlayerGui
	pcall(function()
		local pg = plr:FindFirstChildOfClass("PlayerGui")
		if not pg then return end
		for _, g in ipairs(pg:GetDescendants()) do
			if g:IsA("TextLabel") or g:IsA("TextButton") then
				local t = (g.Text or ""):lower()
				if t == "murderer" or t == "murder" then
					return
				end
			end
		end
	end)
	return nil
end

function recomputeRoles()
	-- So roda no Murder Mystery 2 — nunca em NDS / Brook / BF / Universal
	if GAME ~= "MM2" then
		return
	end
	local knives, guns = {}, {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if playerHasTool(plr, "knife") then
			table.insert(knives, plr)
		end
		if playerHasTool(plr, "gun") then
			table.insert(guns, plr)
		end
	end
	table.clear(roleMap)
	if #knives == 0 and #guns == 0 then
		sheriffId = nil
		for _, plr in ipairs(Players:GetPlayers()) do
			local detected = detectRoleFromPlayer(plr)
			roleMap[plr.UserId] = detected or "Lobby"
		end
		return
	end
	if not sheriffId then
		for _, g in ipairs(guns) do
			if not playerHasTool(g, "knife") then
				sheriffId = g.UserId
				break
			end
		end
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		local hasK = playerHasTool(plr, "knife")
		local hasG = playerHasTool(plr, "gun")
		local detected = detectRoleFromPlayer(plr)
		if hasK then
			roleMap[plr.UserId] = "Murder"
		elseif hasG then
			if plr.UserId == sheriffId then
				roleMap[plr.UserId] = "Sheriff"
			else
				roleMap[plr.UserId] = "Hero"
			end
		elseif detected then
			roleMap[plr.UserId] = detected
		else
			roleMap[plr.UserId] = "Innocent"
		end
	end
end

function getRole(plr)
	if GAME ~= "MM2" then
		return "Lobby"
	end
	return roleMap[plr.UserId] or detectRoleFromPlayer(plr) or "Lobby"
end

function roleAllowed(role)
	if role == "Murder" then
		return State.ShowMurder
	elseif role == "Sheriff" then
		return State.ShowSheriff
	elseif role == "Hero" then
		return State.ShowHero
	elseif role == "Innocent" then
		return State.ShowInnocent
	end
	return State.ShowLobby
end

function findDroppedGuns()
	local list = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Tool") and d.Name:lower():find("gun", 1, true) then
			local parent = d.Parent
			local owned = parent and (parent:IsA("Backpack") or Players:GetPlayerFromCharacter(parent))
			if not owned then
				local handle = d:FindFirstChild("Handle") or d:FindFirstChildWhichIsA("BasePart")
				if handle then
					table.insert(list, handle)
				end
			end
		end
		if #list >= 6 then
			break
		end
	end
	return list
end

-- Tenta pegar a gun dropada (sheriff/heroi). Client: TP + prompt/touch se o executor permitir.
function tryGrabGun(silent)
	if playerHasTool(player, "gun") then
		if not silent then
			notify("Tu ja tem a arma")
		end
		return true
	end
	local guns = findDroppedGuns()
	if #guns == 0 then
		if not silent then
			notify("Nenhuma arma no chao")
		end
		return false
	end
	local handle = guns[1]
	local hrp = getHRP()
	if not hrp or not handle or not handle.Parent then
		return false
	end
	local tool = handle:FindFirstAncestorOfClass("Tool") or handle.Parent
	-- aproxima e tenta pickup
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.CFrame = handle.CFrame * CFrame.new(0, 2.2, 0)
	if tool and typeof(tool) == "Instance" then
		for _, d in ipairs(tool:GetDescendants()) do
			if d:IsA("ProximityPrompt") then
				pcall(function()
					if fireproximityprompt then
						fireproximityprompt(d)
					end
				end)
			end
		end
		pcall(function()
			if firetouchinterest then
				firetouchinterest(hrp, handle, 0)
				task.wait(0.05)
				firetouchinterest(hrp, handle, 1)
			end
		end)
	end
	if not silent then
		notify("Tentou pegar a arma")
	end
	return true
end

function findCoins()
	local list = {}
	local seen = {}
	local function addPart(p)
		if p and p:IsA("BasePart") and not seen[p] then
			seen[p] = true
			table.insert(list, p)
		end
	end
	for _, d in ipairs(workspace:GetDescendants()) do
		local n = d.Name:lower()
		if d:IsA("BasePart") and (n:find("coin", 1, true) or n:find("money", 1, true) or n:find("cash", 1, true) or n:find("gold", 1, true)) then
			addPart(d)
		elseif d:IsA("Model") and (n:find("coin", 1, true) or n:find("money", 1, true)) then
			addPart(d.PrimaryPart or d:FindFirstChildWhichIsA("BasePart"))
		elseif d:IsA("MeshPart") and n:find("coin", 1, true) then
			addPart(d)
		end
		if #list >= 80 then
			break
		end
	end
	return list
end

-- Auto farm: noclip + teleporta em cada moeda e tenta tocar/pegar
local farmBusy = false
function farmCoinsOnce()
	if farmBusy or GAME ~= "MM2" then
		return
	end
	local hrp = getHRP()
	local hum = getHum()
	local char = getChar()
	if not hrp or not hum or not char then
		return
	end
	local coins = findCoins()
	if #coins == 0 then
		return
	end
	farmBusy = true
	local savedNoclip = State.Noclip
	State.Noclip = true
	syncVisual("Noclip")
	-- atravessa paredes enquanto farm
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CanCollide = false
		end
	end
	for _, coin in ipairs(coins) do
		if not Alive or not State.AutoFarmCoins then
			break
		end
		if coin and coin.Parent then
			hrp = getHRP()
			char = getChar()
			if not hrp or not char then
				break
			end
			for _, p in ipairs(char:GetDescendants()) do
				if p:IsA("BasePart") then
					p.CanCollide = false
				end
			end
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.CFrame = coin.CFrame * CFrame.new(0, 2, 0)
			pcall(function()
				if firetouchinterest then
					firetouchinterest(hrp, coin, 0)
					task.wait(0.03)
					firetouchinterest(hrp, coin, 1)
				end
			end)
			pcall(function()
				for _, d in ipairs(coin:GetDescendants()) do
					if d:IsA("ProximityPrompt") and fireproximityprompt then
						fireproximityprompt(d)
					end
				end
				if coin.Parent and coin.Parent:IsA("Model") then
					for _, d in ipairs(coin.Parent:GetDescendants()) do
						if d:IsA("ProximityPrompt") and fireproximityprompt then
							fireproximityprompt(d)
						end
					end
				end
			end)
			task.wait(0.08)
		end
	end
	if not savedNoclip then
		State.Noclip = false
		syncVisual("Noclip")
	end
	farmBusy = false
end

-- ========== BLOX FRUITS (so quando GAME == "BF") ==========
function isEnemyMob(model)
	if not model or not model:IsA("Model") then
		return false
	end
	if Players:GetPlayerFromCharacter(model) then
		return false
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local hrp = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if not hum or not hrp or hum.Health <= 0 then
		return false
	end
	return true
end

function getNearestMob(maxDist)
	local hrp = getHRP()
	if not hrp then
		return nil
	end
	local best, bestD = nil, maxDist or 1e9
	local folders = { workspace:FindFirstChild("Enemies"), workspace:FindFirstChild("NPCs"), workspace:FindFirstChild("Mobs"), workspace:FindFirstChild("Enemy"), workspace }
	local seen = {}
	for _, folder in ipairs(folders) do
		if folder then
			for _, m in ipairs(folder:GetChildren()) do
				if not seen[m] and isEnemyMob(m) then
					seen[m] = true
					local mhrp = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
					local d = (mhrp.Position - hrp.Position).Magnitude
					if d < bestD then
						best, bestD = m, d
					end
				end
			end
		end
	end
	return best, bestD
end

function getTool()
	local char = getChar()
	if char then
		local t = char:FindFirstChildOfClass("Tool")
		if t then
			return t
		end
	end
	local bp = player:FindFirstChildOfClass("Backpack")
	if bp then
		return bp:FindFirstChildOfClass("Tool")
	end
	return nil
end

function equipTool()
	local char = getChar()
	local hum = getHum()
	if not char or not hum then
		return nil
	end
	local held = char:FindFirstChildOfClass("Tool")
	if held then
		return held
	end
	local bp = player:FindFirstChildOfClass("Backpack")
	if not bp then
		return nil
	end
	for _, t in ipairs(bp:GetChildren()) do
		if t:IsA("Tool") then
			pcall(function()
				hum:EquipTool(t)
			end)
			return t
		end
	end
	return nil
end

local lastEquip = 0
local lastAttack = 0
function doAttack()
	-- equipa no max 1x a cada 2s (evita "reiniciar" / flicker da tool)
	if os.clock() - lastEquip > 2 then
		lastEquip = os.clock()
		pcall(equipTool)
	end
	if os.clock() - lastAttack < 0.08 then
		return
	end
	lastAttack = os.clock()
	local char = getChar()
	local tool = char and char:FindFirstChildOfClass("Tool")
	if tool then
		pcall(function()
			tool:Activate()
		end)
	end
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton1(Vector2.new())
	end)
end

-- Progressao de level Sea 1 (e keywords Sea 2/3). Auto farm troca de ilha sozinho.
local BF_PROGRESS = {
	-- Sea 1
	{ min = 0, max = 9, name = "Starter", keys = { "Marine", "Pirate Starter", "Starter", "Middle Town" }, mobs = { "Trainee", "Bandit" } },
	{ min = 10, max = 29, name = "Jungle", keys = { "Jungle" }, mobs = { "Monkey", "Gorilla" } },
	{ min = 30, max = 59, name = "Pirate Village", keys = { "Pirate Village" }, mobs = { "Pirate", "Brute" } },
	{ min = 60, max = 89, name = "Desert", keys = { "Desert" }, mobs = { "Desert Bandit", "Desert Officer", "Desert" } },
	{ min = 90, max = 119, name = "Frozen Village", keys = { "Frozen Village", "Frozen" }, mobs = { "Snow Bandit", "Snowman", "Snow" } },
	{ min = 120, max = 149, name = "Marine Fortress", keys = { "Marine Fortress", "Fortress" }, mobs = { "Chief Petty Officer", "Chief", "Marine" } },
	{ min = 150, max = 189, name = "Skylands", keys = { "Sky Island", "Skylands", "Sky" }, mobs = { "Sky Bandit", "Dark Master", "Sky" } },
	{ min = 190, max = 249, name = "Prison", keys = { "Prison" }, mobs = { "Prisoner", "Dangerous Prisoner", "Ruthless" } },
	{ min = 250, max = 299, name = "Colosseum", keys = { "Colosseum" }, mobs = { "Toga Warrior", "Gladiator", "Toga" } },
	{ min = 300, max = 374, name = "Magma Village", keys = { "Magma Village", "Magma" }, mobs = { "Military Soldier", "Military Spy", "Military" } },
	{ min = 375, max = 449, name = "Underwater City", keys = { "Underwater City", "Fishman", "Underwater" }, mobs = { "Fishman Warrior", "Fishman Commando", "Fishman" } },
	{ min = 450, max = 624, name = "Upper Skylands", keys = { "Upper Sky", "Skylands" }, mobs = { "God's Guard", "Shanda", "Royal Squad", "Royal Soldier", "God" } },
	{ min = 625, max = 699, name = "Fountain City", keys = { "Fountain City", "Fountain" }, mobs = { "Galley Pirate", "Galley Captain", "Galley" } },
	-- Sea 2
	{ min = 700, max = 874, name = "Kingdom of Rose", keys = { "Kingdom of Rose", "Rose", "Cafe" }, mobs = { "Raider", "Mercenary", "Swan Pirate", "Factory Staff", "Swan" } },
	{ min = 875, max = 949, name = "Green Zone", keys = { "Green Zone", "Green" }, mobs = { "Marine Lieutenant", "Marine Captain", "Marine" } },
	{ min = 950, max = 999, name = "Graveyard", keys = { "Graveyard" }, mobs = { "Zombie", "Vampire" } },
	{ min = 1000, max = 1099, name = "Snow Mountain", keys = { "Snow Mountain", "Snow" }, mobs = { "Snow Trooper", "Winter Warrior", "Snow" } },
	{ min = 1100, max = 1249, name = "Hot and Cold", keys = { "Hot and Cold", "Hot", "Cold" }, mobs = { "Lab Subordinate", "Horned Warrior", "Magma Ninja", "Lava Pirate" } },
	{ min = 1250, max = 1349, name = "Cursed Ship", keys = { "Cursed Ship", "Cursed" }, mobs = { "Deckhand", "Engineer", "Steward", "Officer" } },
	{ min = 1350, max = 1424, name = "Ice Castle", keys = { "Ice Castle", "Ice" }, mobs = { "Arctic Warrior", "Snow Lurker", "Ice" } },
	{ min = 1425, max = 1499, name = "Forgotten Island", keys = { "Forgotten Island", "Forgotten" }, mobs = { "Sea Soldier", "Water Fighter", "Forgotten" } },
	-- Sea 3
	{ min = 1500, max = 1574, name = "Port Town", keys = { "Port Town", "Port" }, mobs = { "Pirate Pirate", "Pirate", "Marine" } },
	{ min = 1575, max = 1699, name = "Hydra Island", keys = { "Hydra Island", "Hydra" }, mobs = { "Hydra", "Marine" } },
	{ min = 1700, max = 1774, name = "Great Tree", keys = { "Great Tree", "Tree" }, mobs = { "Gorilla", "Monkey" } },
	{ min = 1775, max = 1974, name = "Floating Turtle", keys = { "Floating Turtle", "Turtle" }, mobs = { "Turtle", "Fishman", "Pirate" } },
	{ min = 1975, max = 2074, name = "Haunted Castle", keys = { "Haunted Castle", "Haunted" }, mobs = { "Reborn Skeleton", "Living Zombie", "Demonic Soul", "Posessed Mummy", "Ghost" } },
	{ min = 2075, max = 2449, name = "Sea of Treats", keys = { "Sea of Treats", "Treats", "Cake" }, mobs = { "Cookie Crafter", "Cake Guard", "Baking Staff", "Head Baker", "Cake" } },
	{ min = 2450, max = 2599, name = "Tiki Outpost", keys = { "Tiki Outpost", "Tiki" }, mobs = { "Isle", "Island", "Warrior", "Tiki" } },
	{ min = 2600, max = 9999, name = "Submerged Island", keys = { "Submerged", "Tiki" }, mobs = { "Reef", "Coral", "Ocean", "Disciple", "Devotee" } },
}

function getBFLevel()
	local best = 0
	local function consider(v)
		local n = tonumber(v)
		if n and n > best and n < 100000 then
			best = math.floor(n)
		end
	end
	pcall(function()
		-- Data folder (comum no BF)
		local data = player:FindFirstChild("Data")
		if data then
			for _, d in ipairs(data:GetDescendants()) do
				local n = d.Name:lower()
				if (n == "level" or n == "lvl" or n:find("level", 1, true)) and (d:IsA("IntValue") or d:IsA("NumberValue") or d:IsA("StringValue")) then
					consider(d.Value)
				end
			end
		end
		local ls = player:FindFirstChild("leaderstats")
		if ls then
			for _, d in ipairs(ls:GetChildren()) do
				if d.Name:lower():find("level", 1, true) then
					consider(d.Value)
				end
			end
		end
		for _, d in ipairs(player:GetDescendants()) do
			if d.Name:lower() == "level" and (d:IsA("IntValue") or d:IsA("NumberValue")) then
				consider(d.Value)
			end
		end
		-- PlayerGui texto "Level 700"
		local pg = player:FindFirstChildOfClass("PlayerGui")
		if pg then
			for _, d in ipairs(pg:GetDescendants()) do
				if d:IsA("TextLabel") or d:IsA("TextButton") then
					local t = d.Text or ""
					local n = t:match("[Ll]evel%D*(%d+)") or (d.Name:lower():find("level", 1, true) and t:match("(%d+)"))
					if n then
						consider(n)
					end
				end
			end
		end
	end)
	return best
end

function getBFProgress(level)
	level = level or getBFLevel()
	for _, row in ipairs(BF_PROGRESS) do
		if level >= row.min and level <= row.max then
			return row
		end
	end
	return BF_PROGRESS[#BF_PROGRESS]
end

function findMobForProgress(prog)
	local hrp = getHRP()
	if not hrp or not prog then
		return nil
	end
	local best, bestD = nil, 1e9
	local folders = {
		workspace:FindFirstChild("Enemies"),
		workspace:FindFirstChild("NPCs"),
		workspace:FindFirstChild("Mobs"),
		workspace:FindFirstChild("Enemy"),
		workspace,
	}
	local seen = {}
	for _, folder in ipairs(folders) do
		if folder then
			for _, m in ipairs(folder:GetChildren()) do
				if not seen[m] and isEnemyMob(m) then
					seen[m] = true
					local name = m.Name:lower()
					local match = false
					for _, kw in ipairs(prog.mobs) do
						if name:find(kw:lower(), 1, true) then
							match = true
							break
						end
					end
					-- se nao achou keyword, ainda aceita qualquer mob perto da ilha
					local mhrp = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
					if mhrp then
						local d = (mhrp.Position - hrp.Position).Magnitude
						if match and d < bestD then
							best, bestD = m, d
						elseif not match and not best and d < 250 then
							best, bestD = m, d
						end
					end
				end
			end
		end
	end
	return best
end

local lastIslandKey = ""
local lastIslandTP = 0
local farmTarget = nil
local farmLockUntil = 0

function ensureBFIsland(prog)
	if not prog then
		return
	end
	local key = prog.name
	-- se ja tem mob da faixa perto, nao teleporta (evita loop / bug)
	local mobNear = findMobForProgress(prog)
	if mobNear then
		local hrp = getHRP()
		local mhrp = mobNear:FindFirstChild("HumanoidRootPart") or mobNear.PrimaryPart
		if hrp and mhrp and (hrp.Position - mhrp.Position).Magnitude < 350 then
			lastIslandKey = key
			return
		end
	end
	if key == lastIslandKey and os.clock() - lastIslandTP < 25 then
		return
	end
	if os.clock() - lastIslandTP < 10 then
		return
	end
	lastIslandTP = os.clock()
	lastIslandKey = key
	for _, k in ipairs(prog.keys) do
		pcall(function()
			tpIslandByKeyword(k)
		end)
		task.wait(0.5)
		if findMobForProgress(prog) then
			notify("Ilha do farm: " .. prog.name)
			return
		end
	end
end

-- Auto Quest BF: pega missao -> farm -> entrega -> repete
local lastQuestTry = 0
local questPhase = "accept" -- accept | farm | turnin
function bfQuestStep()
	if GAME ~= "BF" or not State.BFAutoQuest then
		return
	end
	if os.clock() - lastQuestTry < 3.5 then
		return
	end
	lastQuestTry = os.clock()
	-- tenta aceitar / entregar via remote + NPC
	-- Remotes reais CommF_ + fallback por keyword
	local prog = getBFProgress(getBFLevel())
	pcall(function()
		bfRemoteStartQuest(prog and prog.name or "Quest", 1)
		bfInvoke("StartQuest", prog and prog.name or "", 1)
		bfInvoke("StartQuest", prog and (prog.mobs[1] or "") or "", 1)
	end)
	fireBFRemotes({ "quest", "dialogue", "talk", "mission", "comm" }, { "Accept" })
	fireBFRemotes({ "quest", "dialogue", "talk", "mission" }, { "GetQuest" })
	fireBFRemotes({ "quest", "dialogue", "talk", "mission" }, { "Complete" })
	fireBFRemotes({ "quest", "dialogue", "talk", "mission" }, { "TurnIn" })
	fireBFRemotes({ "quest" }, {})
	-- prog ja definido acima
	local words = { "Quest", "Adventure", "Level" }
	if prog then
		for _, k in ipairs(prog.keys) do
			table.insert(words, k)
		end
	end
	if questPhase == "accept" or questPhase == "turnin" then
		local npc = findNPCByName(words)
		if npc then
			local p = npc:FindFirstChild("HumanoidRootPart") or npc.PrimaryPart
			local hrp = getHRP()
			if p and hrp then
				hrp.CFrame = p.CFrame * CFrame.new(0, 2, 4)
				for _, d in ipairs(npc:GetDescendants()) do
					if d:IsA("ProximityPrompt") then
						pcall(function()
							if fireproximityprompt then
								fireproximityprompt(d)
							end
						end)
					end
				end
			end
		else
			tpToNPC({ "Quest", "Adventure" })
		end
		questPhase = "farm"
	else
		questPhase = "turnin"
	end
end

function bfFarmStep()
	if GAME ~= "BF" or not State.BFAutoFarm then
		return
	end
	local hrp = getHRP()
	local hum = getHum()
	if not hrp or not hum or hum.Health <= 0 then
		farmTarget = nil
		return
	end
	-- missao automatica junto com o farm
	if State.BFAutoQuest then
		pcall(bfQuestStep)
	end
	local level = getBFLevel()
	local prog = getBFProgress(level)
	ensureBFIsland(prog)

	-- trava no mesmo mob por um tempo (evita ficar trocando e "reiniciando")
	local mhrp, mhum
	if farmTarget and farmTarget.Parent and os.clock() < farmLockUntil then
		mhrp = farmTarget:FindFirstChild("HumanoidRootPart") or farmTarget.PrimaryPart
		mhum = farmTarget:FindFirstChildOfClass("Humanoid")
		if not mhrp or not mhum or mhum.Health <= 0 then
			farmTarget = nil
		end
	else
		farmTarget = nil
	end
	if not farmTarget then
		farmTarget = findMobForProgress(prog) or getNearestMob(1200)
		farmLockUntil = os.clock() + 8
	end
	if not farmTarget then
		return
	end
	mhrp = farmTarget:FindFirstChild("HumanoidRootPart") or farmTarget.PrimaryPart
	mhum = farmTarget:FindFirstChildOfClass("Humanoid")
	if not mhrp or not mhum or mhum.Health <= 0 then
		farmTarget = nil
		return
	end
	local dist = math.clamp(tonumber(State.BFFarmDist) or 8, 3, 18)
	-- fica ACIMA do mob (padrao dos hubs bons) — menos leva hit e menos bug de morte
	local desired = mhrp.CFrame * CFrame.new(0, dist, 3)
	local gap = (hrp.Position - desired.Position).Magnitude
	if gap > 55 then
		hrp.CFrame = desired
	elseif gap > 6 then
		hrp.CFrame = hrp.CFrame:Lerp(desired, 0.55)
	else
		-- micro ajuste pra nao "tremer"
		hrp.CFrame = desired
	end
	pcall(function()
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hum.PlatformStand = false
	end)
	-- Bring mob: puxa o mob pra baixo de ti (client)
	if State.BFBringMob then
		pcall(function()
			mhrp.CFrame = hrp.CFrame * CFrame.new(0, -dist + 1, 0)
			mhrp.AssemblyLinearVelocity = Vector3.zero
			mhrp.AssemblyAngularVelocity = Vector3.zero
		end)
	end
	doAttack()
end

function findBFFruits()
	local list = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		local n = d.Name:lower()
		if (d:IsA("Tool") or d:IsA("Model") or d:IsA("BasePart") or d:IsA("MeshPart")) and (n:find("fruit", 1, true) or n:find("fruit ", 1, true)) then
			local part = d:IsA("BasePart") and d or (d:IsA("Model") and (d.PrimaryPart or d:FindFirstChildWhichIsA("BasePart"))) or d:FindFirstChild("Handle")
			if part and part:IsA("BasePart") then
				local owned = Players:GetPlayerFromCharacter(d.Parent) or (d.Parent and d.Parent:IsA("Backpack"))
				if not owned then
					table.insert(list, part)
				end
			end
		end
		if #list >= 20 then
			break
		end
	end
	return list
end

function findBFChests()
	local list = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		local n = d.Name:lower()
		if n:find("chest", 1, true) then
			local part = d:IsA("BasePart") and d or d:FindFirstChildWhichIsA("BasePart", true)
			if part then
				table.insert(list, part)
			end
		end
		if #list >= 25 then
			break
		end
	end
	return list
end

function tpIslandByKeyword(keyword)
	local q = keyword:lower()
	local hrp = getHRP()
	if not hrp then
		notify("Sem personagem")
		return
	end
	local best, bd = nil, math.huge
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Model") then
			local n = d.Name:lower()
			if n:find(q, 1, true) then
				local part = d:IsA("BasePart") and d or d:FindFirstChildWhichIsA("BasePart", true)
				if part and not Players:GetPlayerFromCharacter(d) then
					local dist = (part.Position - hrp.Position).Magnitude
					-- prefere pontos "grandes" / spawn-like
					if dist < bd and part.Size.Magnitude > 4 then
						best, bd = part, dist
					end
				end
			end
		end
	end
	if best then
		tpPos(best.Position + Vector3.new(0, 12, 0))
		notify("TP: " .. best.Name)
	else
		notify("Ilha/local nao achado: " .. keyword)
	end
end

function tryBFHaki()
	pcall(bfRemoteBuso)
	if GAME ~= "BF" then
		return
	end
	-- tenta teclas/remotes comuns (client-side; se o jogo mudar, so nao faz nada)
	pcall(function()
		local vim = game:GetService("VirtualInputManager")
		vim:SendKeyEvent(true, Enum.KeyCode.J, false, game)
		task.wait(0.05)
		vim:SendKeyEvent(false, Enum.KeyCode.J, false, game)
	end)
	pcall(function()
		for _, r in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do
			if r:IsA("RemoteEvent") or r:IsA("RemoteFunction") then
				local n = r.Name:lower()
				if n:find("haki", 1, true) or n:find("buso", 1, true) or n:find("armament", 1, true) then
					pcall(function()
						r:FireServer()
					end)
					pcall(function()
						r:InvokeServer()
					end)
				end
			end
		end
	end)
end

-- Remotes Blox Fruits (CommF_ / CommE / Net) — padrao dos hubs
local _bfRF, _bfRE, _bfRFList, _bfREList = nil, nil, {}, {}
local _bfRemoteScan = 0

function scanBFRemotes(force)
	if not force and os.clock() - _bfRemoteScan < 8 and (_bfRF or #_bfRFList > 0) then
		return
	end
	_bfRemoteScan = os.clock()
	_bfRF, _bfRE, _bfRFList, _bfREList = nil, nil, {}, {}
	local rs = game:GetService("ReplicatedStorage")
	for _, r in ipairs(rs:GetDescendants()) do
		if r:IsA("RemoteFunction") then
			local n = r.Name
			table.insert(_bfRFList, r)
			if n == "CommF_" or n:find("CommF", 1, true) or n == "RF" or n:lower():find("commf", 1, true) then
				_bfRF = r
			end
		elseif r:IsA("RemoteEvent") then
			local n = r.Name
			table.insert(_bfREList, r)
			if n == "CommE" or n:find("CommE", 1, true) or n == "RE" or n:lower():find("comme", 1, true) then
				_bfRE = r
			end
		end
	end
	-- pastas comuns Net / Remotes
	for _, folderName in ipairs({ "Net", "Remotes", "Remote", "Modules", "Enclosure" }) do
		local folder = rs:FindFirstChild(folderName)
		if folder then
			for _, r in ipairs(folder:GetDescendants()) do
				if r:IsA("RemoteFunction") then
					table.insert(_bfRFList, r)
					if not _bfRF and (r.Name:find("Comm", 1, true) or r.Name == "RF") then
						_bfRF = r
					end
				elseif r:IsA("RemoteEvent") then
					table.insert(_bfREList, r)
					if not _bfRE and (r.Name:find("Comm", 1, true) or r.Name == "RE") then
						_bfRE = r
					end
				end
			end
		end
	end
end

function bfInvoke(...)
	scanBFRemotes(false)
	local args = { ... }
	local ok, res = false, nil
	if _bfRF then
		ok, res = pcall(function()
			return _bfRF:InvokeServer(table.unpack(args))
		end)
		if ok then return true, res end
	end
	-- tenta outros RemoteFunctions com nome de comm
	for _, r in ipairs(_bfRFList) do
		local n = r.Name:lower()
		if n:find("comm", 1, true) or n:find("quest", 1, true) or n:find("net", 1, true) then
			ok, res = pcall(function()
				return r:InvokeServer(table.unpack(args))
			end)
			if ok then return true, res end
		end
	end
	return false, nil
end

function bfFire(...)
	scanBFRemotes(false)
	local args = { ... }
	if _bfRE then
		pcall(function()
			_bfRE:FireServer(table.unpack(args))
		end)
	end
	for _, r in ipairs(_bfREList) do
		local n = r.Name:lower()
		if n:find("comm", 1, true) or n:find("combat", 1, true) or n:find("attack", 1, true) then
			pcall(function()
				r:FireServer(table.unpack(args))
			end)
		end
	end
end

function fireBFRemotes(keywords, args)
	args = args or {}
	scanBFRemotes(false)
	-- 1) CommF_ com args diretos (estilo hub BF)
	if #args > 0 then
		bfInvoke(table.unpack(args))
	end
	-- 2) keywords em qualquer remote
	pcall(function()
		local all = {}
		for _, r in ipairs(_bfRFList) do table.insert(all, r) end
		for _, r in ipairs(_bfREList) do table.insert(all, r) end
		for _, r in ipairs(all) do
			local n = r.Name:lower()
			for _, k in ipairs(keywords) do
				if n:find(k, 1, true) then
					pcall(function()
						if r:IsA("RemoteEvent") then
							r:FireServer(table.unpack(args))
						else
							r:InvokeServer(table.unpack(args))
						end
					end)
				end
			end
		end
	end)
end

-- Quest / Stats / Buy via CommF_ (nomes usados em scripts publicos)
function bfRemoteStartQuest(questTitle, idx)
	idx = idx or 1
	local tries = {
		{ "StartQuest", questTitle, idx },
		{ "StartQuest", questTitle },
		{ "Quest", "Start", questTitle },
		{ "GetQuest", questTitle },
		{ "AcceptQuest", questTitle },
	}
	for _, a in ipairs(tries) do
		local ok = bfInvoke(table.unpack(a))
		if ok then return true end
	end
	return false
end

function bfRemoteAddPoint(stat, amount)
	amount = amount or 1
	local tries = {
		{ "AddPoint", stat, amount },
		{ "AddPoints", stat, amount },
		{ "Stats", "Add", stat, amount },
		{ "stat", stat, amount },
	}
	for _, a in ipairs(tries) do
		local ok = bfInvoke(table.unpack(a))
		if ok then return true end
	end
	return false
end

function bfRemoteBuyItem(kind, name)
	local tries = {
		{ "Buy" .. tostring(kind), name },
		{ "Buy", kind, name },
		{ "BuyItem", name },
		{ "Purchase", name },
		{ kind, "Buy", name },
	}
	for _, a in ipairs(tries) do
		local ok = bfInvoke(table.unpack(a))
		if ok then return true end
	end
	return false
end

function bfRemoteStoreFruit()
	local tries = {
		{ "StoreFruit" },
		{ "StoreFruit", true },
		{ "Fruit", "Store" },
		{ "Inventory", "StoreFruit" },
	}
	for _, a in ipairs(tries) do
		local ok = bfInvoke(table.unpack(a))
		if ok then return true end
	end
	return false
end

function bfRemoteBuso()
	local tries = {
		{ "Buso" },
		{ "BusoHaki" },
		{ "Haki", "Buso" },
		{ "ArmamentHaki" },
	}
	for _, a in ipairs(tries) do
		local ok = bfInvoke(table.unpack(a))
		if ok then return true end
	end
	bfFire("Buso")
	return false
end


function findNPCByName(words)
	local hrp = getHRP()
	if not hrp then
		return nil
	end
	local best, bd = nil, math.huge
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d:FindFirstChildOfClass("Humanoid") then
			local n = d.Name:lower()
			local hit = false
			for _, w in ipairs(words) do
				if n:find(w:lower(), 1, true) then
					hit = true
					break
				end
			end
			if hit and not Players:GetPlayerFromCharacter(d) then
				local p = d:FindFirstChild("HumanoidRootPart") or d.PrimaryPart or d:FindFirstChildWhichIsA("BasePart")
				if p then
					local dist = (p.Position - hrp.Position).Magnitude
					if dist < bd then
						best, bd = d, dist
					end
				end
			end
		end
	end
	return best
end

function tpToNPC(words)
	local npc = findNPCByName(words)
	if not npc then
		notify("NPC nao achado: " .. table.concat(words, "/"))
		return false
	end
	local p = npc:FindFirstChild("HumanoidRootPart") or npc.PrimaryPart or npc:FindFirstChildWhichIsA("BasePart")
	if p then
		tpPos(p.Position + Vector3.new(0, 3, 4))
		notify("Foi no NPC: " .. npc.Name)
		-- tenta prompt
		for _, d in ipairs(npc:GetDescendants()) do
			if d:IsA("ProximityPrompt") then
				pcall(function()
					if fireproximityprompt then
						fireproximityprompt(d)
					end
				end)
			end
		end
		return true
	end
	return false
end

-- Loja de estilos de luta (soco) — tenta remote + TP no trainer
local MELEE_STYLES = {
	{ name = "Black Leg", keys = { "black leg", "blackleg" }, words = { "Black Leg", "Sanji" } },
	{ name = "Electro", keys = { "electro" }, words = { "Electro", "mink" } },
	{ name = "Fishman Karate", keys = { "fishman" }, words = { "Fishman", "Karate" } },
	{ name = "Dragon Claw", keys = { "dragon claw", "dragonclaw" }, words = { "Dragon Claw" } },
	{ name = "Superhuman", keys = { "superhuman" }, words = { "Superhuman" } },
	{ name = "Death Step", keys = { "death step", "deathstep" }, words = { "Death Step" } },
	{ name = "Sharkman Karate", keys = { "sharkman" }, words = { "Sharkman" } },
	{ name = "Electric Claw", keys = { "electric claw", "electricclaw" }, words = { "Electric Claw" } },
	{ name = "Dragon Talon", keys = { "dragon talon", "dragontalon" }, words = { "Dragon Talon" } },
	{ name = "Godhuman", keys = { "godhuman", "god human" }, words = { "Godhuman", "God Human" } },
	{ name = "Sanguine Art", keys = { "sanguine" }, words = { "Sanguine" } },
	{ name = "Combat", keys = { "combat" }, words = { "Combat", "Trainer" } },
}

function buyMeleeStyle(styleName)
	if GAME ~= "BF" then
		return
	end
	local style
	for _, s in ipairs(MELEE_STYLES) do
		if s.name:lower() == styleName:lower() then
			style = s
			break
		end
	end
	if not style then
		notify("Estilo desconhecido")
		return
	end
	-- remotes comuns de buy / change
	fireBFRemotes({ "buy", "melee", "fighting", "style", "learn", "purchase" }, { style.name })
	fireBFRemotes({ "buy", "melee", "fighting" }, { "Buy", style.name })
	for _, k in ipairs(style.keys) do
		fireBFRemotes({ "buy", "melee", "style" }, { k })
	end
	tpToNPC(style.words)
	notify("Tentou comprar: " .. style.name)
end

function buyWeapon(weaponName)
	if GAME ~= "BF" then
		return
	end
	fireBFRemotes({ "buy", "weapon", "sword", "gun", "shop" }, { weaponName })
	fireBFRemotes({ "buy", "weapon", "sword" }, { "Buy", weaponName })
	tpToNPC({ weaponName, "Dealer", "Shop", "Sword" })
	notify("Tentou comprar: " .. weaponName)
end

function allocateStat()
	if GAME ~= "BF" or not State.BFAutoStats then
		return
	end
	local order = {}
	if State.BFStatMelee then table.insert(order, "Melee") end
	if State.BFStatDefense then table.insert(order, "Defense") end
	if State.BFStatSword then table.insert(order, "Sword") end
	if State.BFStatGun then table.insert(order, "Gun") end
	if State.BFStatFruit then table.insert(order, "Demon Fruit") end
	if #order == 0 then
		return
	end
	for _, stat in ipairs(order) do
		bfRemoteAddPoint(stat, 1)
		fireBFRemotes({ "stat", "stats", "addpoint", "addstat", "level" }, { stat })
		fireBFRemotes({ "stat", "stats" }, { "AddPoint", stat, 1 })
		fireBFRemotes({ "stat", "stats" }, { stat, 1 })
	end
end

-- CDK / TTK helpers (TP + farm nos passos conhecidos; quest real depende do servidor)
function cdkStep()
	if GAME ~= "BF" or not State.BFAutoCDK then
		return
	end
	-- tenta locais/NPC ligados a Cursed Dual Katana
	local targets = {
		{ "Cursed", "Skeleton", "Bone" },
		{ "Tushita" },
		{ "Yama" },
		{ "Heavenly", "Temple" },
		{ "CDK", "Cursed Dual" },
	}
	for _, words in ipairs(targets) do
		local npc = findNPCByName(words)
		if npc then
			local p = npc:FindFirstChild("HumanoidRootPart") or npc.PrimaryPart
			if p then
				local hrp = getHRP()
				if hrp then
					hrp.CFrame = p.CFrame * CFrame.new(0, 6, 8)
					doAttack()
				end
			end
			return
		end
	end
	-- fallback: farm normal
	bfFarmStep()
end

function ttkStep()
	if GAME ~= "BF" or not State.BFAutoTTK then
		return
	end
	local targets = {
		{ "Triple Katana", "True Triple" },
		{ "TTK" },
		{ "Katana" },
		{ "Pirate", "Elite" },
	}
	for _, words in ipairs(targets) do
		local npc = findNPCByName(words)
		if npc then
			local p = npc:FindFirstChild("HumanoidRootPart") or npc.PrimaryPart
			if p then
				local hrp = getHRP()
				if hrp then
					hrp.CFrame = p.CFrame * CFrame.new(0, 5, 7)
					doAttack()
				end
			end
			return
		end
	end
	bfFarmStep()
end

function autoChestStep()
	if GAME ~= "BF" or not State.BFAutoChest then
		return
	end
	local chests = findBFChests()
	local hrp = getHRP()
	if not hrp or #chests == 0 then
		return
	end
	local best, bd = chests[1], math.huge
	for _, c in ipairs(chests) do
		local d = (c.Position - hrp.Position).Magnitude
		if d < bd then
			best, bd = c, d
		end
	end
	hrp.CFrame = best.CFrame * CFrame.new(0, 3, 0)
	pcall(function()
		if firetouchinterest then
			firetouchinterest(hrp, best, 0)
			task.wait(0.05)
			firetouchinterest(hrp, best, 1)
		end
	end)
	for _, d in ipairs(best:GetDescendants()) do
		if d:IsA("ProximityPrompt") and fireproximityprompt then
			pcall(fireproximityprompt, d)
		end
	end
end

function storeFruitStep()
	if GAME ~= "BF" or not State.BFAutoStoreFruit then
		return
	end
	bfRemoteStoreFruit()
	fireBFRemotes({ "store", "fruit", "inventory" }, { "Store" })
	fireBFRemotes({ "store", "fruit" }, {})
	local char = getChar()
	if char then
		for _, t in ipairs(char:GetChildren()) do
			if t:IsA("Tool") and t.Name:lower():find("fruit", 1, true) then
				fireBFRemotes({ "store", "fruit" }, { t.Name })
			end
		end
	end
end


-- Walk on water (NDS / universal)

function makeSafePlatform()
	local hrp = getHRP()
	if not hrp then return end
	local old = workspace:FindFirstChild("JeffzinSafePad")
	if old then old:Destroy() end
	local p = Instance.new("Part")
	p.Name = "JeffzinSafePad"
	p.Size = Vector3.new(28, 1, 28)
	p.Anchored = true
	p.CanCollide = true
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(220, 40, 40)
	p.Transparency = 0.25
	p.CFrame = CFrame.new(hrp.Position.X, math.max(hrp.Position.Y + 40, 120), hrp.Position.Z)
	p.Parent = workspace
	tpPos(p.Position + Vector3.new(0, 4, 0))
	notify("Plataforma segura")
	return p
end

function tryGrabBalloon()
	local hrp = getHRP()
	if not hrp then return false end
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Tool") or d:IsA("Model") or d:IsA("BasePart") then
			local n = d.Name:lower()
			if n:find("balloon", 1, true) or n:find("balao", 1, true) then
				local part = d:IsA("BasePart") and d or d:FindFirstChildWhichIsA("BasePart")
				if part and (part.Position - hrp.Position).Magnitude < 400 then
					tpPos(part.Position + Vector3.new(0, 3, 0))
					pcall(function()
						if firetouchinterest and hrp then
							firetouchinterest(hrp, part, 0)
							task.wait(0.05)
							firetouchinterest(hrp, part, 1)
						end
					end)
					notify("Balloon perto")
					return true
				end
			end
		end
	end
	notify("Balloon nao achado")
	return false
end

function applyWalkWater()
	if not State.WalkWater then return end
	local hrp = getHRP()
	if not hrp then return end
	local origin = hrp.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local char = getChar()
	if char then params.FilterDescendantsInstances = { char } end
	local hit = workspace:Raycast(origin, Vector3.new(0, -8, 0), params)
	if hit and hit.Instance and hit.Instance:IsA("BasePart") then
		local n = hit.Instance.Name:lower()
		local mat = tostring(hit.Instance.Material):lower()
		if n:find("water", 1, true) or mat:find("water", 1, true) or hit.Instance.CanCollide == false then
			if hrp.Position.Y < hit.Position.Y + 3 then
				hrp.CFrame = CFrame.new(hrp.Position.X, hit.Position.Y + 2.5, hrp.Position.Z)
				local v = hrp.AssemblyLinearVelocity
				hrp.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, 0), v.Z)
			end
		end
	end
end

function applyNoPlayerCollide()
	if not State.NoPlayerCollide then return end
	local char = getChar()
	if not char then return end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and plr.Character then
			for _, a in ipairs(char:GetDescendants()) do
				if a:IsA("BasePart") then
					for _, b in ipairs(plr.Character:GetDescendants()) do
						if b:IsA("BasePart") then
							pcall(function()
								a:NoCollisionConstraintWith(b)
							end)
						end
					end
				end
			end
		end
	end
end

function softLand()
	if not State.SoftLand then return end
	local hrp = getHRP()
	if not hrp then return end
	local v = hrp.AssemblyLinearVelocity
	if v.Y < -80 then
		hrp.AssemblyLinearVelocity = Vector3.new(v.X, -40, v.Z)
	end
end

function knifeAuraStep()
	if GAME ~= "MM2" or not State.KnifeAura then return end
	if not playerHasTool(player, "knife") then return end
	local hrp = getHRP()
	if not hrp then return end
	local best, bd = nil, 12
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and plr.Character then
			local ph = plr.Character:FindFirstChild("HumanoidRootPart")
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			if ph and hum and hum.Health > 0 then
				local d = (ph.Position - hrp.Position).Magnitude
				if d < bd then best, bd = plr, d end
			end
		end
	end
	if best then
		local ph = best.Character.HumanoidRootPart
		hrp.CFrame = ph.CFrame * CFrame.new(0, 0, 2.5)
		doAttack()
	end
end

function bfBossStep()
	if GAME ~= "BF" or not State.BFAutoBoss then return end
	local hrp = getHRP()
	if not hrp then return end
	local bosses = { "King", "Boss", "Admiral", "Captain", "Core", "Diamond", "Jeremy", "Orbitus", "Cake", "Dough", "rip_indra", "Indra", "Swan", "Darkbeard" }
	local best, bd = nil, 1e9
	for _, folder in ipairs({ workspace:FindFirstChild("Enemies"), workspace:FindFirstChild("NPCs"), workspace }) do
		if folder then
			for _, m in ipairs(folder:GetChildren()) do
				if isEnemyMob(m) then
					local n = m.Name
					for _, b in ipairs(bosses) do
						if n:lower():find(b:lower(), 1, true) then
							local mh = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
							if mh then
								local d = (mh.Position - hrp.Position).Magnitude
								if d < bd then best, bd = m, d end
							end
						end
					end
				end
			end
		end
	end
	if best then
		local mh = best:FindFirstChild("HumanoidRootPart") or best.PrimaryPart
		if mh then
			hrp.CFrame = mh.CFrame * CFrame.new(0, 8, 10)
			doAttack()
		end
	end
end

function autoUnflipStep()
	if not State.AutoUnflip then return end
	local seat = getSeat and getSeat()
	if seat and seat:IsA("BasePart") then
		local up = seat.CFrame.UpVector
		if up.Y < 0.3 then
			pcall(function()
				seat.CFrame = CFrame.new(seat.Position + Vector3.new(0, 6, 0))
				seat.AssemblyAngularVelocity = Vector3.zero
				seat.AssemblyLinearVelocity = Vector3.zero
			end)
		end
	end
	local hrp = getHRP()
	if hrp and hrp.CFrame.UpVector.Y < 0.2 then
		hrp.CFrame = CFrame.new(hrp.Position + Vector3.new(0, 4, 0))
		hrp.AssemblyAngularVelocity = Vector3.zero
	end
end

function tpHighestPoint()
	local bestY, best = -1e9, nil
	for _, p in ipairs(workspace:GetDescendants()) do
		if p:IsA("BasePart") and p.Size.Magnitude > 8 and p.Position.Y > bestY and p.Position.Y < 500 then
			if not Players:GetPlayerFromCharacter(p.Parent) then
				bestY, best = p.Position.Y, p
			end
		end
	end
	if best then
		tpPos(best.Position + Vector3.new(0, 8, 0))
		notify("Ponto alto")
	else
		local hrp = getHRP()
		if hrp then tpPos(hrp.Position + Vector3.new(0, 150, 0)) end
	end
end

function tpMapCenter()
	local sum, n = Vector3.zero, 0
	for _, p in ipairs(workspace:GetChildren()) do
		if p:IsA("BasePart") and p.Size.Magnitude > 20 then
			sum += p.Position
			n += 1
		elseif p:IsA("Model") then
			local pp = p.PrimaryPart or p:FindFirstChildWhichIsA("BasePart")
			if pp and pp.Size.Magnitude > 15 then
				sum += pp.Position
				n += 1
			end
		end
		if n > 40 then break end
	end
	if n > 0 then
		tpPos(sum / n + Vector3.new(0, 10, 0))
		notify("Centro do mapa")
	end
end

function clearWorldMarks()
	for _, inst in ipairs(worldMarks) do
		pcall(function()
			inst:Destroy()
		end)
	end
	table.clear(worldMarks)
end

function markPart(part, color, text)
	if not part or not part.Parent then
		return
	end
	local hl = Instance.new("Highlight")
	hl.Name = "JeffzinMark"
	hl.Adornee = part:IsA("Model") and part or part.Parent
	if not hl.Adornee or not hl.Adornee:IsA("Model") then
		hl.Adornee = part
	end
	hl.FillColor = color
	hl.OutlineColor = color
	hl.FillTransparency = 0.45
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Parent = part
	table.insert(worldMarks, hl)
	local bb = Instance.new("BillboardGui")
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(120, 22)
	bb.StudsOffset = Vector3.new(0, 2, 0)
	bb.Adornee = part
	bb.Parent = part
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.GothamBold
	l.TextSize = 13
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.4
	l.Text = text
	l.Parent = bb
	table.insert(worldMarks, bb)
end

function fling(target)
	if not target or target == player then
		notify("Escolhe outro jogador")
		return
	end
	local char = getChar()
	local hrp = getHRP()
	local hum = getHum()
	local tchar = target.Character
	local thrp = tchar and tchar:FindFirstChild("HumanoidRootPart")
	if not char or not hrp or not hum or not thrp then
		notify("Jogador sem personagem")
		return
	end
	savedCF = hrp.CFrame
	flingGen += 1
	local gen = flingGen
	if State.Fly then
		stopFly()
	end
	local savedCol = {}
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then
			savedCol[p] = p.CanCollide
		end
	end
	task.spawn(function()
		local bv = Instance.new("BodyAngularVelocity")
		bv.Name = "JeffzinSpin"
		bv.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
		bv.AngularVelocity = Vector3.new(0, 28000, 0)
		bv.P = 1e6
		bv.Parent = hrp
		local started = os.clock()
		while Alive and gen == flingGen and os.clock() - started < 0.95 do
			if not hrp.Parent or not thrp.Parent then
				break
			end
			for _, p in ipairs(char:GetDescendants()) do
				if p:IsA("BasePart") then
					p.CanCollide = true
				end
			end
			hrp.CFrame = thrp.CFrame
			hrp.AssemblyAngularVelocity = Vector3.new(0, 9e4, 0)
			hrp.AssemblyLinearVelocity = Vector3.new(0, 2, 0)
			RunService.Heartbeat:Wait()
		end
		pcall(function()
			bv:Destroy()
		end)
		if hrp.Parent then
			hrp.AssemblyAngularVelocity = Vector3.zero
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
		for p, col in pairs(savedCol) do
			if p.Parent then
				p.CanCollide = col
			end
		end
		if gen == flingGen then
			notify("Fling enviado. Aperta F pra voltar e voar.")
		end
	end)
end

function spectate(plr)
	local cam = workspace.CurrentCamera
	if not plr then
		local hum = getHum()
		if hum and cam then
			cam.CameraSubject = hum
		end
		State.Spectate = nil
		notify("Camera voltou")
		return
	end
	local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	if hum and cam then
		cam.CameraSubject = hum
		State.Spectate = plr
		notify("Olhando " .. plr.DisplayName)
	else
		notify("Sem personagem")
	end
end

function getSeat()
	local hum = getHum()
	local seat = hum and hum.SeatPart
	if seat and seat:IsA("VehicleSeat") then
		return seat
	end
	return nil
end

function nearestSeat(onlyEmpty)
	local hrp = getHRP()
	if not hrp then
		return nil
	end
	local best, dist = nil, math.huge
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("VehicleSeat") and (not onlyEmpty or d.Occupant == nil) then
			local mag = (d.Position - hrp.Position).Magnitude
			if mag < dist then
				best, dist = d, mag
			end
		end
	end
	return best
end

function setFullbright(on)
	State.Fullbright = on
	if on then
		if not lightBackup then
			lightBackup = {
				Brightness = Lighting.Brightness,
				ClockTime = Lighting.ClockTime,
				FogEnd = Lighting.FogEnd,
				FogStart = Lighting.FogStart,
				GlobalShadows = Lighting.GlobalShadows,
				Ambient = Lighting.Ambient,
				OutdoorAmbient = Lighting.OutdoorAmbient,
			}
		end
	else
		if lightBackup and not State.NoFog and not State.ClockOn then
			for k, v in pairs(lightBackup) do
				pcall(function()
					Lighting[k] = v
				end)
			end
			lightBackup = nil
		end
	end
	syncVisual("Fullbright")
end

function applyLighting()
	if State.Fullbright then
		Lighting.Brightness = 2
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.fromRGB(190, 190, 190)
		Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 190)
		Lighting.FogEnd = 1e6
		Lighting.FogStart = 0
	elseif State.NoFog then
		Lighting.FogEnd = 1e6
		Lighting.FogStart = 0
	end
	if State.ClockOn then
		Lighting.ClockTime = State.Clock
	end
	if State.GravityOn then
		workspace.Gravity = State.Gravity
	end
	if State.Zoom then
		player.CameraMaxZoomDistance = 2000
		player.CameraMinZoomDistance = 0.5
	end
end

function detectDisaster()
	local keys = {
		"tsunami", "lava", "tornado", "meteor", "blizzard", "sandstorm", "flood",
		"earthquake", "thunder", "acid", "virus", "volcano", "avalanche", "fire",
	}
	for _, s in ipairs(workspace:GetChildren()) do
		local n = s.Name:lower()
		for _, k in ipairs(keys) do
			if n:find(k, 1, true) then
				return s.Name
			end
		end
	end
	local rs = game:GetService("ReplicatedStorage")
	for _, s in ipairs(rs:GetChildren()) do
		if s:IsA("StringValue") and s.Name:lower():find("disaster", 1, true) and s.Value ~= "" then
			return s.Value
		end
	end
	return nil
end

function tpSky()
	local hrp = getHRP()
	if not hrp then
		notify("Sem personagem")
		return
	end
	local p = Instance.new("Part")
	p.Name = "JeffzinSky"
	p.Anchored = true
	p.CanCollide = true
	p.Size = Vector3.new(36, 2, 36)
	p.Color = ACCENT2
	p.Material = Enum.Material.Neon
	p.Transparency = 0.35
	p.Position = hrp.Position + Vector3.new(0, 160, 0)
	p.Parent = workspace
	tpPos(p.Position + Vector3.new(0, 6, 0))
	notify("Plataforma no alto. Some se o mapa resetar.")
	task.delay(45, function()
		if p then
			p:Destroy()
		end
	end)
end

function tpEscape()
	local hrp = getHRP()
	if not hrp then
		return
	end
	local keys = { "balloon", "helicopter", "heli", "rescue", "escape", "rocket" }
	local best, bd = nil, math.huge
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			local n = d.Name:lower()
			local pn = d.Parent and d.Parent.Name:lower() or ""
			for _, k in ipairs(keys) do
				if n:find(k, 1, true) or pn:find(k, 1, true) then
					local dist = (d.Position - hrp.Position).Magnitude
					if dist < bd then
						best, bd = d, dist
					end
				end
			end
		end
	end
	if best then
		tpPos(best.Position + Vector3.new(0, 7, 0))
		notify("Foi pro resgate")
	else
		notify("Nao achei balao ou heli. Sobe no TP do alto.")
		tpSky()
	end
end

function neutralizeTouch()
	local keys = { "lava", "tsunami", "acid", "blizzard", "meteor", "flood", "poison", "virus", "fire" }
	local n = 0
	for _, v in ipairs(workspace:GetDescendants()) do
		if v:IsA("BasePart") then
			local name = v.Name:lower()
			for _, k in ipairs(keys) do
				if name:find(k, 1, true) then
					v.CanTouch = false
					n += 1
					break
				end
			end
		end
		if n > 400 then
			break
		end
	end
	notify("Toque local desligado em " .. n .. " partes. Dano do servidor pode continuar — usa fly.")
end

function serverHop()
	local ok, body = pcall(function()
		return game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
	end)
	if not ok or type(body) ~= "string" then
		notify("Troca de servidor precisa de executor com HttpGet")
		return
	end
	local decodedOk, data = pcall(function()
		return HttpService:JSONDecode(body)
	end)
	if not decodedOk or type(data) ~= "table" or type(data.data) ~= "table" then
		notify("Nao li a lista de servidores")
		return
	end
	for _, s in ipairs(data.data) do
		if s.id ~= game.JobId and s.playing and s.maxPlayers and s.playing < s.maxPlayers then
			notify("Trocando de servidor...")
			TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, player)
			return
		end
	end
	notify("Nenhum servidor livre agora")
end

function copyText(text)
	local copied = false
	pcall(function()
		if setclipboard then
			setclipboard(text)
			copied = true
		elseif syn and syn.write_clipboard then
			syn.write_clipboard(text)
			copied = true
		end
	end)
	if copied then
		notify("Copiado")
	else
		notify(text)
	end
end

function cacheFriend(plr)
	if friendCache[plr.UserId] ~= nil then
		return
	end
	friendCache[plr.UserId] = false
	task.spawn(function()
		local ok, res = pcall(function()
			return player:IsFriendsWith(plr.UserId)
		end)
		friendCache[plr.UserId] = ok and res or false
	end)
end

function panic()
	flingGen += 1
	stopFly()
	State.Noclip = false
	State.InfJump = false
	State.God = false
	State.SpeedOn = false
	State.JumpOn = false
	State.Follow = false
	State.HeadSit = false
	State.Spin = false
	State.Platform = false
	State.ClickTP = false
	State.Hitbox = false
	State.ESP = false
	State.Tracers = false
	State.AutoRise = false
	State.AnchorAir = false
	State.CarFly = false
	State.RainbowCar = false
	State.CarSpeedOn = false
	State.AntiVoid = false
	State.AutoFarmCoins = false
	State.BFAutoFarm = false
	State.BFFastAttack = false
	State.BFAutoClick = false
	State.BFBringMob = false
	State.BFAutoHaki = false
	State.BFAutoObservation = false
	State.BFAutoStats = false
	State.BFAutoCDK = false
	State.BFAutoTTK = false
	State.BFAutoQuest = false
	State.BFAutoChest = false
	State.BFAutoStoreFruit = false
	setInvis(false)
	restoreHitboxes()
	spectate(nil)
	if platformPart then
		platformPart:Destroy()
		platformPart = nil
	end
	for _, d in ipairs(workspace:GetChildren()) do
		if d.Name == "JeffzinSky" or d.Name == "JeffzinPad" then
			d:Destroy()
		end
	end
	local hum = getHum()
	local hrp = getHRP()
	if hum then
		hum.WalkSpeed = 16
		hum.UseJumpPower = true
		hum.JumpPower = 50
		hum.PlatformStand = false
	end
	if hrp then
		hrp.Anchored = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end
	for name in pairs(visuals) do
		syncVisual(name)
	end
	notify("Tudo desligado")
end

function cleanup()
	if not Alive then
		return
	end
	Alive = false
	pcall(panic)
	pcall(function()
		if State.GravityOn then
			workspace.Gravity = gravity0
		end
	end)
	pcall(function()
		setFullbright(false)
	end)
	pcall(clearWorldMarks)
	for _, e in pairs(espMap) do
		pcall(function()
			if e.hl then e.hl:Destroy() end
			if e.bb then e.bb:Destroy() end
			if e.line then e.line:Destroy() end
		end)
	end
	table.clear(espMap)
	if selfOutline then
		pcall(function()
			selfOutline:Destroy()
		end)
	end
	for _, c in ipairs(conns) do
		pcall(function()
			c:Disconnect()
		end)
	end
	table.clear(conns)
	if flyConn then
		pcall(function()
			flyConn:Disconnect()
		end)
		flyConn = nil
	end
	pcall(function()
		local pg = player:FindFirstChildOfClass("PlayerGui")
		if pg then
			local g = pg:FindFirstChild("JeffzinGui")
			if g then g:Destroy() end
			local l = pg:FindFirstChild("JeffzinLoading")
			if l then l:Destroy() end
		end
	end)
	pcall(function()
		local cg = game:GetService("CoreGui")
		local g = cg:FindFirstChild("JeffzinGui")
		if g then g:Destroy() end
		local l = cg:FindFirstChild("JeffzinLoading")
		if l then l:Destroy() end
	end)
	pcall(function()
		local genv = getgenv and getgenv() or _G
		genv.__JEFFZIN_RUNNING = false
		genv.__JEFFZIN_BOOTING = false
	end)
end

shared.__JEFFZIN_CLEAN = cleanup
_G.__JEFFZIN_CLEAN = cleanup

pcall(function()
	local cg = game:GetService("CoreGui")
	local old = cg:FindFirstChild("JeffzinGui")
	if old then old:Destroy() end
	local oldL = cg:FindFirstChild("JeffzinLoading")
	if oldL then oldL:Destroy() end
end)
pcall(function()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	local old = pg:FindFirstChild("JeffzinGui")
	if old then old:Destroy() end
end)

function guiParent()
	local cg = game:GetService("CoreGui")
	local ok = pcall(function()
		local f = Instance.new("Folder")
		f.Name = "_jzProbe"
		f.Parent = cg
		f:Destroy()
	end)
	if ok then
		return cg
	end
	return player:WaitForChild("PlayerGui")
end

-- ========== GUI ==========
local LOGO_IMAGE = "rbxthumb://type=Asset&id=" .. LOGO_ID .. "&w=420&h=420"
local gui = Instance.new("ScreenGui")
gui.Name = "JeffzinGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 60
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = guiParent()

function logo(parent, size)
	local holder = Instance.new("Frame")
	holder.Size = UDim2.fromOffset(size, size)
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Parent = parent
	local img = Instance.new("ImageLabel")
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.ScaleType = Enum.ScaleType.Stretch
	img.Parent = holder
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = IMG_RATIO
	ar.AspectType = Enum.AspectType.FitWithinMaxSize
	ar.DominantAxis = Enum.DominantAxis.Width
	ar.Parent = img
	if LOGO_ID ~= 0 then
		img.Image = LOGO_IMAGE
		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync({ img })
			end)
		end)
	end
	return holder
end

function label(parent, txt, size, font, color)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = txt or ""
	l.TextSize = math.floor(size or 14)
	l.Font = font or Enum.Font.GothamMedium
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

toast = Instance.new("TextLabel")
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 16)
toast.Size = UDim2.fromOffset(460, 34)
toast.BackgroundColor3 = Color3.fromRGB(18, 8, 10)
toast.BackgroundTransparency = 0.08
toast.Text = ""
toast.Font = Enum.Font.GothamMedium
toast.TextSize = 14
toast.TextColor3 = Color3.new(1, 1, 1)
toast.Visible = false
toast.ZIndex = 30
toast.Parent = gui
corner(toast, 10)
stroke(toast, 1.4)

local float = Instance.new("TextButton")
float.Size = UDim2.fromOffset(56, 56)
float.Position = UDim2.new(0, 18, 0.45, 0)
float.BackgroundColor3 = Color3.fromRGB(20, 10, 12)
float.BackgroundTransparency = 0.12
float.Text = ""
float.AutoButtonColor = false
float.Visible = false
float.Parent = gui
corner(float, 28)
stroke(float, 2)
local fl = logo(float, 40)
fl.Position = UDim2.fromOffset(8, 8)

local main = Instance.new("Frame")
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Size = UDim2.fromOffset(WIN_W, WIN_H)
main.Position = UDim2.fromScale(0.5, 0.5)
main.BackgroundColor3 = Color3.new(1, 1, 1)
main.BackgroundTransparency = 0.04
main.ClipsDescendants = true
main.Active = true
main.Visible = false
main.Parent = gui
corner(main, 20)
stroke(main, 2)
grad(main, Color3.fromRGB(46, 14, 20), Color3.fromRGB(12, 7, 9), 90)
local scale = Instance.new("UIScale")
scale.Parent = main

function fitScale()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local vp = cam.ViewportSize
	local s = math.min((vp.X - 20) / WIN_W, (vp.Y - 20) / WIN_H, 1)
	scale.Scale = math.clamp(s, 0.52, 1)
end
fitScale()
if workspace.CurrentCamera then
	track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScale))
end

local head = Instance.new("Frame")
head.Size = UDim2.new(1, 0, 0, 54)
head.BackgroundTransparency = 1
head.Active = true
head.Parent = main
local hl = logo(head, 38)
hl.Position = UDim2.fromOffset(14, 8)
local title = label(head, "jeffzin Gui", 18, Enum.Font.GothamBold)
title.Size = UDim2.fromOffset(280, 22)
title.Position = UDim2.fromOffset(60, 6)
local userL = label(head, player.DisplayName .. "  ·  " .. GAME_NAME, 12, Enum.Font.Gotham, MUTED)
userL.Size = UDim2.fromOffset(340, 16)
userL.Position = UDim2.fromOffset(60, 30)
local line = Instance.new("Frame")
line.Size = UDim2.new(1, -28, 0, 2)
line.Position = UDim2.fromOffset(14, 54)
line.BorderSizePixel = 0
line.BackgroundColor3 = Color3.new(1, 1, 1)
line.Parent = main
grad(line, ACCENT, ACCENT2, 0)

function headBtn(txt, x)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(30, 30)
	b.Position = UDim2.new(1, x, 0, 12)
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.BackgroundTransparency = 0.88
	b.Text = txt
	b.Font = Enum.Font.GothamBold
	b.TextSize = 16
	b.TextColor3 = Color3.new(1, 1, 1)
	b.AutoButtonColor = false
	b.Parent = head
	corner(b, 8)
	return b
end
local minBtn, closeBtn = headBtn("-", -78), headBtn("X", -42)

local sideScroll = Instance.new("ScrollingFrame")
sideScroll.Size = UDim2.new(0, 150, 1, -72)
sideScroll.Position = UDim2.fromOffset(12, 64)
sideScroll.BackgroundTransparency = 1
sideScroll.BorderSizePixel = 0
sideScroll.ScrollBarThickness = 3
sideScroll.ScrollBarImageColor3 = ACCENT
sideScroll.CanvasSize = UDim2.new()
sideScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
sideScroll.Parent = main
local sideLay = Instance.new("UIListLayout")
sideLay.Padding = UDim.new(0, 8)
sideLay.SortOrder = Enum.SortOrder.LayoutOrder
sideLay.Parent = sideScroll

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -188, 1, -72)
content.Position = UDim2.fromOffset(174, 64)
content.BackgroundTransparency = 1
content.Parent = main

local pages, tabBtns = {}, {}
local currentTab = nil

function selectTab(id)
	currentTab = id
	for n, p in pairs(pages) do
		p.Visible = n == id
	end
	for n, t in pairs(tabBtns) do
		tween(t.btn, 0.18, { BackgroundTransparency = n == id and 0.05 or 0.45 })
		t.ind.Visible = n == id
	end
end

function addTab(id, name, order, visible)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -4, 0, 40)
	b.BackgroundColor3 = CARD
	b.BackgroundTransparency = 0.45
	b.Text = ""
	b.AutoButtonColor = false
	b.LayoutOrder = order
	b.Visible = visible ~= false
	b.Parent = sideScroll
	corner(b, 12)
	local ind = Instance.new("Frame")
	ind.Size = UDim2.fromOffset(4, 18)
	ind.Position = UDim2.new(0, 2, 0.5, -9)
	ind.BackgroundColor3 = ACCENT
	ind.Visible = false
	ind.Parent = b
	corner(ind, 2)
	local tx = label(b, name, 14, Enum.Font.GothamBold)
	tx.Size = UDim2.new(1, -24, 1, 0)
	tx.Position = UDim2.fromOffset(16, 0)
	local p = Instance.new("ScrollingFrame")
	p.Size = UDim2.fromScale(1, 1)
	p.BackgroundTransparency = 1
	p.BorderSizePixel = 0
	p.ScrollBarThickness = 4
	p.ScrollBarImageColor3 = ACCENT
	p.CanvasSize = UDim2.new()
	p.AutomaticCanvasSize = Enum.AutomaticSize.Y
	p.Visible = false
	p.Parent = content
	local lay = Instance.new("UIListLayout")
	lay.Padding = UDim.new(0, 8)
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Parent = p
	local pad = Instance.new("UIPadding")
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 6)
	pad.Parent = p
	pages[id] = p
	tabBtns[id] = { btn = b, ind = ind }
	b.MouseButton1Click:Connect(function()
		selectTab(id)
	end)
	return p
end

local orders = {}
function order(parent)
	orders[parent] = (orders[parent] or 0) + 1
	return orders[parent]
end

function card(parent, h)
	local r = Instance.new("Frame")
	r.Size = UDim2.new(1, 0, 0, h)
	r.BackgroundColor3 = CARD
	r.BackgroundTransparency = 0.12
	r.LayoutOrder = order(parent)
	r.Active = true
	r.Parent = parent
	corner(r, 12)
	return r
end

function section(parent, text)
	local l = label(parent, text, 13, Enum.Font.GothamBold, ACCENT)
	l.Size = UDim2.new(1, 0, 0, 18)
	l.LayoutOrder = order(parent)
	return l
end

function tip(parent, h, text)
	local r = card(parent, h)
	local l = label(r, text, 12, Enum.Font.Gotham, MUTED)
	l.Size = UDim2.new(1, -20, 1, 0)
	l.Position = UDim2.fromOffset(10, 0)
	l.TextWrapped = true
	l.TextYAlignment = Enum.TextYAlignment.Center
	return l
end

function makeToggle(parent, text, key, initial, onClick)
	local r = card(parent, 46)
	local l = label(r, text, 14)
	l.Size = UDim2.new(1, -84, 1, 0)
	l.Position = UDim2.fromOffset(14, 0)
	local sw = Instance.new("TextButton")
	sw.Size = UDim2.fromOffset(52, 26)
	sw.Position = UDim2.new(1, -64, 0.5, -13)
	sw.BackgroundColor3 = OFF
	sw.Text = ""
	sw.AutoButtonColor = false
	sw.Parent = r
	corner(sw, 13)
	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(20, 20)
	knob.Position = UDim2.fromOffset(3, 3)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.Parent = sw
	corner(knob, 10)
	local function setVisual(on)
		tween(sw, 0.18, { BackgroundColor3 = on and ACCENT or OFF })
		tween(knob, 0.18, { Position = on and UDim2.fromOffset(29, 3) or UDim2.fromOffset(3, 3) })
	end
	setVisual(initial)
	sw.MouseButton1Click:Connect(onClick)
	if key then
		visuals[key] = setVisual
	end
	return setVisual
end

function makeSlider(parent, name, min, max, default, onChange)
	local r = card(parent, 58)
	local l = label(r, name, 14)
	l.Size = UDim2.new(0.62, 0, 0, 28)
	l.Position = UDim2.fromOffset(14, 2)
	local v = label(r, tostring(default), 14, Enum.Font.GothamBold, ACCENT)
	v.Size = UDim2.fromOffset(70, 28)
	v.Position = UDim2.new(1, -82, 0, 2)
	v.TextXAlignment = Enum.TextXAlignment.Right
	local track = Instance.new("Frame")
	track.Size = UDim2.new(1, -28, 0, 8)
	track.Position = UDim2.fromOffset(14, 38)
	track.BackgroundColor3 = OFF
	track.Active = true
	track.Parent = r
	corner(track, 4)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.Parent = track
	corner(fill, 4)
	grad(fill, ACCENT, ACCENT2, 0)
	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(16, 16)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.Parent = track
	corner(knob, 8)
	local function setRel(rel, silent)
		rel = math.clamp(rel, 0, 1)
		local val = math.floor(min + (max - min) * rel + 0.5)
		fill.Size = UDim2.fromScale(rel, 1)
		knob.Position = UDim2.new(rel, -8, 0.5, -8)
		v.Text = tostring(val)
		if not silent then
			onChange(val)
		end
		return val
	end
	local function fromX(x)
		local w = track.AbsoluteSize.X
		if w <= 0 then
			return
		end
		setRel((x - track.AbsolutePosition.X) / w, false)
	end
	r.InputBegan:Connect(function(i)
		if isPress(i) then
			activeSlider = fromX
			fromX(i.Position.X)
		end
	end)
	setRel((default - min) / math.max(1, max - min), true)
	return function(val)
		setRel((val - min) / math.max(1, max - min), true)
	end
end

function makeButton(parent, text, onClick)
	local bg = Instance.new("Frame")
	bg.Size = UDim2.new(1, 0, 0, 40)
	bg.BackgroundColor3 = Color3.new(1, 1, 1)
	bg.LayoutOrder = order(parent)
	bg.Parent = parent
	corner(bg, 12)
	grad(bg, ACCENT, ACCENT2, 0)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromScale(1, 1)
	b.BackgroundTransparency = 1
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Parent = bg
	b.MouseButton1Click:Connect(function()
		pcall(onClick)
	end)
	return b
end

function makeGhost(parent, text, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 36)
	b.BackgroundColor3 = CARD
	b.BackgroundTransparency = 0.05
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.TextColor3 = Color3.new(1, 1, 1)
	b.AutoButtonColor = false
	b.LayoutOrder = order(parent)
	b.Parent = parent
	corner(b, 10)
	b.MouseButton1Click:Connect(function()
		pcall(onClick)
	end)
	return b
end

function row2(parent, aTxt, aFn, bTxt, bFn)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 40)
	row.BackgroundTransparency = 1
	row.LayoutOrder = order(parent)
	row.Parent = parent
	local function btn(txt, xScale, fn)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0.5, -4, 1, 0)
		b.Position = UDim2.new(xScale, xScale == 0 and 0 or 4, 0, 0)
		b.BackgroundColor3 = CARD
		b.BackgroundTransparency = 0.05
		b.Text = txt
		b.Font = Enum.Font.GothamBold
		b.TextSize = 14
		b.TextColor3 = Color3.new(1, 1, 1)
		b.AutoButtonColor = false
		b.Parent = row
		corner(b, 10)
		b.MouseButton1Click:Connect(function()
			pcall(fn)
		end)
	end
	btn(aTxt, 0, aFn)
	btn(bTxt, 0.5, bFn)
end

function holdRow(parent, leftTxt, rightTxt, onLeft, onRight)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 42)
	row.BackgroundTransparency = 1
	row.LayoutOrder = order(parent)
	row.Parent = parent
	local function btn(txt, xs, setter)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0.5, -4, 1, 0)
		b.Position = UDim2.new(xs, xs == 0 and 0 or 4, 0, 0)
		b.BackgroundColor3 = CARD
		b.BackgroundTransparency = 0.08
		b.Text = txt
		b.Font = Enum.Font.GothamBold
		b.TextSize = 15
		b.TextColor3 = Color3.new(1, 1, 1)
		b.AutoButtonColor = false
		b.Parent = row
		corner(b, 12)
		b.InputBegan:Connect(function(i)
			if isPress(i) then
				setter(true)
				tween(b, 0.1, { BackgroundColor3 = ACCENT })
			end
		end)
		b.InputEnded:Connect(function(i)
			if isPress(i) then
				setter(false)
				tween(b, 0.1, { BackgroundColor3 = CARD })
			end
		end)
	end
	btn(leftTxt, 0, onLeft)
	btn(rightTxt, 0.5, onRight)
end

-- paginas
local pgHome = addTab("home", "Inicio", 1, true)
local pgMove = addTab("move", "Movimento", 2, true)
local pgPlr = addTab("players", "Players", 3, true)
local pgEsp = addTab("esp", "ESP", 4, true)
local pgWorld = addTab("world", "Mundo", 5, true)
local pgNDS = addTab("nds", "Desastre", 6, GAME == "NDS")
local pgMM2 = addTab("mm2", "Mystery", 7, GAME == "MM2")
-- Brookhaven (varias abas)
local pgBHCars = addTab("bh_cars", "Carros", 8, GAME == "BH")
local pgBHCity = addTab("bh_city", "Cidade", 9, GAME == "BH")
local pgBHFun = addTab("bh_fun", "Fun", 10, GAME == "BH")
-- Blox Fruits (varias abas)
local pgBFFarm = addTab("bf_farm", "Farm", 8, GAME == "BF")
local pgBFFight = addTab("bf_fight", "Combate", 9, GAME == "BF")
local pgBFShop = addTab("bf_shop", "Loja", 10, GAME == "BF")
local pgBFMore = addTab("bf_more", "Extra", 11, GAME == "BF")
local pgBH = pgBHCars
local pgBF = pgBFFarm

function applyTabVisibility(gameKey)
	gameKey = gameKey or GAME
	for id, t in pairs(tabBtns) do
		local show = false
		if id == "home" or id == "move" or id == "players" or id == "esp" or id == "world" then
			show = true
		elseif gameKey == "NDS" and id == "nds" then
			show = true
		elseif gameKey == "MM2" and id == "mm2" then
			show = true
		elseif gameKey == "BH" and (id == "bh_cars" or id == "bh_city" or id == "bh_fun" or id == "bh") then
			show = true
		elseif gameKey == "BF" and tostring(id):find("bf") then
			show = true
		end
		t.btn.Visible = show
	end
end

section(pgHome, "JOGO")
tip(pgHome, 52, "Detectado: " .. GAME_NAME .. "\nPlace " .. tostring(game.PlaceId) .. "  ·  Universe " .. tostring(game.GameId))
section(pgHome, "TECLAS")
tip(pgHome, 78, "Teclas padrao: F fly  E sobe  Q desce  N noclip  G god  V invis\nRightShift menu  End panic  (salvas no config)")
makeToggle(pgHome, "Anti-AFK reforçado", "AntiAFK", true, function()
	State.AntiAFK = not State.AntiAFK
	syncVisual("AntiAFK")
	notify(State.AntiAFK and "Anti-AFK ligado" or "Anti-AFK off")
end)
section(pgHome, "TECLAS ( salva no config )")
tip(pgHome, 40, "Nomes iguais ao Roblox: F, G, V, N, E, Q, RightShift, End, LeftControl...")
local function bindField(label, stateKey)
	local box = Instance.new("TextBox")
	box.Size = UDim2.new(1, 0, 0, 32)
	box.BackgroundColor3 = CARD
	box.BackgroundTransparency = 0.1
	box.Text = label .. " = " .. tostring(State[stateKey] or "")
	box.PlaceholderText = label
	box.Font = Enum.Font.Gotham
	box.TextSize = 13
	box.TextColor3 = Color3.new(1, 1, 1)
	box.ClearTextOnFocus = false
	box.LayoutOrder = order(pgHome)
	box.Parent = pgHome
	corner(box, 10)
	box.FocusLost:Connect(function()
		local t = box.Text:gsub("^%s*" .. label .. "%s*=%s*", ""):gsub("%s+", "")
		if t ~= "" then
			State[stateKey] = t
			box.Text = label .. " = " .. t
			notify(label .. " → " .. t)
		end
	end)
end
bindField("Fly", "BindFly")
bindField("God", "BindGod")
bindField("Invis", "BindInvis")
bindField("Noclip", "BindNoclip")
makeButton(pgHome, "Desligar tudo", panic)
row2(pgHome, "Rejoin", function()
	if State.AutoExecute then
		setupAutoExecute()
	end
	notify("Entrando de novo...")
	TeleportService:Teleport(game.PlaceId, player)
end, "Trocar servidor", function()
	if State.AutoExecute then
		setupAutoExecute()
	end
	serverHop()
end)
section(pgHome, "CONFIG")
row2(pgHome, "Salvar config", function()
	saveConfig()
end, "Carregar config", function()
	loadConfig(false)
end)
makeToggle(pgHome, "Auto execute ao trocar servidor", "AutoExecute", State.AutoExecute, function()
	State.AutoExecute = not State.AutoExecute
	syncVisual("AutoExecute")
	if State.AutoExecute then
		local ok = setupAutoExecute()
		if ok then
			notify("Auto execute ligado — salva o .lua no executor")
		else
			notify("Ligado, mas executor sem queue_on_teleport ou sem arquivo")
		end
	else
		notify("Auto execute off")
	end
end)
tip(pgHome, 52, "Auto execute: ao Rejoin / Server Hop o script tenta rodar sozinho. Salva este arquivo como JeffzinHub_Completo.lua na pasta do executor (writefile/readfile).")
makeGhost(pgHome, "Ativar fila de auto execute agora", function()
	State.AutoExecute = true
	syncVisual("AutoExecute")
	if setupAutoExecute() then
		notify("Fila pronta pro proximo teleport")
	else
		notify("Falha: precisa queue_on_teleport + arquivo JeffzinHub_Completo.lua")
	end
end)
section(pgHome, "FORCAR JOGO (se detectou errado)")
tip(pgHome, 40, "So o jogo detectado abre a aba certa. Se errou, force abaixo — isso NAO mistura opcoes de outros jogos na logica.")
row2(pgHome, "Forcar NDS", function()
	GAME, GAME_NAME = "NDS", PLACE.NDS.title
	applyTabVisibility("NDS")
	userL.Text = player.DisplayName .. "  ·  " .. GAME_NAME
	selectTab("nds")
	notify("Forcado: Natural Disaster")
end, "Forcar MM2", function()
	GAME, GAME_NAME = "MM2", PLACE.MM2.title
	applyTabVisibility("MM2")
	userL.Text = player.DisplayName .. "  ·  " .. GAME_NAME
	selectTab("mm2")
	notify("Forcado: Murder Mystery 2")
end)
row2(pgHome, "Forcar Brookhaven", function()
	GAME, GAME_NAME = "BH", PLACE.BH.title
	applyTabVisibility("BH")
	userL.Text = player.DisplayName .. "  ·  " .. GAME_NAME
	selectTab("bh_cars")
	notify("Forcado: Brookhaven")
end, "Forcar Blox Fruits", function()
	GAME, GAME_NAME = "BF", PLACE.BF.title
	applyTabVisibility("BF")
	userL.Text = player.DisplayName .. "  ·  " .. GAME_NAME
	selectTab("bf_farm")
	notify("Forcado: Blox Fruits")
end)
makeGhost(pgHome, "Modo Universal (sem aba de jogo)", function()
	GAME, GAME_NAME = "UNI", "Universal"
	applyTabVisibility("UNI")
	userL.Text = player.DisplayName .. "  ·  " .. GAME_NAME
	selectTab("home")
	notify("Modo universal")
end)

section(pgMove, "FLY")
makeToggle(pgMove, "Ativar Fly   (F)", "Fly", false, toggleFly)
makeSlider(pgMove, "Velocidade do Fly", 10, 300, State.FlySpeed, function(v)
	State.FlySpeed = v
end)
holdRow(pgMove, "Subir  (E)", "Descer  (Q)", function(v)
	goUp = v
end, function(v)
	goDown = v
end)
section(pgMove, "PERSONAGEM")
makeToggle(pgMove, "Speed", "SpeedOn", false, function()
	State.SpeedOn = not State.SpeedOn
	if not State.SpeedOn then
		local hum = getHum()
		if hum then hum.WalkSpeed = 16 end
	end
	applyMove()
	syncVisual("SpeedOn")
end)
makeSlider(pgMove, "WalkSpeed", 16, 250, 16, function(v)
	State.Speed = v
	State.SpeedOn = true
	syncVisual("SpeedOn")
	applyMove()
end)
makeToggle(pgMove, "Pulo alto", "JumpOn", false, function()
	State.JumpOn = not State.JumpOn
	if not State.JumpOn then
		local hum = getHum()
		if hum then
			hum.JumpPower = 50
		end
	end
	applyMove()
	syncVisual("JumpOn")
end)
makeSlider(pgMove, "JumpPower", 50, 350, 50, function(v)
	State.Jump = v
	State.JumpOn = true
	syncVisual("JumpOn")
	applyMove()
end)
makeToggle(pgMove, "Noclip   (N)", "Noclip", false, function()
	State.Noclip = not State.Noclip
	syncVisual("Noclip")
end)
makeToggle(pgMove, "Pulo infinito", "InfJump", false, function()
	State.InfJump = not State.InfJump
	syncVisual("InfJump")
end)
makeToggle(pgMove, "God / vida no client   (G)", "God", false, function()
	State.God = not State.God
	syncVisual("God")
	notify(State.God and "God local ligado" or "God off")
end)
makeToggle(pgMove, "Invisibilidade   (V)", "Invis", false, function()
	setInvis(not State.Invis)
	notify(State.Invis and "Invisivel (contorno so pra tu)" or "Visivel de novo")
end)
makeToggle(pgMove, "Girar", "Spin", false, function()
	State.Spin = not State.Spin
	syncVisual("Spin")
end)
makeToggle(pgMove, "Plataforma nos pes", "Platform", false, function()
	State.Platform = not State.Platform
	if not State.Platform and platformPart then
		platformPart:Destroy()
		platformPart = nil
	end
	syncVisual("Platform")
end)
makeButton(pgMove, "Resetar speed e pulo", function()
	State.SpeedOn = false
	State.JumpOn = false
	State.Speed = 16
	State.Jump = 50
	local hum = getHum()
	if hum then
		hum.WalkSpeed = 16
		hum.UseJumpPower = true
		hum.JumpPower = 50
	end
	syncVisual("SpeedOn")
	syncVisual("JumpOn")
	notify("Speed e pulo resetados")
end)
tip(pgMove, 48, "God trava a vida no teu client. Em desastre o servidor ainda pode matar — sobe de fly. Invis muda a transparencia do corpo (os outros deixam de te ver se a rede aceitar).")

-- PLAYERS
local targetLabel
local rowCard = card(pgPlr, 36)
targetLabel = label(rowCard, "Alvo: nenhum", 14, Enum.Font.GothamBold)
targetLabel.Size = UDim2.new(1, -16, 1, 0)
targetLabel.Position = UDim2.fromOffset(12, 0)

function selected()
	local plr = State.Selected
	if plr and plr.Parent then
		return plr
	end
	notify("Escolhe um jogador na lista")
	return nil
end

function refreshTarget()
	local plr = State.Selected
	if targetLabel then
		targetLabel.Text = (plr and plr.Parent) and ("Alvo: " .. plr.DisplayName .. "  (@" .. plr.Name .. ")") or "Alvo: nenhum"
	end
end

-- Fling so em jogos que faz sentido (NDS / MM2 / Brook). Blox Fruits NAO mostra fling.
local SHOW_FLING = (GAME == "NDS" or GAME == "MM2" or GAME == "BH" or GAME == "UNI")
row2(pgPlr, "Teleportar", function()
	local plr = selected()
	if not plr then return end
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if hrp then
		tpCF(hrp.CFrame * CFrame.new(0, 0, 3))
		notify("Foi ate " .. plr.DisplayName)
	end
end, SHOW_FLING and "Fling" or "Trazer perto", function()
	local plr = selected()
	if not plr then return end
	if SHOW_FLING then
		fling(plr)
	else
		local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		local me = getHRP()
		if hrp and me then
			-- no BF so teleporta em voce perto dele (sem fling)
			tpCF(hrp.CFrame * CFrame.new(0, 0, 4))
			notify("Foi perto de " .. plr.DisplayName)
		end
	end
end)
row2(pgPlr, "Spectar", function()
	local plr = selected()
	if plr then spectate(plr) end
end, "Parar spectate", function()
	spectate(nil)
end)
row2(pgPlr, "Seguir", function()
	if not selected() then return end
	State.Follow = not State.Follow
	State.HeadSit = false
	notify(State.Follow and "Seguindo" or "Parou de seguir")
end, "Na cabeca", function()
	if not selected() then return end
	State.HeadSit = not State.HeadSit
	State.Follow = false
	notify(State.HeadSit and "Em cima da cabeca" or "Desceu")
end)
if SHOW_FLING then
	row2(pgPlr, "Voltar do fling", function()
		if returnSaved() then
			notify("Voltou pra posicao do fling")
		else
			notify("Nenhuma posicao salva. Faz um fling antes.")
		end
	end, "Copiar nome", function()
		local plr = selected()
		if plr then copyText(plr.Name) end
	end)
	makeToggle(pgPlr, "Anti-fling (te protege)", "AntiFling", false, function()
		State.AntiFling = not State.AntiFling
		syncVisual("AntiFling")
	end)
else
	makeGhost(pgPlr, "Copiar nome do selecionado", function()
		local plr = selected()
		if plr then copyText(plr.Name) end
	end)
end
makeToggle(pgPlr, "Click TP (clica no chao)", "ClickTP", false, function()
	State.ClickTP = not State.ClickTP
	syncVisual("ClickTP")
	notify(State.ClickTP and "Click TP ligado" or "Click TP off")
end)

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, 0, 0, 34)
searchBox.BackgroundColor3 = CARD
searchBox.BackgroundTransparency = 0.05
searchBox.Text = ""
searchBox.PlaceholderText = "Buscar jogador..."
searchBox.PlaceholderColor3 = MUTED
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 14
searchBox.TextColor3 = Color3.new(1, 1, 1)
searchBox.ClearTextOnFocus = false
searchBox.LayoutOrder = order(pgPlr)
searchBox.Parent = pgPlr
corner(searchBox, 10)

local listHolder = Instance.new("Frame")
listHolder.BackgroundTransparency = 1
listHolder.Size = UDim2.new(1, 0, 0, 0)
listHolder.AutomaticSize = Enum.AutomaticSize.Y
listHolder.LayoutOrder = order(pgPlr)
listHolder.Parent = pgPlr
local listLay = Instance.new("UIListLayout")
listLay.Padding = UDim.new(0, 6)
listLay.SortOrder = Enum.SortOrder.LayoutOrder
listLay.Parent = listHolder

function rebuildPlayers()
	for _, c in ipairs(listHolder:GetChildren()) do
		if c:IsA("TextButton") then
			c:Destroy()
		end
	end
	local q = searchBox.Text:lower()
	local i = 0
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then
			local blob = (plr.DisplayName .. " " .. plr.Name):lower()
			if q == "" or blob:find(q, 1, true) then
				i += 1
				cacheFriend(plr)
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1, 0, 0, 36)
				b.BackgroundColor3 = (State.Selected == plr) and ACCENT2 or CARD
				b.BackgroundTransparency = 0.08
				b.Text = ""
				b.AutoButtonColor = false
				b.LayoutOrder = i
				b.Parent = listHolder
				corner(b, 10)
				local my = getHRP()
				local thr = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
				local dist = (my and thr) and math.floor((my.Position - thr.Position).Magnitude) or nil
				local role = ""
				if GAME == "MM2" then
					role = "  ·  " .. getRole(plr)
				end
				local nm = label(b, plr.DisplayName .. role, 13, Enum.Font.GothamBold)
				nm.Size = UDim2.new(1, -70, 1, 0)
				nm.Position = UDim2.fromOffset(10, 0)
				local ds = label(b, dist and (dist .. "m") or "...", 12, Enum.Font.Gotham, MUTED)
				ds.Size = UDim2.fromOffset(54, 36)
				ds.Position = UDim2.new(1, -60, 0, 0)
				ds.TextXAlignment = Enum.TextXAlignment.Right
				ds.Name = "Dist"
				b:SetAttribute("Uid", plr.UserId)
				b.MouseButton1Click:Connect(function()
					State.Selected = plr
					refreshTarget()
					rebuildPlayers()
				end)
			end
		end
	end
	if i == 0 then
		local empty = Instance.new("TextButton")
		empty.Size = UDim2.new(1, 0, 0, 32)
		empty.BackgroundTransparency = 1
		empty.Text = "Ninguem nessa busca"
		empty.Font = Enum.Font.Gotham
		empty.TextSize = 13
		empty.TextColor3 = MUTED
		empty.Parent = listHolder
	end
end

searchBox:GetPropertyChangedSignal("Text"):Connect(rebuildPlayers)
makeGhost(pgPlr, "Atualizar lista", rebuildPlayers)
if SHOW_FLING then
	tip(pgPlr, 44, "Fling: escolhe o player, vai ate ele, empurra. Aperta F pra voltar voando. No Blox Fruits o fling fica oculto.")
else
	tip(pgPlr, 36, "Blox Fruits: sem fling. Usa TP, spectate e seguir.")
end

-- ESP comeca DESLIGADO — so liga se tu ativar (ou se a config salva tiver ligado)
makeToggle(pgEsp, "ESP atraves da parede", "ESP", State.ESP, function()
	State.ESP = not State.ESP
	syncVisual("ESP")
	notify(State.ESP and "ESP ligado" or "ESP off")
end)
makeToggle(pgEsp, "ESP linha", "Tracers", State.Tracers, function()
	State.Tracers = not State.Tracers
	syncVisual("Tracers")
end)
makeToggle(pgEsp, "Nome e distancia", "Names", State.Names, function()
	State.Names = not State.Names
	syncVisual("Names")
end)
makeToggle(pgEsp, "Vida", "HealthBar", State.HealthBar, function()
	State.HealthBar = not State.HealthBar
	syncVisual("HealthBar")
end)
-- Filtros de papel so no Murder Mystery 2 (nao aparece no NDS / Brook)
if GAME == "MM2" then
	section(pgEsp, "MURDER MYSTERY — FILTRO")
	tip(pgEsp, 44, "Inocente verde, Sheriff azul, Murder vermelho, Heroi amarelo. Desmarca o que nao quiser ver.")
	makeToggle(pgEsp, "Murder (vermelho)", "ShowMurder", true, function()
		State.ShowMurder = not State.ShowMurder
		syncVisual("ShowMurder")
	end)
	makeToggle(pgEsp, "Sheriff (azul)", "ShowSheriff", true, function()
		State.ShowSheriff = not State.ShowSheriff
		syncVisual("ShowSheriff")
	end)
	makeToggle(pgEsp, "Heroi (amarelo)", "ShowHero", true, function()
		State.ShowHero = not State.ShowHero
		syncVisual("ShowHero")
	end)
	makeToggle(pgEsp, "Inocente (verde)", "ShowInnocent", true, function()
		State.ShowInnocent = not State.ShowInnocent
		syncVisual("ShowInnocent")
	end)
	makeToggle(pgEsp, "Lobby (cinza, antes da rodada)", "ShowLobby", false, function()
		State.ShowLobby = not State.ShowLobby
		syncVisual("ShowLobby")
	end)
end

-- MUNDO
makeToggle(pgWorld, "Fullbright", "Fullbright", false, function()
	setFullbright(not State.Fullbright)
end)
makeToggle(pgWorld, "Sem neblina", "NoFog", false, function()
	State.NoFog = not State.NoFog
	if not State.NoFog and lightBackup and not State.Fullbright then
		Lighting.FogEnd = lightBackup.FogEnd
		Lighting.FogStart = lightBackup.FogStart
	end
	syncVisual("NoFog")
end)
makeToggle(pgWorld, "Travar hora", "ClockOn", false, function()
	State.ClockOn = not State.ClockOn
	syncVisual("ClockOn")
end)
makeSlider(pgWorld, "Hora do dia", 0, 24, 14, function(v)
	State.Clock = v
	State.ClockOn = true
	syncVisual("ClockOn")
	Lighting.ClockTime = v
end)
makeToggle(pgWorld, "Gravidade custom", "GravityOn", false, function()
	State.GravityOn = not State.GravityOn
	if not State.GravityOn then
		workspace.Gravity = gravity0
	end
	syncVisual("GravityOn")
end)
makeSlider(pgWorld, "Gravidade", 0, 300, math.floor(gravity0 + 0.5), function(v)
	State.Gravity = v
	State.GravityOn = true
	syncVisual("GravityOn")
	workspace.Gravity = v
end)
makeToggle(pgWorld, "Zoom da camera infinito", "Zoom", false, function()
	State.Zoom = not State.Zoom
	if not State.Zoom then
		player.CameraMaxZoomDistance = 128
	end
	syncVisual("Zoom")
end)
makeToggle(pgWorld, "Anti-void", "AntiVoid", false, function()
	State.AntiVoid = not State.AntiVoid
	syncVisual("AntiVoid")
end)
makeSlider(pgWorld, "Chao do void (Y)", -200, 50, -20, function(v)
	State.VoidY = v
end)
section(pgWorld, "WAYPOINTS")
local wpName = Instance.new("TextBox")
wpName.Size = UDim2.new(1, 0, 0, 34)
wpName.BackgroundColor3 = CARD
wpName.Text = ""
wpName.PlaceholderText = "Nome do ponto"
wpName.PlaceholderColor3 = MUTED
wpName.Font = Enum.Font.Gotham
wpName.TextSize = 14
wpName.TextColor3 = Color3.new(1, 1, 1)
wpName.ClearTextOnFocus = false
wpName.LayoutOrder = order(pgWorld)
wpName.Parent = pgWorld
corner(wpName, 10)
local wpList = Instance.new("Frame")
wpList.BackgroundTransparency = 1
wpList.Size = UDim2.new(1, 0, 0, 0)
wpList.AutomaticSize = Enum.AutomaticSize.Y
wpList.LayoutOrder = order(pgWorld)
wpList.Parent = pgWorld
local wpLay = Instance.new("UIListLayout")
wpLay.Padding = UDim.new(0, 6)
wpLay.Parent = wpList

function rebuildWP()
	for _, c in ipairs(wpList:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	for idx, wp in ipairs(waypoints) do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 34)
		row.BackgroundColor3 = CARD
		row.BackgroundTransparency = 0.1
		row.Parent = wpList
		corner(row, 8)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, -40, 1, 0)
		b.BackgroundTransparency = 1
		b.Text = "  " .. wp.name
		b.Font = Enum.Font.GothamBold
		b.TextSize = 13
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Parent = row
		b.MouseButton1Click:Connect(function()
			tpCF(wp.cf)
			notify("TP: " .. wp.name)
		end)
		local x = Instance.new("TextButton")
		x.Size = UDim2.fromOffset(28, 28)
		x.Position = UDim2.new(1, -31, 0.5, -14)
		x.BackgroundTransparency = 1
		x.Text = "X"
		x.Font = Enum.Font.GothamBold
		x.TextSize = 14
		x.TextColor3 = ACCENT
		x.Parent = row
		x.MouseButton1Click:Connect(function()
			table.remove(waypoints, idx)
			rebuildWP()
		end)
	end
end

makeButton(pgWorld, "Salvar onde estou", function()
	local hrp = getHRP()
	if not hrp then return end
	local name = wpName.Text
	if name == "" then
		name = "Ponto " .. tostring(#waypoints + 1)
	end
	table.insert(waypoints, { name = name, cf = hrp.CFrame })
	wpName.Text = ""
	rebuildWP()
	notify("Salvou " .. name)
end)
makeGhost(pgWorld, "Boost de FPS (sombras, particulas)", function()
	Lighting.GlobalShadows = false
	for _, v in ipairs(Lighting:GetChildren()) do
		if v:IsA("PostEffect") then
			v.Enabled = false
		end
	end
	pcall(function()
		settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
	end)
	local n = 0
	for _, v in ipairs(workspace:GetDescendants()) do
		if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") or v:IsA("Sparkles") then
			v.Enabled = false
			n += 1
		end
		if n > 1500 then break end
	end
	notify("FPS boost aplicado")
end)

-- NDS
local disasterLabel = tip(pgNDS, 40, "Desastre: lendo o mapa...")
section(pgNDS, "SOBREVIVER")
makeToggle(pgNDS, "Auto subir quando vier desastre", "AutoRise", false, function()
	State.AutoRise = not State.AutoRise
	syncVisual("AutoRise")
end)
makeButton(pgNDS, "TP pro alto (plataforma)", tpSky)
makeButton(pgNDS, "TP no balao / heli", tpEscape)
makeGhost(pgNDS, "Desligar toque da lava/tsunami (local)", neutralizeTouch)
makeToggle(pgNDS, "Travar no ar", "AnchorAir", false, function()
	State.AnchorAir = not State.AnchorAir
	local hrp = getHRP()
	if hrp and not State.AnchorAir then
		hrp.Anchored = false
	end
	syncVisual("AnchorAir")
end)
tip(pgNDS, 44, "ESP e movimento nas abas ESP / Movimento. Players: TP e fling (NDS).")

-- MM2
local myRoleLabel = tip(pgMM2, 36, "Teu papel: ...")

section(pgNDS, "MAIS SOBREVIVENCIA")
makeButton(pgNDS, "Plataforma segura no ceu", function()
	makeSafePlatform()
end)
makeButton(pgNDS, "Pegar balloon perto", function()
	tryGrabBalloon()
end)

makeToggle(pgNDS, "Andar na agua", "WalkWater", false, function()
	State.WalkWater = not State.WalkWater
	syncVisual("WalkWater")
end)
makeToggle(pgNDS, "Pouso suave (anti queda)", "SoftLand", true, function()
	State.SoftLand = not State.SoftLand
	syncVisual("SoftLand")
end)
makeToggle(pgNDS, "Sem colisao com players", "NoPlayerCollide", false, function()
	State.NoPlayerCollide = not State.NoPlayerCollide
	syncVisual("NoPlayerCollide")
end)
row2(pgNDS, "TP ponto mais alto", function()
	tpHighestPoint()
end, "TP centro do mapa", function()
	tpMapCenter()
end)
row2(pgNDS, "TP Lobby", function()
	tpIslandByKeyword("Lobby")
end, "Fullbright", function()
	setFullbright(not State.Fullbright)
end)
makeGhost(pgNDS, "Comer maca / item de cura (se tiver)", function()
	local char = getChar()
	local bp = player:FindFirstChildOfClass("Backpack")
	for _, bag in ipairs({ char, bp }) do
		if bag then
			for _, t in ipairs(bag:GetChildren()) do
				if t:IsA("Tool") then
					local n = t.Name:lower()
					if n:find("apple") or n:find("food") or n:find("heal") or n:find("pizza") then
						pcall(function()
							local hum = getHum()
							if hum then hum:EquipTool(t) end
							t:Activate()
						end)
						notify("Usou " .. t.Name)
						return
					end
				end
			end
		end
	end
	notify("Nenhum item de cura na backpack")
end)

section(pgMM2, "HITBOX")
makeToggle(pgMM2, "Hitbox maior nos outros", "Hitbox", false, function()
	State.Hitbox = not State.Hitbox
	if not State.Hitbox then
		restoreHitboxes()
	end
	syncVisual("Hitbox")
	notify(State.Hitbox and "Hitbox ligada" or "Hitbox off, tamanho normal")
end)
makeSlider(pgMM2, "Tamanho da hitbox", 3, 30, 8, function(v)
	State.HitboxSize = v
end)
tip(pgMM2, 44, "Aumenta cabeca e torso dos outros no teu client e mostra o bloco. Tiro validado so no servidor pode ignorar. O visual funciona sempre.")
section(pgMM2, "ARMA E ALERTA")
makeToggle(pgMM2, "ESP da arma no chao", "GunEsp", true, function()
	State.GunEsp = not State.GunEsp
	syncVisual("GunEsp")
end)
makeToggle(pgMM2, "ESP de moeda", "CoinEsp", false, function()
	State.CoinEsp = not State.CoinEsp
	syncVisual("CoinEsp")
end)
makeToggle(pgMM2, "Auto farm moedas (noclip + pega todas)", "AutoFarmCoins", false, function()
	State.AutoFarmCoins = not State.AutoFarmCoins
	syncVisual("AutoFarmCoins")
	if State.AutoFarmCoins then
		State.Noclip = true
		syncVisual("Noclip")
		notify("Auto farm ligado — atravessa e pega as moedas")
		task.spawn(farmCoinsOnce)
	else
		notify("Auto farm off")
	end
end)
makeToggle(pgMM2, "Auto grab arma (gun no chao)", "AutoGrabGun", false, function()
	State.AutoGrabGun = not State.AutoGrabGun
	syncVisual("AutoGrabGun")
	notify(State.AutoGrabGun and "Auto grab ligado — pega a gun quando cair" or "Auto grab off")
end)
makeToggle(pgMM2, "Aviso de murder perto", "MurderAlert", true, function()
	State.MurderAlert = not State.MurderAlert
	syncVisual("MurderAlert")
end)
makeSlider(pgMM2, "Distancia do aviso", 15, 120, 45, function(v)
	State.AlertDist = v
end)
makeButton(pgMM2, "Pegar arma agora", function()
	tryGrabGun(false)
end)
function tpRole(role)
	for _, plr in ipairs(Players:GetPlayers()) do
		if getRole(plr) == role then
			local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				tpCF(hrp.CFrame * CFrame.new(0, 0, 6))
				notify("Foi no " .. role)
				return
			end
		end
	end
	notify("Nao achei " .. role .. " nessa rodada")
end
row2(pgMM2, "TP Murder", function()
	tpRole("Murder")
end, "TP Sheriff", function()
	tpRole("Sheriff")
end)
row2(pgMM2, "TP Heroi", function()
	tpRole("Hero")
end, "TP na arma", function()
	local guns = findDroppedGuns()
	if guns[1] then
		tpPos(guns[1].Position + Vector3.new(0, 4, 0))
		notify("Foi na arma")
	else
		notify("Arma nao esta no chao")
	end
end)
tip(pgMM2, 56, "Auto grab: quando a gun cair no chao, teleporta e tenta pegar (prompt/touch). Se o servidor bloquear, usa 'Pegar arma agora'. ESP linha e nome na aba ESP funcionam separados do highlight.")

-- BROOKHAVEN

section(pgMM2, "COMBATE EXTRA")
makeToggle(pgMM2, "Knife Aura (se for Murder)", "KnifeAura", false, function()
	State.KnifeAura = not State.KnifeAura
	syncVisual("KnifeAura")
	notify(State.KnifeAura and "Knife Aura on" or "Knife Aura off")
end)
makeButton(pgMM2, "TP lobby MM2", function()
	tpIslandByKeyword("Lobby")
end)
makeGhost(pgMM2, "Equipar faca / gun da backpack", function()
	local t = equipTool()
	notify(t and ("Equipou " .. t.Name) or "Nada na backpack")
end)

section(pgBHCars, "CARROS")
makeToggle(pgBHCars, "Auto desvirar carro", "AutoUnflip", false, function()
	State.AutoUnflip = not State.AutoUnflip
	syncVisual("AutoUnflip")
end)
makeToggle(pgBHCars, "Sem colisao com players", "NoPlayerCollide", false, function()
	State.NoPlayerCollide = not State.NoPlayerCollide
	syncVisual("NoPlayerCollide")
end)

makeSlider(pgBHCars, "Velocidade do carro", 20, 300, 80, function(v)
	State.CarSpeed = v
	State.CarSpeedOn = true
end)
makeToggle(pgBHCars, "Forcar velocidade do carro", "CarSpeedOn", false, function()
	State.CarSpeedOn = not State.CarSpeedOn
	syncVisual("CarSpeedOn")
end)
makeToggle(pgBHCars, "Fly no carro", "CarFly", false, function()
	State.CarFly = not State.CarFly
	syncVisual("CarFly")
	notify(State.CarFly and "Fly do carro ligado (WASD + E/Q)" or "Fly do carro off")
end)
makeSlider(pgBHCars, "Fly do carro", 20, 250, 80, function(v)
	State.CarFlySpeed = v
end)
makeToggle(pgBHCars, "Carro arco-iris", "RainbowCar", false, function()
	State.RainbowCar = not State.RainbowCar
	syncVisual("RainbowCar")
end)
row2(pgBHCars, "Ir no carro perto", function()
	local seat = nearestSeat(true) or nearestSeat(false)
	if not seat then
		notify("Nenhum carro perto")
		return
	end
	tpCF(seat.CFrame * CFrame.new(0, 4, 8))
	notify("Perto do carro")
end, "Entrar no carro", function()
	local seat = nearestSeat(true)
	local hum = getHum()
	if seat and hum then
		tpCF(seat.CFrame * CFrame.new(0, 3, 0))
		task.wait(0.15)
		pcall(function()
			seat:Sit(hum)
		end)
		notify("Tentou sentar")
	else
		notify("Sem carro vazio perto")
	end
end)
row2(pgBHCars, "Puxar carro", function()
	local hrp = getHRP()
	local seat = nearestSeat(false)
	if not hrp or not seat then
		notify("Nada pra puxar")
		return
	end
	if seat.Anchored then
		notify("Esse carro esta ancorado")
		return
	end
	seat.CFrame = hrp.CFrame * CFrame.new(0, 0, -14)
	notify("Puxou. Se voltar, a rede do carro nao e tua — chega e senta.")
end, "Desvirar carro", function()
	local seat = getSeat() or nearestSeat(false)
	if not seat then
		notify("Sem carro")
		return
	end
	local y = seat.Orientation.Y
	seat.AssemblyLinearVelocity = Vector3.zero
	seat.CFrame = CFrame.new(seat.Position + Vector3.new(0, 6, 0)) * CFrame.Angles(0, math.rad(y), 0)
	notify("Carro em pe")
end)
section(pgBHCity, "CIDADE")
makeButton(pgBHCity, "Achar minha casa (placa com teu nome)", function()
	local lname = player.Name:lower()
	local dname = player.DisplayName:lower()
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			local t = string.lower(d.Text or "")
			if #t >= 3 and (t:find(lname, 1, true) or (dname ~= "" and t:find(dname, 1, true))) then
				local part = d:FindFirstAncestorWhichIsA("BasePart")
				if not part and d.Parent then
					part = d.Parent:FindFirstAncestorWhichIsA("BasePart")
				end
				if part then
					tpPos(part.Position + Vector3.new(0, 6, 0))
					notify("Achei uma placa tua")
					return
				end
			end
		end
	end
	notify("Nao achei placa com teu nome")
end)
makeGhost(pgBHCity, "Portas e portoes sem colisao", function()
	local n = 0
	for _, v in ipairs(workspace:GetDescendants()) do
		if v:IsA("BasePart") then
			local name = v.Name:lower()
			if name:find("door", 1, true) or name:find("porta", 1, true) or name:find("gate", 1, true) then
				v.CanCollide = false
				n += 1
			end
		end
		if n > 350 then break end
	end
	notify("Portas liberadas: " .. n)
end)

local locBox = Instance.new("TextBox")
locBox.Size = UDim2.new(1, 0, 0, 34)
locBox.BackgroundColor3 = CARD
locBox.Text = ""
locBox.PlaceholderText = "Buscar local (school, beach, bank...)"
locBox.PlaceholderColor3 = MUTED
locBox.Font = Enum.Font.Gotham
locBox.TextSize = 14
locBox.TextColor3 = Color3.new(1, 1, 1)
locBox.ClearTextOnFocus = false
locBox.LayoutOrder = order(pgBHCity)
locBox.Parent = pgBHCity
corner(locBox, 10)

local locList = Instance.new("Frame")
locList.BackgroundTransparency = 1
locList.Size = UDim2.new(1, 0, 0, 0)
locList.AutomaticSize = Enum.AutomaticSize.Y
locList.LayoutOrder = order(pgBHCity)
locList.Parent = pgBHCity
local locLay = Instance.new("UIListLayout")
locLay.Padding = UDim.new(0, 6)
locLay.Parent = locList

function scanLocs()
	for _, c in ipairs(locList:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	local q = locBox.Text:lower()
	local hints = q ~= "" and { q } or {
		"school", "hospital", "bank", "airport", "beach", "park", "police", "spawn",
		"mall", "pizza", "cafe", "church", "prison", "daycare", "club", "motel", "shop", "fire",
	}
	local seen, n = {}, 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if n >= 24 then break end
		if d:IsA("Model") or d:IsA("BasePart") then
			local name = d.Name:lower()
			local hit = false
			for _, h in ipairs(hints) do
				if h ~= "" and name:find(h, 1, true) then
					hit = true
					break
				end
			end
			if hit and not seen[d.Name] and not d:FindFirstChildOfClass("Humanoid") then
				local part = d:IsA("BasePart") and d or d:FindFirstChildWhichIsA("BasePart", true)
				if part then
					seen[d.Name] = true
					n += 1
					local pos = part.Position
					local b = Instance.new("TextButton")
					b.Size = UDim2.new(1, 0, 0, 32)
					b.BackgroundColor3 = CARD
					b.Text = "  " .. d.Name
					b.Font = Enum.Font.Gotham
					b.TextSize = 13
					b.TextXAlignment = Enum.TextXAlignment.Left
					b.TextColor3 = Color3.new(1, 1, 1)
					b.AutoButtonColor = false
					b.Parent = locList
					corner(b, 8)
					b.MouseButton1Click:Connect(function()
						tpPos(pos + Vector3.new(0, 6, 0))
						notify("TP: " .. d.Name)
					end)
				end
			end
		end
	end
	if n == 0 then
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, 0, 0, 28)
		b.BackgroundTransparency = 1
		b.Text = "Nada com esse nome"
		b.TextColor3 = MUTED
		b.Font = Enum.Font.Gotham
		b.TextSize = 13
		b.Parent = locList
	end
	notify("Locais: " .. n)
end
locBox.FocusLost:Connect(function()
	scanLocs()
end)
makeGhost(pgBHCity, "Escanear locais", scanLocs)
tip(pgBHCity, 52, "Brookhaven (abas Carro/Cidade/Fun): fly, noclip, ESP, invis, players, fling, carros, casa e locais. Cash, casa salva e gamepass sao do servidor — nao tem botao mentindo isso.")


-- BH FUN
section(pgBHFun, "DIVIRSAO")
makeToggle(pgBHFun, "Spin no personagem", "Spin", false, function()
	State.Spin = not State.Spin
	syncVisual("Spin")
end)
makeToggle(pgBHFun, "Plataforma nos pes", "Platform", false, function()
	State.Platform = not State.Platform
	if not State.Platform and platformPart then
		pcall(function() platformPart:Destroy() end)
		platformPart = nil
	end
	syncVisual("Platform")
end)
makeToggle(pgBHFun, "Click TP", "ClickTP", false, function()
	State.ClickTP = not State.ClickTP
	syncVisual("ClickTP")
end)
makeButton(pgBHFun, "TP pro alto", function()
	local hrp = getHRP()
	if hrp then
		tpPos(hrp.Position + Vector3.new(0, 120, 0))
	end
end)
row2(pgBHFun, "Fullbright", function()
	setFullbright(not State.Fullbright)
end, "Sem neblina", function()
	State.NoFog = not State.NoFog
	if State.NoFog then
		Lighting.FogEnd = 100000
	end
	syncVisual("NoFog")
end)
makeGhost(pgBHFun, "Remover colisao de portas perto", function()
	local hrp = getHRP()
	if not hrp then return end
	local n = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and (d.Name:lower():find("door") or d.Name:lower():find("gate")) then
			if (d.Position - hrp.Position).Magnitude < 80 then
				d.CanCollide = false
				n += 1
			end
		end
	end
	notify("Portas liberadas: " .. n)
end)

makeToggle(pgBHFun, "Anti-sit (nao senta)", "AntiSit", false, function()
	State.AntiSit = not State.AntiSit
	syncVisual("AntiSit")
end)
makeButton(pgBHFun, "Desvirar carro / personagem", function()
	local hrp = getHRP()
	if hrp then
		hrp.CFrame = CFrame.new(hrp.Position + Vector3.new(0, 4, 0))
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end
	local seat = getSeat and getSeat()
	if seat then
		pcall(function()
			seat.CFrame = CFrame.new(seat.Position + Vector3.new(0, 5, 0))
			seat.AssemblyAngularVelocity = Vector3.zero
		end)
	end
	notify("Desvirado")
end)
row2(pgBHFun, "TP banco", function()
	tpIslandByKeyword("Bank")
end, "TP escola", function()
	tpIslandByKeyword("School")
end)
row2(pgBHFun, "TP hospital", function()
	tpIslandByKeyword("Hospital")
end, "TP praia", function()
	tpIslandByKeyword("Beach")
end)
tip(pgBHFun, 40, "Fun do Brookhaven. Dinheiro/casa salva/gamepass sao do servidor.")

-- ========== BLOX FRUITS UI (so nessa aba / so se GAME == BF) ==========
section(pgBFFarm, "FARM DE LEVEL")
tip(pgBFFarm, 48, "Auto Farm: le teu level e vai pra ilha certa (ex: 10 Jungle, 700 Rose/Sea2, 1500 Port Town). Liga Quest pra pegar/entregar missao.")
makeToggle(pgBFFarm, "Auto Farm Level (troca ilha sozinho)", "BFAutoFarm", false, function()
	State.BFAutoFarm = not State.BFAutoFarm
	farmTarget = nil
	lastIslandKey = ""
	questPhase = "accept"
	syncVisual("BFAutoFarm")
	if State.BFAutoFarm then
		lastIslandKey = ""
		lastIslandTP = 0
		local lv = getBFLevel()
		local prog = getBFProgress(lv)
		task.spawn(function()
			ensureBFIsland(prog)
		end)
		notify("Farm lv " .. tostring(lv) .. " → " .. prog.name .. " (" .. prog.min .. "-" .. prog.max .. ")")
	else
		notify("Auto Farm off")
	end
end)
makeToggle(pgBFFarm, "Auto Quest (pega / entrega missao)", "BFAutoQuest", true, function()
	State.BFAutoQuest = not State.BFAutoQuest
	questPhase = "accept"
	syncVisual("BFAutoQuest")
	notify(State.BFAutoQuest and "Auto Quest ligado — pega, farm, entrega" or "Auto Quest off")
end)
makeSlider(pgBFFarm, "Distancia do farm", 4, 25, State.BFFarmDist, function(v)
	State.BFFarmDist = v
end)
makeToggle(pgBFFarm, "Bring mob (puxa pro client)", "BFBringMob", false, function()
	State.BFBringMob = not State.BFBringMob
	syncVisual("BFBringMob")
end)
makeGhost(pgBFFarm, "Pegar / entregar missao agora", function()
	questPhase = "accept"
	lastQuestTry = 0
	bfQuestStep()
	notify("Tentou quest agora")
end)
makeToggle(pgBFFarm, "Fast Attack (estavel)", "BFFastAttack", false, function()
	State.BFFastAttack = not State.BFFastAttack
	syncVisual("BFFastAttack")
	notify(State.BFFastAttack and "Fast Attack ligado" or "Fast Attack off")
end)
makeToggle(pgBFFarm, "Auto Click / M1", "BFAutoClick", false, function()
	State.BFAutoClick = not State.BFAutoClick
	syncVisual("BFAutoClick")
end)
makeGhost(pgBFFarm, "Ir pra ilha do meu level agora", function()
	local prog = getBFProgress(getBFLevel())
	lastIslandKey = ""
	lastIslandTP = 0
	ensureBFIsland(prog)
	notify("Level " .. getBFLevel() .. " → " .. prog.name)
end)

section(pgBFFarm, "BOSS / EXTRA FARM")
makeToggle(pgBFFarm, "Auto Boss (boss perto)", "BFAutoBoss", false, function()
	State.BFAutoBoss = not State.BFAutoBoss
	syncVisual("BFAutoBoss")
	notify(State.BFAutoBoss and "Auto Boss on" or "Auto Boss off")
end)
makeButton(pgBFFarm, "Escanear remotes BF", function()
	scanBFRemotes(true)
	local rf = _bfRF and _bfRF:GetFullName() or "nao"
	local re = _bfRE and _bfRE:GetFullName() or "nao"
	notify("RF: " .. tostring(#_bfRFList) .. " | RE: " .. tostring(#_bfREList))
	notify("CommF: " .. rf)
	print("[Jeffzin] CommF_", rf, "CommE", re)
end)
makeButton(pgBFFarm, "Mostrar level detectado", function()
	local lv = getBFLevel()
	local prog = getBFProgress(lv)
	notify("Level " .. lv .. " → " .. prog.name .. " (" .. prog.min .. "-" .. prog.max .. ")")
end)
section(pgBFFight, "COMBATE")
makeToggle(pgBFFight, "Auto Haki (tenta J / remote)", "BFAutoHaki", false, function()
	State.BFAutoHaki = not State.BFAutoHaki
	syncVisual("BFAutoHaki")
end)
makeToggle(pgBFFight, "Auto Observation (tenta remote)", "BFAutoObservation", false, function()
	State.BFAutoObservation = not State.BFAutoObservation
	syncVisual("BFAutoObservation")
end)
makeButton(pgBFFight, "Equipar arma / tool da backpack", function()
	local t = equipTool()
	notify(t and ("Equipou " .. t.Name) or "Nenhuma tool na backpack")
end)
section(pgBFFight, "ESP BLOX")
makeToggle(pgBFFight, "ESP Fruta no chao", "BFEspFruit", true, function()
	State.BFEspFruit = not State.BFEspFruit
	syncVisual("BFEspFruit")
end)
makeToggle(pgBFFight, "ESP Bau / Chest", "BFEspChest", false, function()
	State.BFEspChest = not State.BFEspChest
	syncVisual("BFEspChest")
end)
makeToggle(pgBFFight, "ESP Mob perto", "BFEspMob", false, function()
	State.BFEspMob = not State.BFEspMob
	syncVisual("BFEspMob")
end)
section(pgBFMore, "TELEPORTE ILHAS")
row2(pgBFMore, "Jungle", function()
	tpIslandByKeyword("Jungle")
end, "Pirate Village", function()
	tpIslandByKeyword("Pirate")
end)
row2(pgBFMore, "Desert", function()
	tpIslandByKeyword("Desert")
end, "Frozen Village", function()
	tpIslandByKeyword("Frozen")
end)
row2(pgBFMore, "Prison", function()
	tpIslandByKeyword("Prison")
end, "Magma", function()
	tpIslandByKeyword("Magma")
end)
row2(pgBFMore, "Skylands", function()
	tpIslandByKeyword("Sky")
end, "Fountain", function()
	tpIslandByKeyword("Fountain")
end)
row2(pgBFMore, "Kingdom of Rose", function()
	tpIslandByKeyword("Rose")
end, "Green Zone", function()
	tpIslandByKeyword("Green Zone")
end)
row2(pgBFMore, "Port Town", function()
	tpIslandByKeyword("Port Town")
end, "Hydra", function()
	tpIslandByKeyword("Hydra")
end)

row2(pgBFMore, "Forgotten Island", function()
	tpIslandByKeyword("Forgotten")
end, "Haunted Castle", function()
	tpIslandByKeyword("Haunted")
end)
row2(pgBFMore, "Sea of Treats", function()
	tpIslandByKeyword("Treats")
end, "Tiki Outpost", function()
	tpIslandByKeyword("Tiki")
end)
row2(pgBFMore, "Colosseum", function()
	tpIslandByKeyword("Colosseum")
end, "Middle Town", function()
	tpIslandByKeyword("Middle")
end)

row2(pgBFMore, "Cafe / Castle", function()
	tpIslandByKeyword("Cafe")
end, "Mob mais perto", function()
	local mob = getNearestMob(1e9)
	if mob then
		local mhrp = mob:FindFirstChild("HumanoidRootPart") or mob.PrimaryPart
		if mhrp then
			tpPos(mhrp.Position + Vector3.new(0, 8, 0))
			notify("Foi no mob: " .. mob.Name)
		end
	else
		notify("Nenhum mob achado")
	end
end)
makeButton(pgBFMore, "TP na fruta mais perto", function()
	local fruits = findBFFruits()
	local hrp = getHRP()
	if not hrp or #fruits == 0 then
		notify("Nenhuma fruta no mapa")
		return
	end
	local best, bd = fruits[1], math.huge
	for _, f in ipairs(fruits) do
		local d = (f.Position - hrp.Position).Magnitude
		if d < bd then
			best, bd = f, d
		end
	end
	tpPos(best.Position + Vector3.new(0, 4, 0))
	notify("Fruta a " .. math.floor(bd) .. "m")
end)

section(pgBFShop, "LOJA DE SOCO / ESTILOS")
tip(pgBFShop, 40, "Tenta remote de compra + TP no trainer. Precisa de level/beli no servidor — se nao tiver, o jogo recusa.")
row2(pgBFShop, "Combat", function()
	buyMeleeStyle("Combat")
end, "Black Leg", function()
	buyMeleeStyle("Black Leg")
end)
row2(pgBFShop, "Electro", function()
	buyMeleeStyle("Electro")
end, "Fishman Karate", function()
	buyMeleeStyle("Fishman Karate")
end)
row2(pgBFShop, "Dragon Claw", function()
	buyMeleeStyle("Dragon Claw")
end, "Superhuman", function()
	buyMeleeStyle("Superhuman")
end)
row2(pgBFShop, "Death Step", function()
	buyMeleeStyle("Death Step")
end, "Sharkman Karate", function()
	buyMeleeStyle("Sharkman Karate")
end)
row2(pgBFShop, "Electric Claw", function()
	buyMeleeStyle("Electric Claw")
end, "Dragon Talon", function()
	buyMeleeStyle("Dragon Talon")
end)
row2(pgBFShop, "Godhuman", function()
	buyMeleeStyle("Godhuman")
end, "Sanguine Art", function()
	buyMeleeStyle("Sanguine Art")
end)

section(pgBFShop, "LOJA DE ARMAS")
row2(pgBFShop, "Katana", function()
	buyWeapon("Katana")
end, "Cutlass", function()
	buyWeapon("Cutlass")
end)
row2(pgBFShop, "Dual Katana", function()
	buyWeapon("Dual Katana")
end, "Iron Mace", function()
	buyWeapon("Iron Mace")
end)
row2(pgBFShop, "Triple Katana", function()
	buyWeapon("Triple Katana")
end, "Pipe", function()
	buyWeapon("Pipe")
end)
row2(pgBFShop, "Slingshot", function()
	buyWeapon("Slingshot")
end, "Musket", function()
	buyWeapon("Musket")
end)

section(pgBFMore, "CDK / TTK / ITENS")
makeToggle(pgBFMore, "Auto CDK (Cursed Dual Katana)", "BFAutoCDK", false, function()
	State.BFAutoCDK = not State.BFAutoCDK
	if State.BFAutoCDK then
		State.BFAutoTTK = false
		syncVisual("BFAutoTTK")
	end
	syncVisual("BFAutoCDK")
	notify(State.BFAutoCDK and "Auto CDK ligado" or "Auto CDK off")
end)
makeToggle(pgBFMore, "Auto TTK (True Triple Katana)", "BFAutoTTK", false, function()
	State.BFAutoTTK = not State.BFAutoTTK
	if State.BFAutoTTK then
		State.BFAutoCDK = false
		syncVisual("BFAutoCDK")
	end
	syncVisual("BFAutoTTK")
	notify(State.BFAutoTTK and "Auto TTK ligado" or "Auto TTK off")
end)
row2(pgBFMore, "TP Yama / Tushita", function()
	if not tpToNPC({ "Yama" }) then
		tpToNPC({ "Tushita" })
	end
end, "TP Temple / Heavenly", function()
	tpIslandByKeyword("Temple")
	task.wait(0.2)
	tpIslandByKeyword("Heavenly")
end)
makeToggle(pgBFMore, "Auto baús", "BFAutoChest", false, function()
	State.BFAutoChest = not State.BFAutoChest
	syncVisual("BFAutoChest")
end)
makeToggle(pgBFMore, "Auto guardar fruta", "BFAutoStoreFruit", false, function()
	State.BFAutoStoreFruit = not State.BFAutoStoreFruit
	syncVisual("BFAutoStoreFruit")
	if State.BFAutoStoreFruit then
		storeFruitStep()
	end
end)
makeButton(pgBFMore, "Guardar fruta agora", function()
	storeFruitStep()
	notify("Tentou guardar fruta")
end)

section(pgBFMore, "STATS (PONTOS)")
makeToggle(pgBFMore, "Auto Stats", "BFAutoStats", false, function()
	State.BFAutoStats = not State.BFAutoStats
	syncVisual("BFAutoStats")
end)
makeToggle(pgBFMore, "Melee", "BFStatMelee", true, function()
	State.BFStatMelee = not State.BFStatMelee
	syncVisual("BFStatMelee")
end)
makeToggle(pgBFMore, "Defense", "BFStatDefense", false, function()
	State.BFStatDefense = not State.BFStatDefense
	syncVisual("BFStatDefense")
end)
makeToggle(pgBFMore, "Sword", "BFStatSword", false, function()
	State.BFStatSword = not State.BFStatSword
	syncVisual("BFStatSword")
end)
makeToggle(pgBFMore, "Gun", "BFStatGun", false, function()
	State.BFStatGun = not State.BFStatGun
	syncVisual("BFStatGun")
end)
makeToggle(pgBFMore, "Fruit", "BFStatFruit", false, function()
	State.BFStatFruit = not State.BFStatFruit
	syncVisual("BFStatFruit")
end)
makeButton(pgBFMore, "Aplicar 1 ponto agora", function()
	allocateStat()
	notify("Tentou upar stat")
end)

section(pgBFMore, "NPCS UTEIS")
row2(pgBFMore, "Quest Giver", function()
	tpToNPC({ "Quest", "Adventure", "Level" })
end, "Fruit Dealer", function()
	tpToNPC({ "Fruit", "Dealer", "Blox Fruit" })
end)
row2(pgBFMore, "Boat Dealer", function()
	tpToNPC({ "Boat", "Ship", "Dealer" })
end, "Color Specialist", function()
	tpToNPC({ "Color", "Specialist", "Aura" })
end)
row2(pgBFMore, "Awaken Expert", function()
	tpToNPC({ "Awaken", "Expert", "Raid" })
end, "Enhance (upgrade)", function()
	tpToNPC({ "Enhance", "Blacksmith", "Upgrade" })
end)

tip(pgBFMore, 64, "Blox Fruits nas abas BF Farm / Fight / Loja / Extra (Place Sea1/2/3). Loja/CDK/TTK/stats tentam remote + TP no NPC — o servidor decide se aceita (level, beli, quest). Nao mistura com MM2. Anti-cheat pode kickar.")

-- ESP objects
local espFolder = Instance.new("Folder")
espFolder.Name = "Esp"
espFolder.Parent = gui

selfOutline = Instance.new("Highlight")
selfOutline.FillTransparency = 1
selfOutline.OutlineColor = ACCENT
selfOutline.OutlineTransparency = 0
selfOutline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
selfOutline.Enabled = false
selfOutline.Parent = espFolder

function clearEsp(plr)
	local e = espMap[plr]
	if not e then return end
	pcall(function() e.hl:Destroy() end)
	pcall(function() e.bb:Destroy() end)
	pcall(function() e.line:Destroy() end)
	espMap[plr] = nil
end

function ensureEsp(plr)
	local e = espMap[plr]
	if e and e.hl and e.hl.Parent and e.bb and e.bb.Parent and e.line and e.line.Parent then
		return e
	end
	clearEsp(plr)
	local hl = Instance.new("Highlight")
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.FillTransparency = 0.62
	hl.OutlineTransparency = 0
	hl.Parent = espFolder
	local bb = Instance.new("BillboardGui")
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(180, 42)
	bb.StudsOffset = Vector3.new(0, 3.4, 0)
	bb.Parent = espFolder
	local nm = label(bb, "", 13, Enum.Font.GothamBold)
	nm.Size = UDim2.new(1, 0, 0, 16)
	nm.TextXAlignment = Enum.TextXAlignment.Center
	nm.TextStrokeTransparency = 0.45
	local sub = label(bb, "", 11, Enum.Font.Gotham, MUTED)
	sub.Size = UDim2.new(1, 0, 0, 14)
	sub.Position = UDim2.fromOffset(0, 16)
	sub.TextXAlignment = Enum.TextXAlignment.Center
	sub.TextStrokeTransparency = 0.5
	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(0.7, 0, 0, 4)
	barBg.Position = UDim2.new(0.15, 0, 0, 34)
	barBg.BackgroundColor3 = OFF
	barBg.BorderSizePixel = 0
	barBg.Parent = bb
	corner(barBg, 2)
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromScale(1, 1)
	bar.BackgroundColor3 = ACCENT
	bar.BorderSizePixel = 0
	bar.Parent = barBg
	corner(bar, 2)
	local lineF = Instance.new("Frame")
	lineF.AnchorPoint = Vector2.new(0.5, 0.5)
	lineF.BorderSizePixel = 0
	lineF.BackgroundColor3 = ACCENT
	lineF.Visible = false
	lineF.Parent = gui
	e = { hl = hl, bb = bb, line = lineF, nm = nm, sub = sub, bar = bar, barBg = barBg }
	espMap[plr] = e
	return e
end

function espVisible(plr)
	-- Qualquer opcao de ESP basta — linha/nome/vida NAO dependem do highlight de parede
	if plr == player then
		return false
	end
	if not (State.ESP or State.Tracers or State.Names or State.HealthBar) then
		return false
	end
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not hrp or not hum or hum.Health <= 0 then
		return false
	end
	if GAME == "MM2" then
		return roleAllowed(getRole(plr))
	end
	return true
end

function espColor(plr)
	if GAME == "MM2" then
		local role = getRole(plr)
		return ROLE_COLOR[role] or ACCENT
	end
	if friendCache[plr.UserId] then
		return Color3.fromRGB(90, 190, 255)
	end
	return ACCENT
end

function refreshEsp(plr, e)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not head or not hrp or not hum then
		return
	end
	local col = espColor(plr)
	-- Highlight so com "ESP atraves da parede"
	if State.ESP then
		e.hl.Enabled = true
		e.hl.Adornee = char
		e.hl.FillColor = col
		e.hl.OutlineColor = col
	else
		e.hl.Enabled = false
		e.hl.Adornee = nil
	end
	-- Nome / vida independentes
	e.bb.Adornee = head
	e.bb.Enabled = State.Names or State.HealthBar
	local role = GAME == "MM2" and getRole(plr) or nil
	e.nm.Text = State.Names and plr.DisplayName or ""
	e.nm.TextColor3 = col
	local my = getHRP()
	local dist = my and math.floor((my.Position - hrp.Position).Magnitude) or 0
	local roleTxt = role and role ~= "Lobby" and (role .. "  ·  ") or ""
	e.sub.Text = State.Names and (roleTxt .. dist .. "m") or ""
	e.sub.TextColor3 = col
	local ratio = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
	e.bar.Size = UDim2.fromScale(ratio, 1)
	e.bar.BackgroundColor3 = col
	e.barBg.Visible = State.HealthBar
	-- Linha independente do highlight
	e.line.BackgroundColor3 = col
	if State.Tracers then
		local cam = workspace.CurrentCamera
		local v = cam:WorldToViewportPoint(hrp.Position)
		local origin = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.86)
		local target = Vector2.new(v.X, v.Y)
		if v.Z < 0 then
			target = Vector2.new(cam.ViewportSize.X - v.X, cam.ViewportSize.Y - v.Y)
		end
		local delta = target - origin
		local mid = origin:Lerp(target, 0.5)
		e.line.Visible = true
		e.line.Position = UDim2.fromOffset(mid.X, mid.Y)
		e.line.Size = UDim2.fromOffset(math.max(2, delta.Magnitude), 2)
		e.line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
	else
		e.line.Visible = false
	end
end

-- loops
local acc = 0
local voidStamp = 0
local alertedMurder = nil
track(RunService.Heartbeat:Connect(function(dt)
	if not Alive then return end
	acc += dt
	local hum = getHum()
	local hrp = getHRP()
	if hum and hrp then
		if State.God and hum.Health > 0 and hum.Health < hum.MaxHealth then
			hum.Health = hum.MaxHealth
		end
		if State.God then
			pcall(function()
				hum.BreakJointsOnDeath = false
				hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
			end)
		end
		if not State.Fly then
			applyMove()
		end
		if State.Noclip then
			local char = getChar()
			if char then
				for _, p in ipairs(char:GetDescendants()) do
					if p:IsA("BasePart") then
						p.CanCollide = false
					end
				end
			end
		end
		if State.AntiSit and hum then
			pcall(function()
				hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
				if hum.Sit then
					hum.Sit = false
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
				end
			end)
		end
		if State.AntiFling and not State.Fly then
			local vel = hrp.AssemblyLinearVelocity
			if vel.Magnitude > 180 and not State.CarFly then
				hrp.AssemblyLinearVelocity = Vector3.new(0, math.clamp(vel.Y, -40, 40), 0)
				hrp.AssemblyAngularVelocity = Vector3.zero
			end
		end
		if State.AntiVoid and hrp.Position.Y < State.VoidY then
			hrp.CFrame = CFrame.new(hrp.Position.X, State.VoidY + 35, hrp.Position.Z)
			hrp.AssemblyLinearVelocity = Vector3.zero
			if os.clock() - voidStamp > 2 then
				voidStamp = os.clock()
				notify("Anti-void")
			end
		end
		if State.AnchorAir and not State.Fly then
			hrp.Anchored = true
		end
		if State.Spin and not State.Fly then
			hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(18), 0)
		end
		if State.Platform and not State.Fly then
			if not platformPart or not platformPart.Parent then
				platformPart = Instance.new("Part")
				platformPart.Name = "JeffzinPad"
				platformPart.Anchored = true
				platformPart.CanCollide = true
				platformPart.Size = Vector3.new(10, 1, 10)
				platformPart.Color = ACCENT2
				platformPart.Material = Enum.Material.Neon
				platformPart.Transparency = 0.4
				platformPart.Parent = workspace
			end
			platformPart.CFrame = hrp.CFrame * CFrame.new(0, -3.4, 0)
		end
		local target = State.Selected
		local thrp = target and target.Parent and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
		if thrp and State.HeadSit and not State.Fly then
			hrp.CFrame = thrp.CFrame * CFrame.new(0, 3.3, 0)
			hrp.AssemblyLinearVelocity = Vector3.zero
		elseif thrp and State.Follow and not State.Fly then
			hrp.CFrame = thrp.CFrame * CFrame.new(0, 0, 4)
		end
	end

	if State.Hitbox then
		for _, plr in ipairs(Players:GetPlayers()) do
			applyHitbox(plr)
		end
	end

	if acc >= 0.45 then
		acc = 0
		-- Logica de jogo so pelo GAME real — nunca por aba visivel
		if GAME == "MM2" then
			recomputeRoles()
			if myRoleLabel then
				myRoleLabel.Text = "Teu papel: " .. getRole(player)
			end
		end
		if GAME == "NDS" then
			local d = detectDisaster()
			local text = d and ("Desastre: " .. d) or "Desastre: calmo / lobby"
			if disasterLabel then
				disasterLabel.Text = text
			end
			if State.AutoRise and d and d ~= lastDisaster then
				lastDisaster = d
				if not State.Fly then
					startFly()
				end
				goUp = true
				local seen = d
				task.delay(2.4, function()
					if lastDisaster == seen then
						goUp = false
					end
				end)
				notify("Desastre: " .. d .. " — subindo")
			elseif not d then
				lastDisaster = ""
			end
		end
		if State.Invis then
			setInvis(true, true)
		end

		pcall(applyWalkWater)
		pcall(softLand)
		pcall(applyNoPlayerCollide)
		if GAME == "MM2" then pcall(knifeAuraStep) end
		if GAME == "BF" and State.BFAutoBoss then pcall(bfBossStep) end
		pcall(autoUnflipStep)

		applyLighting()
		if GAME == "BH" and State.CarSpeedOn then
			local seat = getSeat()
			if seat then
				seat.MaxSpeed = State.CarSpeed
				seat.Torque = math.max(seat.Torque, State.CarSpeed * 8)
			end
		end
		-- Blox Fruits: haki bem espaçado (spam de remote derruba / "reinicia")
		if GAME == "BF" and State.BFAutoHaki and (not _G.__jeffHakiT or os.clock() - _G.__jeffHakiT > 6) then
			_G.__jeffHakiT = os.clock()
			pcall(tryBFHaki)
		end
		if GAME == "MM2" and State.MurderAlert and hrp then
			local murderer
			for _, plr in ipairs(Players:GetPlayers()) do
				if getRole(plr) == "Murder" then
					murderer = plr
					break
				end
			end
			if murderer and murderer.Character then
				local mhrp = murderer.Character:FindFirstChild("HumanoidRootPart")
				if mhrp then
					local dist = (mhrp.Position - hrp.Position).Magnitude
					if dist <= State.AlertDist then
						if alertedMurder ~= murderer then
							alertedMurder = murderer
							notify("Murder perto: " .. murderer.DisplayName .. " (" .. math.floor(dist) .. "m)")
						end
					elseif dist > State.AlertDist + 15 then
						alertedMurder = nil
					end
				end
			end
		end
		local my = getHRP()
		if my and currentTab == "players" then
			for _, b in ipairs(listHolder:GetChildren()) do
				if b:IsA("TextButton") then
					local uid = b:GetAttribute("Uid")
					local distL = b:FindFirstChild("Dist")
					if uid and distL then
						local plr = Players:GetPlayerByUserId(uid)
						local thr = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
						if thr then
							distL.Text = math.floor((my.Position - thr.Position).Magnitude) .. "m"
						end
					end
				end
			end
		end
	end
end))

track(RunService.RenderStepped:Connect(function()
	if not Alive then return end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then
			if espVisible(plr) then
				local e = ensureEsp(plr)
				refreshEsp(plr, e)
			else
				clearEsp(plr)
			end
		end
	end
	if State.CarFly then
		local seat = getSeat()
		local cam = workspace.CurrentCamera
		if seat and cam and not seat.Anchored then
			local hum = getHum()
			local dir = Vector3.zero
			if hum then
				local rel = cam.CFrame:VectorToObjectSpace(hum.MoveDirection)
				if rel.Magnitude > 0.05 then
					rel = rel.Unit
					dir = cam.CFrame.LookVector * -rel.Z + cam.CFrame.RightVector * rel.X
				end
			end
			if goUp then dir += Vector3.yAxis end
			if goDown then dir -= Vector3.yAxis end
			if dir.Magnitude > 0.05 then dir = dir.Unit else dir = Vector3.zero end
			seat.AssemblyLinearVelocity = dir * State.CarFlySpeed
		end
	end
end))

task.spawn(function()
	while Alive do
		clearWorldMarks()
		if GAME == "MM2" and State.GunEsp then
			for _, handle in ipairs(findDroppedGuns()) do
				markPart(handle, ROLE_COLOR.Hero, "ARMA")
			end
		end
		if GAME == "MM2" and State.CoinEsp then
			for _, coin in ipairs(findCoins()) do
				markPart(coin, Color3.fromRGB(255, 196, 70), "COIN")
			end
		end
		if GAME == "MM2" and State.AutoFarmCoins then
			pcall(farmCoinsOnce)
		end
		if GAME == "MM2" and State.AutoGrabGun then
			pcall(function()
				tryGrabGun(true)
			end)
		end
		if GAME == "BF" and State.BFEspFruit then
			for _, f in ipairs(findBFFruits()) do
				markPart(f, Color3.fromRGB(180, 80, 255), "FRUTA")
			end
		end
		if GAME == "BF" and State.BFEspChest then
			for _, c in ipairs(findBFChests()) do
				markPart(c, Color3.fromRGB(255, 200, 60), "BAU")
			end
		end
		if GAME == "BF" and State.BFEspMob then
			local mob = getNearestMob(400)
			if mob then
				local mhrp = mob:FindFirstChild("HumanoidRootPart") or mob.PrimaryPart
				if mhrp then
					markPart(mhrp, Color3.fromRGB(255, 90, 90), mob.Name)
				end
			end
		end
		if GAME == "BH" and State.RainbowCar then
			local seat = getSeat()
			local model = seat and seat:FindFirstAncestorOfClass("Model")
			if model then
				local c = Color3.fromHSV((os.clock() * 0.35) % 1, 0.85, 1)
				for _, p in ipairs(model:GetDescendants()) do
					if p:IsA("BasePart") and not p:IsA("VehicleSeat") then
						p.Color = c
					end
				end
			end
		end
		task.wait(0.8)
	end
end)

-- Loop Blox Fruits — farm de level + ataque (sem spam de equip / sem reset)
task.spawn(function()
	local slowAcc = 0
	while Alive do
		if GAME == "BF" then
			if State.BFAutoCDK then
				pcall(cdkStep)
			elseif State.BFAutoTTK then
				pcall(ttkStep)
			elseif State.BFAutoFarm then
				pcall(bfFarmStep)
			end
			-- fast attack so se farm off (farm ja ataca dentro do step)
			if (State.BFFastAttack or State.BFAutoClick) and not State.BFAutoFarm and not State.BFAutoCDK and not State.BFAutoTTK then
				pcall(doAttack)
			end
			if State.BFAutoChest then
				pcall(autoChestStep)
			end
			slowAcc += 0.15
			if slowAcc >= 2 then
				slowAcc = 0
				if State.BFAutoStats then
					pcall(allocateStat)
				end
				if State.BFAutoStoreFruit then
					pcall(storeFruitStep)
				end
			end
			task.wait(State.BFFastAttack and 0.1 or 0.18)
		else
			task.wait(0.5)
		end
	end
end)

track(UIS.JumpRequest:Connect(function()
	if not State.InfJump or State.Fly then return end
	local hum = getHum()
	if hum then
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end))

track(player.Idled:Connect(function()
	if not State.AntiAFK then return end
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end)
	pcall(function()
		local vim = game:GetService("VirtualInputManager")
		vim:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
		task.wait(0.05)
		vim:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
	end)
end))

-- Anti-AFK reforçado (heartbeat leve)
task.spawn(function()
	while Alive do
		if State.AntiAFK then
			pcall(function()
				VirtualUser:CaptureController()
				VirtualUser:ClickButton2(Vector2.new())
			end)
		end
		task.wait(30)
	end
end)

track(UIS.InputBegan:Connect(function(i, gp)
	if UIS:GetFocusedTextBox() then return end
	local menuKey = keyFromBind("BindMenu") or Enum.KeyCode.RightShift
	if i.KeyCode == menuKey then
		if main.Visible then
			main.Visible = false
			float.Visible = true
		else
			float.Visible = false
			main.Visible = true
			fitScale()
		end
		return
	end
	if gp then return end
	if State.ClickTP and isPress(i) then
		local hit = player:GetMouse().Hit
		if hit then
			tpPos(hit.Position + Vector3.new(0, 4, 0))
		end
		return
	end
	local k = i.KeyCode
	if k == (keyFromBind("BindFly") or Enum.KeyCode.F) then
		toggleFly()
	elseif k == (keyFromBind("BindUp") or Enum.KeyCode.E) then
		goUp = true
	elseif k == (keyFromBind("BindDown") or Enum.KeyCode.Q) then
		goDown = true
	elseif k == (keyFromBind("BindNoclip") or Enum.KeyCode.N) then
		State.Noclip = not State.Noclip
		syncVisual("Noclip")
	elseif k == (keyFromBind("BindGod") or Enum.KeyCode.G) then
		State.God = not State.God
		syncVisual("God")
	elseif k == (keyFromBind("BindInvis") or Enum.KeyCode.V) then
		setInvis(not State.Invis)
	elseif k == (keyFromBind("BindPanic") or Enum.KeyCode.End) then
		panic()
	end
end))
track(UIS.InputEnded:Connect(function(i)
	local up = keyFromBind("BindUp") or Enum.KeyCode.E
	local down = keyFromBind("BindDown") or Enum.KeyCode.Q
	if i.KeyCode == up then
		goUp = false
	elseif i.KeyCode == down then
		goDown = false
	elseif isPress(i) then
		activeSlider = nil
		dragWin = nil
	end
end))
track(UIS.InputChanged:Connect(function(i)
	if activeSlider and isMove(i) then
		activeSlider(i.Position.X)
	end
	if dragWin and isMove(i) then
		local d = i.Position - dragWin.input
		main.Position = UDim2.new(dragWin.pos.X.Scale, dragWin.pos.X.Offset + d.X, dragWin.pos.Y.Scale, dragWin.pos.Y.Offset + d.Y)
	end
end))

head.InputBegan:Connect(function(i)
	if isPress(i) then
		dragWin = { input = i.Position, pos = main.Position }
	end
end)

local minimized = false
minBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	tween(main, 0.22, { Size = minimized and UDim2.fromOffset(WIN_W, 56) or UDim2.fromOffset(WIN_W, WIN_H) })
end)
function openMain()
	float.Visible = false
	main.Visible = true
	minimized = false
	main.Size = UDim2.fromOffset(WIN_W, WIN_H)
	scale.Scale = math.min(scale.Scale, 0.92)
	fitScale()
	tween(scale, 0.2, { Scale = scale.Scale })
end
closeBtn.MouseButton1Click:Connect(function()
	main.Visible = false
	float.Visible = true
end)

do
	local dragging, moved, startAbs, startInput = false, false, nil, nil
	float.InputBegan:Connect(function(i)
		if isPress(i) then
			dragging, moved = true, false
			startAbs = float.AbsolutePosition
			startInput = i.Position
		end
	end)
	track(UIS.InputChanged:Connect(function(i)
		if dragging and isMove(i) and startInput and startAbs then
			local d = i.Position - startInput
			if d.Magnitude > 6 then moved = true end
			if moved then
				local x = math.clamp(startAbs.X + d.X, 0, gui.AbsoluteSize.X - float.AbsoluteSize.X)
				local y = math.clamp(startAbs.Y + d.Y, 0, gui.AbsoluteSize.Y - float.AbsoluteSize.Y)
				float.Position = UDim2.fromOffset(x, y)
			end
		end
	end))
	track(UIS.InputEnded:Connect(function(i)
		if dragging and isPress(i) then
			dragging = false
			if not moved then openMain() end
		end
	end))
end

track(Players.PlayerRemoving:Connect(function(plr)
	clearEsp(plr)
	friendCache[plr.UserId] = nil
	roleMap[plr.UserId] = nil
	if State.Selected == plr then
		State.Selected = nil
		refreshTarget()
	end
	if State.Spectate == plr then
		spectate(nil)
	end
	task.defer(rebuildPlayers)
end))
track(Players.PlayerAdded:Connect(function(plr)
	cacheFriend(plr)
	task.defer(rebuildPlayers)
end))

track(player.CharacterAdded:Connect(function(char)
	stopFly()
	table.clear(invisParts)
	local hum = char:WaitForChild("Humanoid", 8)
	task.wait(0.25)
	if not Alive then return end
	applyMove()
	if State.Invis then
		setInvis(true)
	end
	if selfOutline then
		selfOutline.Adornee = char
		selfOutline.Enabled = State.Invis
	end
	if hum then
		track(hum.Died:Connect(function()
			if State.Fly then stopFly() end
		end))
	end
end))

selectTab(GAME == "NDS" and "nds" or GAME == "MM2" and "mm2" or GAME == "BH" and "bh_cars" or GAME == "BF" and "bf_farm" or "home")
rebuildPlayers()
refreshTarget()
-- Carrega config salva (se existir) — NAO forca ESP ligado
pcall(function()
	loadConfig(true)
end)
for _, k in ipairs({ "ESP", "Tracers", "Names", "HealthBar", "AutoExecute" }) do
	syncVisual(k)
end
-- Fila pro rejoin / server hop
if State.AutoExecute then
	pcall(setupAutoExecute)
end
-- Tambem escuta teleporte
pcall(function()
	track(player.OnTeleport:Connect(function(teleState)
		if State.AutoExecute and teleState == Enum.TeleportState.InProgress then
			setupAutoExecute()
		end
	end))
end)

-- loading
local lg = Instance.new("ScreenGui")
lg.Name = "JeffzinLoading"
lg.IgnoreGuiInset = true
lg.ResetOnSpawn = false
lg.DisplayOrder = 120
lg.Parent = gui.Parent

local overlay = Instance.new("CanvasGroup")
overlay.Size = UDim2.fromScale(1, 1)
overlay.BackgroundColor3 = Color3.new(1, 1, 1)
overlay.Parent = lg
grad(overlay, Color3.fromRGB(52, 10, 16), Color3.fromRGB(7, 4, 5), 90)

function glow(x, y, size, transp)
	local c = Instance.new("Frame")
	c.Size = UDim2.fromOffset(size, size)
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Position = UDim2.fromScale(x, y)
	c.BackgroundColor3 = ACCENT
	c.BackgroundTransparency = transp
	c.BorderSizePixel = 0
	c.Parent = overlay
	corner(c, size / 2)
end
glow(0.12, 0.18, 340, 0.9)
glow(0.88, 0.82, 420, 0.92)
glow(0.5, 0.5, 640, 0.95)

local box = Instance.new("Frame")
box.Size = UDim2.fromOffset(440, 250)
box.Position = UDim2.new(0.5, -220, 0.5, -125)
box.BackgroundColor3 = Color3.fromRGB(18, 10, 12)
box.BackgroundTransparency = 0.05
box.Parent = overlay
corner(box, 22)
stroke(box, 2)
local lgo = logo(box, 72)
lgo.Position = UDim2.new(0.5, -36, 0, 16)

function centerText(l, y, h)
	l.Size = UDim2.new(1, -24, 0, h)
	l.Position = UDim2.fromOffset(12, y)
	l.TextXAlignment = Enum.TextXAlignment.Center
end
local lt = label(box, "jeffzin Gui", 26, Enum.Font.GothamBlack)
centerText(lt, 96, 32)
local ls = label(box, "Detectando " .. GAME_NAME .. "...", 14, Enum.Font.Gotham, MUTED)
centerText(ls, 132, 20)
local pct = label(box, "0%", 13, Enum.Font.GothamBold, ACCENT)
centerText(pct, 156, 18)
local barBg = Instance.new("Frame")
barBg.Size = UDim2.new(1, -64, 0, 8)
barBg.Position = UDim2.fromOffset(32, 196)
barBg.BackgroundColor3 = OFF
barBg.Parent = box
corner(barBg, 4)
local barFill = Instance.new("Frame")
barFill.Size = UDim2.fromScale(0, 1)
barFill.BackgroundColor3 = Color3.new(1, 1, 1)
barFill.Parent = barBg
corner(barFill, 4)
grad(barFill, ACCENT2, ACCENT, 0)

task.spawn(function()
	local steps = {
		{ "Carregando interface...", 30 },
		{ GAME_NAME .. " detectado", 68 },
		{ "Opcoes prontas", 100 },
	}
	local cur = 0
	for _, s in ipairs(steps) do
		ls.Text = s[1]
		for p = cur, s[2] do
			pct.Text = p .. "%"
			barFill.Size = UDim2.fromScale(p / 100, 1)
			task.wait(0.012)
		end
		cur = s[2]
		task.wait(0.12)
	end
	tween(overlay, 0.35, { GroupTransparency = 1 })
	task.wait(0.35)
	lg:Destroy()
	main.Visible = true
	fitScale()
	local target = scale.Scale
	scale.Scale = target * 0.9
	tween(scale, 0.22, { Scale = target })
	notify(GAME_NAME .. "  ·  RightShift esconde")
end)
