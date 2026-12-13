--!nocheck
-- Clientes y repartidor: ropa, peinado, accesorios y animación al caminar.
-- Todo lo que se usa aquí es ropa gratuita del catálogo hecha por Roblox (no necesita permisos).
local Players = game:GetService("Players")

local Personas = {}

-- Peinados cortos y largos (revisados en el catálogo) para que cada empleado se vea como debe
local PELO_HOMBRE = { "376524487", "62234425", "7193405096", "9244008307", "9244010432", "63690008", "1103003368" }
local PELO_MUJER = { "376527350", "7193454569", "9244150641", "376548738", "376526888", "2956239660" }
local PELO = {
	"376527350", "376524487", "7193454569", "9244148336", "9244150641", "7193455510", "376548738", "62234425",
	"3814476174", "7193450455", "9244125859", "7193451306", "9244131570", "7193405096", "9244008307", "9244010432",
	"9244014391", "1103003368", "63690008", "376526888", "451221329", "2956239660",
}
local GORRAS = { "417457461", "607702162", "607700713", "2646473721", "48474313", "4094878701", "3409612660" }
local LENTES = { "376527500", "376526673" }
local COLLARES = { "376527115" }
local CAMISAS = { 382537702, 382538295, 382537085, 4047886060, 4047884939, 144076436, 607785314, 3670737444, 144076358, 398633584, 382538059, 398635081, 398634295 }
local PANTALONES = { 382537950, 382537569, 382537806, 398633812, 398635338, 398634487, 144076760, 382538503 }
local PIEL = {
	Color3.fromRGB(255, 220, 185), Color3.fromRGB(241, 194, 125), Color3.fromRGB(224, 172, 105), Color3.fromRGB(198, 134, 66),
	Color3.fromRGB(161, 102, 58), Color3.fromRGB(141, 85, 36), Color3.fromRGB(105, 64, 36), Color3.fromRGB(255, 205, 170),
}

-- Animaciones R15 estándar de Roblox
local ANIM = { caminar = "rbxassetid://507777826", quieto = "rbxassetid://507766388" }

