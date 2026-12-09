--!nocheck
-- Cliente de Criaturas TCG: pantalla de prueba para abrir sobres y ver la colección.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local jugador = Players.LocalPlayer
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Sobres = require(Compartido:WaitForChild("Sobres"))
local Remotos = ReplicatedStorage:WaitForChild("Remotos")

local TOTAL_SET = 206
local ORO = Color3.fromRGB(255, 210, 61)
local FONDO = Color3.fromRGB(27, 21, 56)

local function hex(h: string) return Color3.fromHex(string.gsub(h, "#", "")) end
local function redondo(obj, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 12); c.Parent = obj end
local function texto(padre, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1; t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.new(1, 1, 1); t.TextScaled = true
	for k, v in pairs(props) do t[k] = v end
	t.Parent = padre
	return t
end

local gui = Instance.new("ScreenGui")
gui.Name = "CriaturasTCG"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true
gui.Parent = jugador:WaitForChild("PlayerGui")

-- Escala para que todo quepa en celular (diseñado para 900 x 600)
local escalaGui = Instance.new("UIScale"); escalaGui.Parent = gui
local function ajustarEscala()
	local v = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(900, 600)
	escalaGui.Scale = math.min(1, v.X / 900, v.Y / 600)
end
ajustarEscala()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustarEscala)

-- Barra superior
local barra = Instance.new("Frame")
barra.Size = UDim2.new(0, 420, 0, 52); barra.Position = UDim2.new(0.5, -210, 0, 58)
barra.BackgroundColor3 = FONDO; barra.BackgroundTransparency = 0.1; barra.Parent = gui; redondo(barra, 16)
local lDinero = texto(barra, { Size = UDim2.new(0.45, 0, 0.7, 0), Position = UDim2.new(0.03, 0, 0.15, 0), TextColor3 = ORO, Text = "$ …", TextXAlignment = Enum.TextXAlignment.Left })
local lAlbum = texto(barra, { Size = UDim2.new(0.5, 0, 0.6, 0), Position = UDim2.new(0.47, 0, 0.2, 0), Text = "📒 …", TextXAlignment = Enum.TextXAlignment.Right })

-- Mensajes
local aviso = texto(gui, { Size = UDim2.new(0, 420, 0, 34), Position = UDim2.new(0.5, -210, 0, 116), Text = "", TextColor3 = Color3.fromRGB(255, 122, 122), Visible = false })

-- Botones de sobres (abajo)
local fila = Instance.new("Frame")
fila.Size = UDim2.new(0, 640, 0, 70); fila.Position = UDim2.new(0.5, -320, 1, -96); fila.BackgroundTransparency = 1; fila.Parent = gui
local lista = Instance.new("UIListLayout"); lista.FillDirection = Enum.FillDirection.Horizontal; lista.HorizontalAlignment = Enum.HorizontalAlignment.Center; lista.Padding = UDim.new(0, 12); lista.Parent = fila

local ocupado = false
local perfil = nil

local function mostrarAviso(msg)
	aviso.Text = msg; aviso.Visible = true
	task.delay(2.5, function() if aviso.Text == msg then aviso.Visible = false end end)
end

local function pintarPerfil(p)
	perfil = p
	lDinero.Text = "$ " .. tostring(p.dinero)
	lAlbum.Text = string.format("📒 %d / %d · Nv %d", p.unicas, TOTAL_SET, p.nivel)
end

-- Pantalla de apertura
local capa = Instance.new("Frame")
capa.Size = UDim2.fromScale(1, 1); capa.BackgroundColor3 = Color3.new(0, 0, 0); capa.BackgroundTransparency = 0.25; capa.Visible = false; capa.ZIndex = 10; capa.Parent = gui
local mesa = Instance.new("Frame")
mesa.Size = UDim2.new(0, 860, 0, 300); mesa.Position = UDim2.new(0.5, -430, 0.5, -170); mesa.BackgroundTransparency = 1; mesa.ZIndex = 10; mesa.Parent = capa
local ml = Instance.new("UIListLayout"); ml.FillDirection = Enum.FillDirection.Horizontal; ml.HorizontalAlignment = Enum.HorizontalAlignment.Center; ml.Padding = UDim.new(0, 14); ml.Parent = mesa
local cerrar = Instance.new("TextButton")
cerrar.Size = UDim2.new(0, 260, 0, 54); cerrar.Position = UDim2.new(0.5, -130, 0.5, 160); cerrar.BackgroundColor3 = ORO; cerrar.TextColor3 = FONDO
cerrar.Font = Enum.Font.FredokaOne; cerrar.TextScaled = true; cerrar.Text = "Guardar en el álbum"; cerrar.ZIndex = 11; cerrar.Parent = capa; redondo(cerrar, 14)
cerrar.Activated:Connect(function() capa.Visible = false end)

local function tarjeta(clave, nueva, i)
	local info = Sobres.info(clave)
	local t = Instance.new("Frame")
	t.Size = UDim2.new(0, 150, 0, 220); t.BackgroundColor3 = hex(info.color); t.ZIndex = 11; t.LayoutOrder = i; t.Parent = mesa; redondo(t, 14)
	local borde = Instance.new("UIStroke"); borde.Thickness = 4; borde.Color = hex(info.brillo); borde.Parent = t
	texto(t, { Size = UDim2.new(0.9, 0, 0.12, 0), Position = UDim2.new(0.05, 0, 0.05, 0), Text = info.carta.numero or ("#" .. info.n), ZIndex = 12, TextColor3 = Color3.fromRGB(30, 20, 50) })
	texto(t, { Size = UDim2.new(0.9, 0, 0.3, 0), Position = UDim2.new(0.05, 0, 0.3, 0), Text = info.nombre, ZIndex = 12 })
	texto(t, { Size = UDim2.new(0.9, 0, 0.12, 0), Position = UDim2.new(0.05, 0, 0.68, 0), Text = info.rarezaNombre, ZIndex = 12, TextColor3 = hex(info.brillo) })
	if nueva then texto(t, { Size = UDim2.new(0.6, 0, 0.11, 0), Position = UDim2.new(0.2, 0, 0.84, 0), Text = "¡NUEVA!", ZIndex = 12, TextColor3 = ORO }) end
	local escala = Instance.new("UIScale"); escala.Scale = 0; escala.Parent = t
	task.delay(0.25 * i, function()
		TweenService:Create(escala, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
end

local function abrir(sobreId)
	if ocupado then return end
	ocupado = true
	local res = Remotos.ComprarYAbrir:InvokeServer(sobreId)
	ocupado = false
	if not res or not res.ok then mostrarAviso(res and res.error or "Algo falló, intenta de nuevo"); return end
	pintarPerfil(res.perfil)
	for _, h in ipairs(mesa:GetChildren()) do if h:IsA("Frame") then h:Destroy() end end
	for i, k in ipairs(res.cartas) do tarjeta(k, res.nuevas[i], i) end
	capa.Visible = true
end

local function boton(sobreId)
	local d = Sobres.datos.sobres[sobreId]
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 200, 1, 0); b.BackgroundColor3 = hex(d.color); b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.FredokaOne; b.TextScaled = true; b.Text = "Abrir " .. d.corto .. " · $" .. d.costo; b.Parent = fila; redondo(b, 14)
	local p = Instance.new("UIPadding"); p.PaddingLeft = UDim.new(0, 10); p.PaddingRight = UDim.new(0, 10); p.PaddingTop = UDim.new(0, 8); p.PaddingBottom = UDim.new(0, 8); p.Parent = b
	b.Activated:Connect(function() abrir(sobreId) end)
end

local p = Remotos.ObtenerPerfil:InvokeServer()
if p then
	pintarPerfil(p)
	boton("origen")
	if p.temporada then boton(p.temporada) end
	boton("premium")
else
	mostrarAviso("No se pudo cargar tu partida")
end