local function al(l) return l[math.random(1, #l)] end

local function descripcion(opciones)
	local d = Instance.new("HumanoidDescription")
	local piel = al(PIEL)
	d.HeadColor = piel; d.LeftArmColor = piel; d.RightArmColor = piel; d.TorsoColor = piel; d.LeftLegColor = piel; d.RightLegColor = piel
	d.Shirt = opciones.camisa or al(CAMISAS)
	d.Pants = opciones.pantalon or al(PANTALONES)
	d.HairAccessory = opciones.pelo or al(PELO)
	if opciones.gorra or (not opciones.sinExtras and math.random() < 0.25) then d.HatAccessory = opciones.gorra or al(GORRAS) end
	if not opciones.sinExtras and math.random() < 0.2 then d.FaceAccessory = al(LENTES) end
	if not opciones.sinExtras and math.random() < 0.12 then d.NeckAccessory = al(COLLARES) end
	if opciones.nino then
		d.HeightScale = 0.78; d.WidthScale = 0.85; d.HeadScale = 1.05; d.DepthScale = 0.85
	else
		d.HeightScale = 0.92 + math.random() * 0.14; d.WidthScale = 0.9 + math.random() * 0.15; d.HeadScale = 0.96 + math.random() * 0.08; d.DepthScale = d.WidthScale
	end
	return d
end

-- Camina con la animación de Roblox: se activa sola cuando se mueve
local function animar(hum)
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	local function cargar(id)
		local a = Instance.new("Animation"); a.AnimationId = id
		local ok, pista = pcall(function() return animator:LoadAnimation(a) end)
		return ok and pista or nil
	end
	local caminar, quieto = cargar(ANIM.caminar), cargar(ANIM.quieto)
	if quieto then quieto.Looped = true; quieto:Play() end
	if caminar then caminar.Looped = true end
	hum.Running:Connect(function(vel)
		if not caminar then return end
		if vel > 0.5 then
			if not caminar.IsPlaying then caminar:Play(0.15) end
			caminar:AdjustSpeed(vel / 9)
		elseif caminar.IsPlaying then
			caminar:Stop(0.2)
		end
	end)
end

local function armar(desc, pos)
	local ok, npc = pcall(function() return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15) end)
	if not ok or not npc then
		-- si algo del catálogo no carga, sale sin ropa pero sale
		local simple = Instance.new("HumanoidDescription")
		simple.HeadColor = desc.HeadColor; simple.TorsoColor = Color3.fromHSV(math.random(), 0.55, 0.9); simple.LeftArmColor = desc.HeadColor; simple.RightArmColor = desc.HeadColor
		ok, npc = pcall(function() return Players:CreateHumanoidModelFromDescription(simple, Enum.HumanoidRigType.R15) end)
		if not ok or not npc then return nil end
	end
	local animate = npc:FindFirstChild("Animate"); if animate then animate:Destroy() end
	-- altura según su estatura (las posiciones vienen como «piso + 2»): así no aparece con las piernas metidas en el piso
	local h0 = npc:FindFirstChildOfClass("Humanoid"); local r0 = npc:FindFirstChild("HumanoidRootPart")
	if h0 and r0 then pos = Vector3.new(pos.X, pos.Y - 2 + h0.HipHeight + r0.Size.Y / 2 + 0.05, pos.Z) end
	npc:PivotTo(CFrame.new(pos))
	npc.Parent = workspace
	local hum = npc:FindFirstChildOfClass("Humanoid")
	hum.WalkSpeed = 10; hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	-- que no se puedan caer ni voltear (DevForum 2025-2026: estos estados se apagan donde se simula, aquí el servidor)
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	for _, p in ipairs(npc:GetDescendants()) do
		if p:IsA("BasePart") then p.CollisionGroup = "Clientes" end
	end
	-- El servidor mueve a los clientes y empleados (si los moviera el celular, se caerían cuando su piso aún no le llega)
	local raizNpc = npc.PrimaryPart or npc:FindFirstChild("HumanoidRootPart")
	if raizNpc then pcall(function() raizNpc:SetNetworkOwner(nil) end) end
	animar(hum)
	return npc, hum
end

function Personas.cliente(pos, nino)
	local npc, hum = armar(descripcion({ nino = nino }), pos)
	if npc then npc.Name = nino and "Niño" or "Cliente"; if nino then hum.WalkSpeed = 11 end end
	return npc, hum
end

-- Empleado: peinado según si es hombre o mujer, siempre el mismo (por su nombre) y playera de uniforme
function Personas.empleado(pos, genero, semilla)
	local lista = genero == "mujer" and PELO_MUJER or PELO_HOMBRE
	local k = 0
	for _, cp in utf8.codes(semilla or "") do k += cp end
	local npc, hum = armar(descripcion({ pelo = lista[k % #lista + 1], camisa = 607785314, pantalon = 382537950, sinExtras = true }), pos)
	if npc then npc.Name = "Empleado"; hum.WalkSpeed = 12 end
	return npc, hum
end

-- Caja en los brazos (la usan el repartidor y los empleados)
function Personas.cargarCaja(npc, color)
	local torso = npc and npc:FindFirstChild("UpperTorso")
	if not torso or npc:FindFirstChild("CajaEnBrazos") then return end
	local caja = Instance.new("Part"); caja.Name = "CajaEnBrazos"; caja.Size = Vector3.new(2.2, 1.6, 1.6); caja.Color = color or Color3.fromRGB(196, 150, 95)
	caja.Material = Enum.Material.Cardboard; caja.CanCollide = false; caja.Massless = true; caja.CollisionGroup = "Clientes"
	caja.CFrame = torso.CFrame * CFrame.new(0, -0.2, -1.3)
	local w = Instance.new("WeldConstraint"); w.Part0 = torso; w.Part1 = caja; w.Parent = caja
	caja.Parent = npc
end
function Personas.soltarCaja(npc) local c = npc and npc:FindFirstChild("CajaEnBrazos"); if c then c:Destroy() end end

-- Repartidor: gorra, camisa fija y una caja en los brazos
function Personas.repartidor(pos, colorCaja)
	local npc, hum = armar(descripcion({ gorra = "48474313", camisa = 144076358, pantalon = 144076760 }), pos)
	if not npc then return nil end
	npc.Name = "Repartidor"
	local torso = npc:FindFirstChild("UpperTorso")
	if torso then
		local caja = Instance.new("Part"); caja.Name = "CajaEnBrazos"; caja.Size = Vector3.new(2.2, 1.6, 1.6); caja.Color = colorCaja or Color3.fromRGB(196, 150, 95)
		caja.Material = Enum.Material.Cardboard; caja.CanCollide = false; caja.Massless = true; caja.CollisionGroup = "Clientes"
		caja.CFrame = torso.CFrame * CFrame.new(0, -0.2, -1.3)
		local w = Instance.new("WeldConstraint"); w.Part0 = torso; w.Part1 = caja; w.Parent = caja
		caja.Parent = npc
	end
	return npc, hum
end

return Personas
