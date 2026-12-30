--!nocheck
-- La tienda de cada jugador: local 3D, estantes, caja en mano, repartidor, clientes y el ciclo del día.
-- Reglas copiadas de la web (src/game/Game.js): restock, orderBox, decideAtShelf, goToShelf, precios y mercado.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Sobres = require(Compartido:WaitForChild("Sobres"))
local Reloj = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Reloj")) -- el día cambia a las 00:00 UTC (6 PM en CDMX)
local Arte = require(Compartido:WaitForChild("Datos"):WaitForChild("ArteCartas"))
local Coleccion = require(script.Parent:WaitForChild("Coleccion"))
local Personas = require(script.Parent:WaitForChild("Personas"))
local Progreso = require(script.Parent:WaitForChild("Progreso"))
local Ciudad = require(script.Parent:WaitForChild("Ciudad"))
local ArteSobres = require(Compartido:WaitForChild("ArteSobres"))
local Grados = require(Compartido:WaitForChild("Grados"))

local Tienda = {}
Tienda.__index = Tienda

local CAJA_SOBRES = 10      -- sobres por caja (web: BOX_SIZE)
local CAP_ESTANTE = 16      -- sobres por estante (web: máximo 16)
local NUM_ESTANTES = 4      -- estantes del local
local MAX_CAJAS = 6         -- cajas en la zona de entregas (piso + en camino)
local DURACION_DIA = 240    -- segundos de un día de tienda
local PACIENCIA = 45        -- segundos que un cliente espera en la fila
local DIA_MINIMO = 60       -- 7.15: con las puertas cerradas y sin atender a nadie, el día dura por lo menos esto
local SEPARACION = 70       -- distancia entre lotes de tiendas
local TIPOS = Sobres.TIPOS

local ocupados = {} -- lotes usados
local tiendas = {} :: { [Player]: any }

local function r2(v) return math.floor(v * 100 + 0.5) / 100 end
local function round05(v) return math.max(0.5, math.floor(v * 2 + 0.5) / 2) end -- web: round05
local function defSobre(tipo) return Sobres.datos.sobres[tipo] end
local function colorHex(h)
	h = string.gsub(h or "#ff7a3d", "#", "")
	return Color3.fromRGB(tonumber(string.sub(h, 1, 2), 16), tonumber(string.sub(h, 3, 4), 16), tonumber(string.sub(h, 5, 6), 16))
end
local function temporadaHoy()
	local hoy = Reloj.hoy()
	local t = Sobres.temporadaActiva(hoy.month, hoy.day)
	return t and t.sobre or nil
end
-- ¿Se puede vender este sobre hoy? (nivel y temporada, como packDisponible en la web)
local function disponible(p, tipo)
	local d = defSobre(tipo)
	if not d then return false, "No existe" end
	if d.temporada and temporadaHoy() ~= tipo then return false, "Solo en temporada" end
	local nivelMin = Sobres.desbloqueo(p, tipo)
	if not nivelMin then return false, "Elige tu colección" end
	if (p.nivel or 1) < nivelMin then return false, "Nivel " .. nivelMin end
	return true
end

local function parte(props, padre)
	local p = Instance.new("Part")
	p.Anchored = true; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = padre
	return p
end

local function cartel(parteBase, texto, cara)
	local g = Instance.new("SurfaceGui"); g.Face = cara or Enum.NormalId.Front; g.PixelsPerStud = 40; g.Parent = parteBase
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true
	t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.fromRGB(255, 210, 61); t.Text = texto; t.Parent = g
	return t
end

local function globo(adorno, texto, segundos)
	if not adorno then return end
	local b = adorno:FindFirstChild("Globo")
	if b then b:Destroy() end
	b = Instance.new("BillboardGui"); b.Name = "Globo"; b.Size = UDim2.new(0, 200, 0, 50); b.StudsOffset = Vector3.new(0, 3.2, 0); b.AlwaysOnTop = true; b.Parent = adorno
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundColor3 = Color3.new(1, 1, 1); t.TextScaled = true
	t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.fromRGB(27, 21, 56); t.Text = texto; t.Parent = b
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = t
	if segundos then task.delay(segundos, function() if b.Parent then b:Destroy() end end) end
end

local FRASES = { -- de src/data/dialogos.js
	compra = { "¡Me llevo uno!", "¿Me saldrá una mítica?", "Uno para la colección", "¡Este sobre se ve bueno!" },
	barato = { "¡Qué barato! Me llevo más", "¡Ofertón! 🤑", "A este precio me llevo %d", "Aquí sí respetan el bolsillo" },
	nino = { "¡Mamá, mira! 🤩", "¡Quiero ese!", "¡Ojalá me salga una brillante!" },
	caro = { "¡Muy caro! 💸", "¿$%s por un sobre? Ni loco", "En la otra tienda están más baratos", "Ya subieron los precios…" },
	sinProducto = { "¡No hay sobres %s! 😠", "¿Y los %s? Vine por eso", "Increíble… sin sobres %s", "Pura repisa vacía de %s 🙄" },
	vacio = { "No hay sobres 😞", "¿Y los sobres?", "Vuelvo otro día…" },
	poco = { "Ya casi no quedan %s 👀", "Me llevé de los últimos %s", "Surtan los %s, ¡vuelan!" },
	gracias = { "¡Gracias!", "¡Nos vemos!", "¡Qué buen servicio!" },
	enojo = { "Me cansé 😤", "Nadie atiende aquí", "Qué lento… adiós" },
	coleccionistaMira = { "🧐 Veamos la vitrina…", "¿Tienen gradeadas?", "Busco algo para mi colección" },
	coleccionistaCompra = { "¡Un %d/10! 🤩", "¡Esta la quiero!", "Esta va directo a mi colección" },
	coleccionistaNo = { "Fuera de presupuesto", "Muy cara para mí…", "Regreso cuando ahorre" },
	sueltasCompra = { "¡Justo la que me faltaba!", "A ese precio me la llevo", "Esta va a mi carpeta" },
	sueltasNo = { "Muy caras las sueltas…", "No está la que busco", "Mejor abro sobres" },
	tarjeta = { "Pago con tarjeta 💳", "Con tarjeta, porfa" },
	exacto = { "¡Exacto, gracias!", "Cuentas claras 👌", "¡Qué rápido!" },
	deMas = { "¿Me diste de más? 😏", "¡Uy, gracias!" },
}
local function frase(tipo, ...)
	local l = FRASES[tipo]; local f = l[math.random(1, #l)]
	if select("#", ...) > 0 then local ok, s = pcall(string.format, f, ...); if ok then return s end end
	return (string.gsub(f, "%%[ds]", ""))
end

-- Un estante: fondo, costados y 2 repisas de 8 sobres. cf mira hacia el pasillo (LookVector).
local function construirEstante(padre, cf, i)
	local m = Instance.new("Model"); m.Name = "Mueble_Estante" .. i; m.Parent = padre -- cada estante en su modelo (se puede vender)
	local MADERA = Color3.fromRGB(160, 110, 70)
	local function pz(nombre, tam, off, extra)
		local props = { Name = nombre, Size = tam, CFrame = cf * CFrame.new(off), Color = MADERA, Material = Enum.Material.Wood }
		for k, v in pairs(extra or {}) do props[k] = v end
		return parte(props, m)
	end
	pz("EstanteFondo", Vector3.new(10, 7.4, 0.4), Vector3.new(0, 4.7, 1.3))
	pz("EstanteLado", Vector3.new(0.4, 7.4, 3), Vector3.new(-5, 4.7, 0))
	pz("EstanteLado", Vector3.new(0.4, 7.4, 3), Vector3.new(5, 4.7, 0))
	local repisas = { 1.6, 4.4 }
	for _, y in ipairs(repisas) do pz("Repisa", Vector3.new(10, 0.3, 3), Vector3.new(0, y - 0.15, 0), { Color = MADERA:Lerp(Color3.new(0, 0, 0), 0.15) }) end
	pz("Techo", Vector3.new(10.4, 0.4, 3.2), Vector3.new(0, 8.4, 0), { Color = Color3.fromRGB(46, 30, 96), Material = Enum.Material.SmoothPlastic })
	local hit = pz("Estante" .. i, Vector3.new(10, 7, 3.4), Vector3.new(0, 4.5, -0.2), { Transparency = 1, CanCollide = false })
	local letrero = pz("CartelEstante", Vector3.new(8, 1.3, 0.2), Vector3.new(0, 7.4, 1.05), { Color = Color3.fromRGB(46, 30, 96), Material = Enum.Material.SmoothPlastic })
	local tLetrero = cartel(letrero, "")
	local pr = Instance.new("ProximityPrompt"); pr.Style = Enum.ProximityPromptStyle.Custom; pr.ActionText = "Ver estante"; pr.ObjectText = "Estante " .. i; pr.HoldDuration = 0
	pr.MaxActivationDistance = 9; pr.RequiresLineOfSight = false; pr.Parent = hit
	local sobres = Instance.new("Folder"); sobres.Name = "SobresEstante" .. i; sobres.Parent = m
	-- «Tomar uno»: abrir un sobre de tu propio estante (como en My Trading Card Shop)
	local pTomar = Instance.new("ProximityPrompt"); pTomar.Style = Enum.ProximityPromptStyle.Custom; pTomar.ActionText = "Tomar uno"; pTomar.ObjectText = "Abrir un sobre del estante"
	pTomar.HoldDuration = 0; pTomar.KeyboardKeyCode = Enum.KeyCode.F; pTomar.MaxActivationDistance = 9; pTomar.RequiresLineOfSight = false; pTomar.Enabled = false; pTomar.Parent = letrero
	return { modelo = m, pTomar = pTomar, cf = cf, repisas = repisas, texto = tLetrero, prompt = pr, sobres = sobres, frente = (cf * CFrame.new(0, 0, -5)).Position + Vector3.new(0, 3, 0) }
end

local function nuevoHoy() return { ventas = 0, ingresos = 0, sinStock = 0, enojados = 0, caros = 0, served = 0, gastos = 0, xp = 0, resenas = {}, felices = 0 } end

-- ===== Construcción del local =====
function Tienda.construir(jugador: Player, perfil, avisar)
	local lote = 1
	while ocupados[lote] do lote += 1 end
	ocupados[lote] = true
	local o = Ciudad.origen(lote) -- 6 tiendas por calle (servidor de 6)
	-- La ciudad se arma aparte al iniciar el servidor (init). Aquí solo se aparta el lote; si algo de la
	-- ciudad falla, la tienda se construye igual (lección de la versión 38).
	local okLote, errLote = pcall(Ciudad.quitarVacio, lote)
	if not okLote then warn("[Tienda] quitarVacio: " .. tostring(errLote)) end
	local m = Instance.new("Model"); m.Name = "Tienda_" .. jugador.Name
	m:SetAttribute("Dueno", jugador.UserId) -- el cliente solo muestra los botones de su propia tienda (y los de visita en las ajenas)

	local MADERA = Color3.fromRGB(160, 110, 70)
	local MORADO = Color3.fromRGB(46, 30, 96)
	local AFUERA = Vector3.new(0, 0, 1)
	-- Local de 48 x 40: x de -24 a 24, z de -22 (fondo) a 18 (fachada). Afuera: banqueta y calle.
	parte({ Name = "Piso", Size = Vector3.new(48, 1, 40), Position = o + Vector3.new(0, 0.5, -2), Color = Color3.fromRGB(235, 220, 190), Material = Enum.Material.WoodPlanks }, m):SetAttribute("Superficie", "piso")
	local pared = { Color = Color3.fromRGB(255, 240, 220), Material = Enum.Material.SmoothPlastic }
	local SUP = { FachadaBaja = "fachada", FachadaAlta = "fachada", Marco = "fachada", Dintel = "fachada", Fondo = "paredes", Izq = "paredes", Der = "paredes" }
	local function muro(nombre, tam, pos, extra)
		local q = parte(pared, m); q.Name = nombre; q.Size = tam; q.Position = o + pos; for k, v in pairs(extra or {}) do q[k] = v end
		if SUP[nombre] then q:SetAttribute("Superficie", SUP[nombre]) end -- se puede pintar desde 🛠️ Construir
		return q
	end
	local fondo = muro("Fondo", Vector3.new(48, 12, 1), Vector3.new(0, 6.5, -22))
	muro("Izq", Vector3.new(1, 12, 40), Vector3.new(-24, 6.5, -2))
	muro("Der", Vector3.new(1, 12, 40), Vector3.new(24, 6.5, -2))
	-- Fachada con ventanales: muro bajo, vidrio y muro alto; puerta de vidrio en medio
	local FACHADA = { Color = Color3.fromRGB(70, 45, 140), Material = Enum.Material.SmoothPlastic }
	for _, lado in ipairs({ -1, 1 }) do
		local cx = lado * 15
		muro("FachadaBaja", Vector3.new(18, 3, 1), Vector3.new(cx, 2.5, 18), FACHADA)
		muro("FachadaAlta", Vector3.new(18, 2.5, 1), Vector3.new(cx, 11.25, 18), FACHADA)
		muro("Ventanal", Vector3.new(18, 6, 0.4), Vector3.new(cx, 7, 18), { Color = Color3.fromRGB(190, 225, 255), Transparency = 0.7, CastShadow = false })
		for _, dx in ipairs({ -9, -3, 3, 9 }) do muro("Marco", Vector3.new(0.4, 6, 0.6), Vector3.new(cx + dx, 7, 18), FACHADA) end
	end
	muro("Dintel", Vector3.new(12, 2.5, 1), Vector3.new(0, 11.25, 18), FACHADA)
	-- Puertas de vidrio corredizas: se abren solas cuando alguien se acerca
	local puertas = {}
	for _, lado in ipairs({ -1, 1 }) do
		local hoja = parte({ Name = "PuertaVidrio", Size = Vector3.new(6, 9, 0.3), Position = o + Vector3.new(lado * 3, 5.5, 18), Color = Color3.fromRGB(190, 225, 255), Transparency = 0.6, CastShadow = false, CanCollide = false }, m) -- nunca estorban el paso; solo se deslizan de adorno
		table.insert(puertas, { hoja = hoja, cerrada = hoja.Position, abierta = hoja.Position + Vector3.new(lado * 5.6, 0, 0) })
	end
	-- Botón en la puerta: abrir la tienda o cerrar puertas
	local marcaPuerta = parte({ Name = "MarcaPuerta", Size = Vector3.new(10, 6, 1), Position = o + Vector3.new(0, 4, 16), Transparency = 1, CanCollide = false, CanQuery = false }, m)
	local pPuerta = Instance.new("ProximityPrompt"); pPuerta.Style = Enum.ProximityPromptStyle.Custom; pPuerta.ActionText = "Abrir tienda"; pPuerta.ObjectText = "Puerta"
	pPuerta.HoldDuration = 0; pPuerta.MaxActivationDistance = 10; pPuerta.RequiresLineOfSight = false; pPuerta.Parent = marcaPuerta
	local pLetrero = o + Vector3.new(0, 15, 18.6)
	local letrero = parte({ Name = "Letrero", Size = Vector3.new(26, 4, 0.6), CFrame = CFrame.lookAt(pLetrero, pLetrero + AFUERA), Color = MORADO }, m)
	cartel(letrero, "Tienda de " .. jugador.DisplayName)
	local toldo = parte({ Name = "Toldo", Size = Vector3.new(48, 0.4, 3), CFrame = CFrame.new(o + Vector3.new(0, 12.6, 19.4)) * CFrame.Angles(math.rad(-15), 0, 0), Color = Color3.fromRGB(255, 122, 61) }, m)
	toldo.Material = Enum.Material.Fabric
	toldo:SetAttribute("Superficie", "toldo")

	-- Estantes: tres en la pared del fondo y uno en la pared izquierda
	local estantes = {}
	local posEst = {
		{ o + Vector3.new(-16, 0, -19.8), Vector3.new(0, 0, 1) }, { o + Vector3.new(-4, 0, -19.8), Vector3.new(0, 0, 1) },
		{ o + Vector3.new(8, 0, -19.8), Vector3.new(0, 0, 1) }, { o + Vector3.new(-22, 0, -6), Vector3.new(1, 0, 0) },
	}
	for i = 1, NUM_ESTANTES do
		local pos, mira = posEst[i][1], posEst[i][2]
		estantes[i] = construirEstante(m, CFrame.lookAt(pos, pos + mira), i)
	end

	-- Mostrador al frente, a la derecha de la entrada (como una tienda real). El jugador cobra desde atrás.
	parte({ Name = "Mostrador", Size = Vector3.new(3, 3.5, 10), Position = o + Vector3.new(14, 2.75, 5), Color = MADERA, Material = Enum.Material.Wood }, m)
	parte({ Name = "Cubierta", Size = Vector3.new(3.4, 0.3, 10.4), Position = o + Vector3.new(14, 4.65, 5), Color = MORADO }, m)
	local registradora = parte({ Name = "Registradora", Size = Vector3.new(1.8, 1.4, 2.2), Position = o + Vector3.new(14.3, 5.5, 8), Color = Color3.fromRGB(60, 60, 70) }, m)
	parte({ Name = "PantallaCaja", Size = Vector3.new(0.2, 0.9, 1.4), Position = o + Vector3.new(13.3, 6.4, 8), Color = Color3.fromRGB(61, 220, 151), Material = Enum.Material.Neon, CanCollide = false }, m)
	local pCobrar = Instance.new("ProximityPrompt"); pCobrar.Style = Enum.ProximityPromptStyle.Custom; pCobrar.ActionText = "Cobrar"; pCobrar.ObjectText = "Caja"; pCobrar.HoldDuration = 0; pCobrar.MaxActivationDistance = 12; pCobrar.RequiresLineOfSight = false; pCobrar.Enabled = false; pCobrar.Parent = registradora

	-- Mesa de sueltas (a la izquierda, a media tienda)
	local MX, MZ = -12, 0
	parte({ Name = "MesaSueltas", Size = Vector3.new(9, 0.4, 5), Position = o + Vector3.new(MX, 3.3, MZ), Color = Color3.fromRGB(40, 110, 70), Material = Enum.Material.Fabric }, m)
	for _, d in ipairs({ { -4, -2 }, { 4, -2 }, { -4, 2 }, { 4, 2 } }) do
		parte({ Name = "Pata", Size = Vector3.new(0.4, 2.8, 0.4), Position = o + Vector3.new(MX + d[1], 1.9, MZ + d[2]), Color = MADERA }, m)
	end
	local pMesa = o + Vector3.new(MX, 5.6, MZ - 2.6)
	local cMesa = parte({ Name = "CartelMesa", Size = Vector3.new(6, 1.2, 0.3), CFrame = CFrame.lookAt(pMesa, pMesa + AFUERA), Color = MORADO }, m)
	cartel(cMesa, "Cartas sueltas")
	local cartasMesa = Instance.new("Folder"); cartasMesa.Name = "CartasMesa"; cartasMesa.Parent = m
	local pMesaP = Instance.new("ProximityPrompt"); pMesaP.Style = Enum.ProximityPromptStyle.Custom; pMesaP.ActionText = "Poner cartas"; pMesaP.ObjectText = "Mesa de sueltas"
	pMesaP.HoldDuration = 0; pMesaP.MaxActivationDistance = 9; pMesaP.RequiresLineOfSight = false; pMesaP.Parent = cMesa

	-- Vitrina de gradeadas (pared derecha, hacia el fondo)
	local VX, VZ = 21.5, -7
	parte({ Name = "VitrinaBase", Size = Vector3.new(3, 3, 10), Position = o + Vector3.new(VX, 2.5, VZ), Color = MORADO }, m)
	-- Vidrio de plástico: el material Glass esconde lo transparente que tiene detrás
	parte({ Name = "VitrinaVidrio", Size = Vector3.new(3, 4, 10), Position = o + Vector3.new(VX, 6, VZ), Color = Color3.fromRGB(200, 230, 255), Transparency = 0.85, Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false }, m)
	local cVit = parte({ Name = "CartelVitrina", Size = Vector3.new(0.3, 1.2, 6), Position = o + Vector3.new(VX - 1.6, 8.8, VZ), Color = MORADO }, m)
	cartel(cVit, "Vitrina ✦", Enum.NormalId.Left)
	local cartasVitrina = Instance.new("Folder"); cartasVitrina.Name = "CartasVitrina"; cartasVitrina.Parent = m
	local pVit = Instance.new("ProximityPrompt"); pVit.Style = Enum.ProximityPromptStyle.Custom; pVit.ActionText = "Ver gradeadas"; pVit.ObjectText = "Vitrina"
	pVit.HoldDuration = 0; pVit.MaxActivationDistance = 9; pVit.RequiresLineOfSight = false; pVit.Parent = cVit
	-- Botones para quien VISITA esta tienda (multijugador): ver la mesa y la vitrina del dueño
	local function pVisita(padre, accion)
		local pv = Instance.new("ProximityPrompt"); pv.Style = Enum.ProximityPromptStyle.Custom; pv.ActionText = accion; pv.ObjectText = "Tienda de " .. jugador.DisplayName
		pv.HoldDuration = 0; pv.MaxActivationDistance = 9; pv.RequiresLineOfSight = false; pv:SetAttribute("Visitas", true); pv.Parent = padre
		return pv
	end
	local pMesaV = pVisita(cMesa, "Ver cartas en venta")
	local pVitV = pVisita(cVit, "Ver su vitrina")

	-- Plataforma de entregas AFUERA, en la banqueta (la camioneta deja ahí las cajas) y contenedor de reciclaje
	local ZX, ZZ = -14, 25
	local zona = parte({ Name = "ZonaEntregas", Size = Vector3.new(10, 0.15, 5.4), Position = o + Vector3.new(ZX, 0.68, ZZ), Color = Color3.fromRGB(255, 210, 61), Material = Enum.Material.SmoothPlastic }, m)
	cartel(zona, "ENTREGA", Enum.NormalId.Top).TextColor3 = Color3.fromRGB(120, 90, 0)
	local pDejar = Instance.new("ProximityPrompt"); pDejar.Style = Enum.ProximityPromptStyle.Custom; pDejar.ActionText = "Dejar caja aquí"; pDejar.ObjectText = "Entregas"; pDejar.HoldDuration = 0; pDejar.MaxActivationDistance = 8; pDejar.RequiresLineOfSight = false; pDejar.Enabled = false; pDejar.Parent = zona
	local cajasPiso = Instance.new("Folder"); cajasPiso.Name = "CajasPiso"; cajasPiso.Parent = m
	local BX, BZ = -22, 22
	local bote = parte({ Name = "Contenedor", Size = Vector3.new(2.4, 3.2, 2.4), Position = o + Vector3.new(BX, 2.2, BZ), Color = Color3.fromRGB(46, 170, 90), Material = Enum.Material.SmoothPlastic }, m)
	parte({ Name = "Tapa", Size = Vector3.new(2.6, 0.3, 2.6), Position = o + Vector3.new(BX, 3.95, BZ), Color = Color3.fromRGB(30, 120, 60) }, m)
	cartel(bote, "♻️", Enum.NormalId.Right)
	local pTirar = Instance.new("ProximityPrompt"); pTirar.Style = Enum.ProximityPromptStyle.Custom; pTirar.ActionText = "Tirar caja vacía"; pTirar.ObjectText = "Reciclaje"; pTirar.HoldDuration = 0; pTirar.MaxActivationDistance = 9; pTirar.RequiresLineOfSight = false; pTirar.Enabled = false; pTirar.Parent = bote

	-- Escenario para abrir sobres frente a la multitud (junto al ventanal izquierdo, mirando hacia adentro)
	local EX, EZ = -15, 12
	parte({ Name = "Escenario", Size = Vector3.new(6.4, 0.8, 4.6), Position = o + Vector3.new(EX, 1.4, EZ), Color = Color3.fromRGB(70, 45, 140), Material = Enum.Material.SmoothPlastic }, m)
	parte({ Name = "BordeEscenario", Size = Vector3.new(6.6, 0.25, 4.8), Position = o + Vector3.new(EX, 1.9, EZ), Color = Color3.fromRGB(255, 210, 61), Material = Enum.Material.Neon, CanCollide = false }, m)
	parte({ Name = "Escalon", Size = Vector3.new(2.4, 0.4, 1.2), Position = o + Vector3.new(EX, 1.2, EZ - 2.9), Color = Color3.fromRGB(70, 45, 140) }, m)
	local mesaE = parte({ Name = "MesaEscenario", Size = Vector3.new(2.6, 0.25, 1.4), Position = o + Vector3.new(EX, 4, EZ - 0.9), Color = MADERA, Material = Enum.Material.Wood }, m)
	parte({ Name = "PataEscenario", Size = Vector3.new(0.4, 2, 0.4), Position = o + Vector3.new(EX, 2.85, EZ - 0.9), Color = MADERA }, m)
	local pCartelE = o + Vector3.new(EX, 7.2, EZ + 2.1)
	local cartelE = parte({ Name = "CartelEscenario", Size = Vector3.new(5.6, 1.3, 0.25), CFrame = CFrame.lookAt(pCartelE, pCartelE - AFUERA), Color = MORADO }, m)
	cartel(cartelE, "🎤 ESCENARIO")
	parte({ Name = "PosteE", Size = Vector3.new(0.3, 5, 0.3), Position = o + Vector3.new(EX - 2.6, 4.3, EZ + 2.1), Color = MORADO }, m)
	parte({ Name = "PosteE", Size = Vector3.new(0.3, 5, 0.3), Position = o + Vector3.new(EX + 2.6, 4.3, EZ + 2.1), Color = MORADO }, m)
	local pEsc = Instance.new("ProximityPrompt"); pEsc.Style = Enum.ProximityPromptStyle.Custom; pEsc.ActionText = "Abrir frente a la multitud"; pEsc.ObjectText = "Escenario"
	pEsc.HoldDuration = 0; pEsc.MaxActivationDistance = 9; pEsc.RequiresLineOfSight = false; pEsc.Parent = mesaE

	-- Con la ciudad grande apagada, cada tienda arma su propia calle y vecinos (como en la versión 37)
	if not Ciudad.MUNDO_ACTIVO then
		local okC, errC = pcall(Ciudad.construir, m, o, lote)
		if not okC then warn("[Tienda] calle: " .. tostring(errC)) end
	end
	if temporadaHoy() == "navidad" then
		local okN, errN = pcall(Ciudad.navidad, m, o)
		if not okN then warn("[Tienda] navidad: " .. tostring(errN)) end
	end

	local spawnJugador = o + Vector3.new(4, 3, 2)
	-- Punto de aparición de esta tienda: el jugador aparece aquí al tocar JUGAR (Roblox lo pone a la altura correcta)
	local pa = Instance.new("SpawnLocation"); pa.Name = "Aparicion"; pa.Anchored = true; pa.Size = Vector3.new(4, 1, 4)
	pa.Position = o + Vector3.new(4, 0.55, 2); pa.Transparency = 1; pa.CanCollide = false; pa.CanTouch = false; pa.CanQuery = false
	pa.Neutral = true; pa.Duration = 0; pa.Enabled = true; pa.Parent = m
	local puerta = o + Vector3.new(0, 3, 26)
	local fila = {}
	for i = 1, 5 do fila[i] = o + Vector3.new(10.5, 3, 8 - (i - 1) * 3.5) end

	-- Las puertas se abren cuando alguien (jugador o NPC) está cerca
	task.spawn(function()
		local abiertas = false
		local centroPuerta = o + Vector3.new(0, 3, 18)
		task.wait(1) -- espera a que el local ya esté en el mundo
	while m.Parent do
			local cerca = false
			for _, h in ipairs(workspace:GetPartBoundsInRadius(centroPuerta, 9)) do
				if h.Name == "HumanoidRootPart" then cerca = true; break end
			end
			if cerca ~= abiertas then
				abiertas = cerca
				for _, d in ipairs(puertas) do
					TweenService:Create(d.hoja, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Position = cerca and d.abierta or d.cerrada }):Play()
				end
			end
			task.wait(0.25)
		end
	end)

	m.Parent = workspace

	local t = setmetatable({ mesaPos = o + Vector3.new(MX, 0, MZ), cartasMesa = cartasMesa, vitrinaPos = o + Vector3.new(VX, 0, VZ), cartasVitrina = cartasVitrina, caja = registradora.Position,
		jugador = jugador, perfil = perfil, avisar = avisar, modelo = m, lote = lote, o = o,
		estantes = estantes, pCobrar = pCobrar, pDejar = pDejar, pTirar = pTirar, cajasPiso = cajasPiso, zona = o + Vector3.new(ZX, 0, ZZ),
		spawn = spawnJugador, puntoAparicion = pa, puerta = puerta, entrada = o + Vector3.new(0, 3, 15), centro = o + Vector3.new(-2, 3, 4), filaPos = fila,
		fila = {}, clientes = 0, abierta = false, restante = 0, hoy = nuevoHoy(),
		enCamino = 0,
	}, Tienda)
	t.escenario = o + Vector3.new(EX, 0, EZ)
	t.fondo = fondo
	t.pPuerta = pPuerta
	pPuerta.Triggered:Connect(function(quien)
		if quien ~= jugador then return end
		if not t.abierta then t:abrir() elseif not t.puertasCerradas then t:cerrarPuertas() end
	end)
	pMesaP.Triggered:Connect(function(quien) if quien == jugador and t.abrirMenu then t.abrirMenu("album") end end)
	pVit.Triggered:Connect(function(quien) if quien == jugador and t.abrirMenu then t.abrirMenu("gradeo") end end)
	pEsc.Triggered:Connect(function(quien) if quien == jugador and t.abrirEscenario then t.abrirEscenario() end end)
	pMesaV.Triggered:Connect(function(quien) if quien ~= jugador and Tienda.alVisitar then Tienda.alVisitar(quien, t) end end)
	pVitV.Triggered:Connect(function(quien) if quien ~= jugador and Tienda.alVisitar then Tienda.alVisitar(quien, t) end end)
	t:migrar()
	Progreso.asegurar(perfil)
	t:pintarDecor()
	task.defer(function() t:pintarEmpleados(); t:pintarPaquete() end)
	-- Mesa de duelos en la banqueta: duelo de práctica contra la compu (y se ve desde la calle)
	do
		local MD = o + Vector3.new(17.5, 0.6, 24.5)
		parte({ Name = "MesaDuelos", Size = Vector3.new(4.6, 0.3, 3), Position = MD + Vector3.new(0, 2.6, 0), Color = Color3.fromRGB(40, 110, 70), Material = Enum.Material.Fabric }, m)
		parte({ Name = "PataMesa", Size = Vector3.new(0.5, 2.5, 0.5), Position = MD + Vector3.new(0, 1.3, 0), Color = Color3.fromRGB(46, 30, 96) }, m)
		for _, dx in ipairs({ -3, 3 }) do
			parte({ Name = "Banquito", Size = Vector3.new(1.4, 0.3, 1.4), Position = MD + Vector3.new(dx, 1.6, 0), Color = Color3.fromRGB(255, 138, 61) }, m)
			parte({ Name = "PataBanquito", Size = Vector3.new(0.35, 1.5, 0.35), Position = MD + Vector3.new(dx, 0.8, 0), Color = Color3.fromRGB(46, 30, 96) }, m)
		end
		for k, dx in ipairs({ -1.2, 1.2 }) do -- cartas sobre la mesa
			local c = parte({ Name = "CartaMesa", Size = Vector3.new(1, 0.04, 1.4), Position = MD + Vector3.new(dx, 2.78, 0), CanCollide = false, Transparency = 1 }, m)
			pcall(function() Tienda.cartaEnPieza(c, k == 1 and "12" or "47", Enum.NormalId.Top) end)
		end
		local pl = MD + Vector3.new(0, 6.2, -1.2)
		local letrero = parte({ Name = "LetreroDuelos", Size = Vector3.new(5, 1.4, 0.3), CFrame = CFrame.lookAt(pl, pl + Vector3.new(0, 0, 1)), Color = Color3.fromRGB(46, 30, 96) }, m)
		parte({ Name = "PosteLetrero", Size = Vector3.new(0.3, 5.4, 0.3), Position = MD + Vector3.new(0, 3, -1.4), Color = Color3.fromRGB(46, 30, 96) }, m)
		cartel(letrero, "⚔️ MESA DE DUELOS").TextColor3 = Color3.fromRGB(255, 210, 61)
		local pr = Instance.new("ProximityPrompt"); pr.Style = Enum.ProximityPromptStyle.Custom; pr.ActionText = "Duelo de práctica"; pr.ObjectText = "Mesa de duelos"
		pr.HoldDuration = 0; pr.MaxActivationDistance = 9; pr.RequiresLineOfSight = false; pr.Parent = m:FindFirstChild("MesaDuelos")
		pr.Triggered:Connect(function(quien) if quien == jugador and Tienda.alPractica then Tienda.alPractica(quien) end end)
	end
	-- Letrero con la calificación de la tienda, en la banqueta (idea de My Trading Card Shop)
	local pCal = o + Vector3.new(9, 3.4, 22)
	local cal = parte({ Name = "LetreroCalificacion", Size = Vector3.new(4.4, 4.4, 0.3), CFrame = CFrame.lookAt(pCal, pCal + Vector3.new(0, 0, 1)) * CFrame.Angles(math.rad(-10), 0, 0), Color = Color3.new(1, 1, 1) }, m)
	parte({ Name = "PataLetrero", Size = Vector3.new(0.3, 1.4, 0.3), Position = o + Vector3.new(9, 1.3, 22.2), Color = Color3.fromRGB(46, 30, 96) }, m)
	t.textoCalificacion = cartel(cal, "")
	local pCal2 = Instance.new("ProximityPrompt"); pCal2.Style = Enum.ProximityPromptStyle.Custom; pCal2.ActionText = "Leer reseñas"; pCal2.ObjectText = "Calificación"
	pCal2.HoldDuration = 0; pCal2.MaxActivationDistance = 9; pCal2.RequiresLineOfSight = false; pCal2.Parent = cal
	pCal2.Triggered:Connect(function(quien) if quien == jugador and t.abrirMenu then t.abrirMenu("resenas") end end)
	t.textoCalificacion.TextColor3 = Color3.fromRGB(32, 25, 66)
	t:pintarEstantes()
	t:pintarCajas()
	t:pintarExhibicion()

	for i in ipairs(estantes) do t:conectarEstante(i) end
	t:pintarLocal() -- ampliación, estantes 5 y 6 y mesas de juego (si ya los compró)
	t:pintarColores() -- colores que eligió en 🛠️ Construir → Pintar
	t:pintarMercancia() -- botanas, refrescos, micas… en el mostrador (7.12)
	if t.pintarColeccion then t:pintarColeccion() end -- vitrina de colección personal (7.16)
	pDejar.Triggered:Connect(function(quien) if t:puede(quien) then t:dejarCaja(quien) end end)
	pTirar.Triggered:Connect(function(quien) if t:puede(quien) then t:tirarCaja(quien) end end)
	pCobrar.Triggered:Connect(function(quien)
		if not t:puede(quien) then return end
		local tk, n = t:iniciarCobro()
		-- el ayudante cobra con su propia pantalla de caja; el dinero es del dueño (7.13)
		local destino = quien == jugador and t or Tienda.de(quien)
		if tk and destino and destino.abrirCobro then destino.abrirCobro(tk, n) end
	end)
	jugador.CharacterAdded:Connect(function() task.wait(0.5); t:pintarMano() end)

	tiendas[jugador] = t
	return t
end

function Tienda.de(j) return tiendas[j] end

-- Botones de un estante: acomodar (mantener presionado sigue acomodando) y «Tomar uno»
function Tienda:conectarEstante(i)
	local e, jugador = self.estantes[i], self.jugador
	local soltado = true
	e.prompt.Triggered:Connect(function(quien)
		if not self:puede(quien) then return end
		soltado = false
		if not self:acomodar(i, true, quien) then return end
		task.spawn(function()
			task.wait(0.35)
			while not soltado and self:acomodar(i, false, quien) do task.wait(0.2) end
		end)
	end)
	e.prompt.TriggerEnded:Connect(function(quien) if self:puede(quien) then soltado = true end end)
	e.pTomar.Triggered:Connect(function(quien) if quien == jugador then self:tomarUno(i) end end)
end

-- ===== Ampliación: Sala de juego al fondo del local (z de -22 a -48), con puerta al fondo a la derecha =====
local SALA_Z0, SALA_Z1 = -22, -48
local PUERTA_SALA_X = 18
local POS_ESTANTES_SALA = { estante5 = Vector3.new(-12, 0, -45.8), estante6 = Vector3.new(4, 0, -45.8) }
local POS_MESAS = { mesa1 = Vector3.new(-17, 0, -30), mesa2 = Vector3.new(-6, 0, -30), mesa3 = Vector3.new(5, 0, -30), mesa4 = Vector3.new(-17, 0, -38) }
function Tienda:enSala(pos) return pos.Z < self.o.Z + SALA_Z0 end
function Tienda:pintarLocal()
	local p, o, m = self.perfil, self.o, self.modelo
	if not p.ampliado then return end
	local MORADO = Color3.fromRGB(46, 30, 96)
	local MADERA = Color3.fromRGB(160, 110, 70)
	if not self.salaHecha then
		self.salaHecha = true
		local f = Instance.new("Folder"); f.Name = "SalaDeJuego"; f.Parent = m
		local pared = { Color = Color3.fromRGB(255, 240, 220), Material = Enum.Material.SmoothPlastic }
		local function muro(nombre, tam, pos, extra)
			local props = { Name = nombre, Size = tam, Position = o + pos }
			for k, v in pairs(pared) do props[k] = v end
			for k, v in pairs(extra or {}) do props[k] = v end
			local q = parte(props, f)
			q:SetAttribute("Superficie", "paredes") -- se puede pintar desde 🛠️ Construir
			return q
		end
		-- el muro del fondo del local se cambia por uno con puerta (8 de ancho, a la derecha)
		if self.fondo then self.fondo:Destroy(); self.fondo = nil end
		local x0, x1 = PUERTA_SALA_X - 4, PUERTA_SALA_X + 4
		muro("FondoConPuerta", Vector3.new(x0 + 24, 12, 1), Vector3.new((-24 + x0) / 2, 6.5, -22))
		muro("FondoConPuerta", Vector3.new(24 - x1, 12, 1), Vector3.new((x1 + 24) / 2, 6.5, -22))
		muro("DintelSala", Vector3.new(8, 3, 1), Vector3.new(PUERTA_SALA_X, 11, -22))
		local pc = o + Vector3.new(PUERTA_SALA_X, 10.7, -21.3)
		local cartelS = parte({ Name = "CartelSala", Size = Vector3.new(7.6, 1.4, 0.2), CFrame = CFrame.lookAt(pc, pc + Vector3.new(0, 0, 1)), Color = MORADO }, f)
		cartel(cartelS, "🎲 SALA DE JUEGO")
		-- el cuarto nuevo
		parte({ Name = "PisoSala", Size = Vector3.new(48, 1, 26), Position = o + Vector3.new(0, 0.5, (SALA_Z0 + SALA_Z1) / 2), Color = Color3.fromRGB(205, 225, 245), Material = Enum.Material.WoodPlanks }, f):SetAttribute("Superficie", "piso")
		self.fondoSala = muro("FondoSala", Vector3.new(48, 12, 1), Vector3.new(0, 6.5, SALA_Z1))
		muro("IzqSala", Vector3.new(1, 12, 26), Vector3.new(-24, 6.5, (SALA_Z0 + SALA_Z1) / 2))
		muro("DerSala", Vector3.new(1, 12, 26), Vector3.new(24, 6.5, (SALA_Z0 + SALA_Z1) / 2))
		-- tapete del pasillo y lámparas
		parte({ Name = "Pasillo", Size = Vector3.new(6, 0.05, 24), Position = o + Vector3.new(PUERTA_SALA_X, 1.03, -35), Color = Color3.fromRGB(176, 108, 255), CanCollide = false }, f)
		for _, x in ipairs({ -12, 6 }) do
			local l = parte({ Name = "LamparaSala", Size = Vector3.new(4, 0.4, 4), Position = o + Vector3.new(x, 11.6, -34), Color = Color3.fromRGB(255, 240, 200), Material = Enum.Material.Neon }, f)
			local luz = Instance.new("PointLight"); luz.Range = 22; luz.Brightness = 1.2; luz.Parent = l
		end
	end
	-- estantes 5 y 6 (una vez construidos se quedan; tienen sus botones conectados)
	for _, id in ipairs({ "estante5", "estante6" }) do
		local k = id == "estante5" and 5 or 6
		if p.muebles[id] and not self.estantes[k] and #self.estantes == k - 1 then
			local pos = o + POS_ESTANTES_SALA[id]
			self.estantes[k] = construirEstante(m, CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), k)
			self:conectarEstante(k)
		end
	end
	while #p.tienda.estantes < #self.estantes do table.insert(p.tienda.estantes, { tipo = nil, n = 0 }) end
	self:pintarEstantes()
	-- mesas de juego
	self.mesas = self.mesas or {}
	for _, id in ipairs({ "mesa1", "mesa2", "mesa3", "mesa4" }) do
		if p.muebles[id] and not self.mesas[id] then
			-- dónde va: la posición que el jugador eligió al moverla (🛠️ Construir → Mover) o la de fábrica
			local pm = p.posMesas and p.posMesas[id]
			local c = o + (pm and Vector3.new(pm.x, 0, pm.z) or POS_MESAS[id])
			local girada = pm and pm.r == 1
			local function rot(v) return girada and Vector3.new(v.Z, v.Y, v.X) or v end -- girada: lo largo queda de frente
			local fm = Instance.new("Model"); fm.Name = "MesaJuego_" .. id; fm.Parent = m
			local tabla = parte({ Name = "TableroMesa", Size = rot(Vector3.new(5, 0.3, 3.2)), Position = c + Vector3.new(0, 3.3, 0), Color = Color3.fromRGB(40, 110, 70), Material = Enum.Material.Fabric }, fm)
			parte({ Name = "Borde", Size = rot(Vector3.new(5.4, 0.25, 3.6)), Position = c + Vector3.new(0, 3.1, 0), Color = MADERA, Material = Enum.Material.Wood }, fm)
			parte({ Name = "Pata", Size = Vector3.new(0.6, 2.6, 0.6), Position = c + Vector3.new(0, 1.8, 0), Color = MORADO }, fm)
			local asientos = {}
			for k, dx in ipairs({ -3.6, 3.6 }) do
				local off = rot(Vector3.new(dx, 0, 0))
				local seat = Instance.new("Seat"); seat.Name = "Banco"; seat.Anchored = true; seat.Size = Vector3.new(1.8, 0.4, 1.8); seat.Position = c + off + Vector3.new(0, 2.1, 0)
				seat.Color = Color3.fromRGB(255, 138, 61); seat.CFrame = CFrame.lookAt(seat.Position, c + Vector3.new(0, 2.1, 0)); seat.Disabled = false; seat.Parent = fm
				parte({ Name = "PataBanco", Size = Vector3.new(0.4, 1.6, 0.4), Position = c + off + Vector3.new(0, 1.1, 0), Color = MORADO }, fm)
				asientos[k] = seat
			end
			local pl = c + Vector3.new(0, 6.4, 0)
			local cartelM = parte({ Name = "CartelMesa", Size = Vector3.new(4.6, 1.1, 0.2), CFrame = CFrame.lookAt(pl, pl + Vector3.new(0, 0, 1)), Color = MORADO, CanCollide = false }, fm)
			local tc = cartel(cartelM, "🎲 $" .. Progreso.tarifaMesa(p) .. " por jugar")
			local cartas = Instance.new("Folder"); cartas.Name = "Cartas"; cartas.Parent = fm
			self.mesas[id] = { c = c, tablero = tabla, asientos = asientos, cartas = cartas, ocupada = false, texto = tc, modelo = fm, girada = girada }
		end
	end
	for _, me in pairs(self.mesas) do me.texto.Text = "🎲 $" .. Progreso.tarifaMesa(p) .. " por jugar" end
	if self.pintarZona then self:pintarZona() end -- 2ª ampliación: zona de coleccionistas (TiendaExtra)
	if self.pintarColores then self:pintarColores() end
end

-- Comprar la ampliación o un mueble (desde 🛠️ Construir)
function Tienda:comprarLocal(id)
	local p = self.perfil
	local def = id == "sala" and Progreso.AMPLIACION or Progreso.MUEBLE[id]
	if not def then return false, "No existe" end
	if id == "sala" then
		if p.ampliado then return false, "Ya tienes la Sala de juego" end
	else
		if not p.ampliado then return false, "Primero compra la Sala de juego (ampliación)" end
		if p.muebles[id] then return false, "Ya lo tienes" end
		if def.requiere and not p.muebles[def.requiere] then return false, "Primero compra " .. Progreso.MUEBLE[def.requiere].nombre end
	end
	if p.nivel < def.nivel then return false, "Se desbloquea en el nivel " .. def.nivel end
	if p.dinero < def.costo then return false, "No te alcanza: cuesta $" .. def.costo end
	p.dinero = r2(p.dinero - def.costo); self.hoy.gastos = r2((self.hoy.gastos or 0) + def.costo)
	if id == "sala" then p.ampliado = true else p.muebles[id] = true end
	self:pintarLocal()
	self.avisar(id == "sala" and "🏗️ ¡Tu local creció! Entra a la Sala de juego por la puerta del fondo a la derecha y pon mesas en 🛠️ Construir"
		or ("🪑 ¡Pusiste " .. def.nombre .. "!" .. (def.tipo == "mesa" and " Cuando abras, los clientes vendrán a jugar y pagarán la tarifa" or "")))
	self:emitir()
	return true
end

-- ===== Mesas de juego: llegan dos clientes, se sientan, pagan la tarifa y juegan un rato =====
local FRASES_MESA = { "¡Te toca!", "¡Ataque con ventaja de fuego! 🔥", "¡No puede ser! 😱", "¡Gané esta ronda!", "Revancha…", "¡Qué buena carta! ✨", "Mmm… déjame pensar", "¡Empate! 😅" }
function Tienda:partidaMesa(id)
	local me = self.mesas and self.mesas[id]
	if not me or me.ocupada then return end
	me.ocupada = true
	local p = self.perfil
	local npcs = {}
	for k = 1, 2 do
		local npc, hum = Personas.cliente(self.puerta + Vector3.new(math.random(-4, 4), 0, 5 + k), math.random() < 0.25)
		if npc then npc.Parent = self.modelo; table.insert(npcs, { npc = npc, hum = hum, asiento = me.asientos[k] }) end
	end
	local sentados = 0
	for _, n in ipairs(npcs) do
		task.spawn(function()
			self:caminar(n.hum, self.entrada, 10)
			self:caminar(n.hum, n.asiento.Position + (me.c - n.asiento.Position).Unit * -1.6 + Vector3.new(0, 1, 0), 18)
			if n.hum.Parent and self.abierta then n.asiento:Sit(n.hum); sentados += 1 end
		end)
	end
	local t0 = os.clock()
	while sentados < #npcs and os.clock() - t0 < 30 and self.abierta do task.wait(0.5) end
	if sentados > 0 and self.abierta then
		local tarifa = Progreso.tarifaMesa(p) * sentados
		p.dinero = r2(p.dinero + tarifa)
		self.hoy.ingresos = r2(self.hoy.ingresos + tarifa); self.hoy.mesas = (self.hoy.mesas or 0) + sentados; self.hoy.ingMesas = (self.hoy.ingMesas or 0) + tarifa
		self:sumar("income", tarifa)
		globo(me.tablero, "+$" .. tarifa .. " 🎲", 3)
		self:emitir()
		-- cartas sobre la mesa
		for k, dx in ipairs({ -1.2, 1.2 }) do
			local off = me.girada and Vector3.new(0, 0, dx) or Vector3.new(dx, 0, 0)
			local c = parte({ Name = "CartaJuego", Size = Vector3.new(1, 0.04, 1.4), Position = me.c + off + Vector3.new(0, 3.47, 0), CanCollide = false, Transparency = 1 }, me.cartas)
			pcall(function() Tienda.cartaEnPieza(c, tostring(math.random(1, 206)), Enum.NormalId.Top) end)
		end
		local dur = 25 + math.random() * 20
		local tj = os.clock()
		while os.clock() - tj < dur and self.abierta do
			task.wait(4 + math.random() * 4)
			local n = npcs[math.random(1, #npcs)]
			if n and n.npc.Parent then globo(n.npc:FindFirstChild("Head") or n.npc.PrimaryPart, FRASES_MESA[math.random(1, #FRASES_MESA)], 2.5) end
		end
	end
	me.cartas:ClearAllChildren()
	for _, n in ipairs(npcs) do
		task.spawn(function()
			local w = n.asiento:FindFirstChild("SeatWeld"); if w then w:Destroy() end
			if n.hum.Parent then n.hum.Sit = false; n.hum.Jump = true end
			task.wait(0.4)
			self:caminar(n.hum, self.puerta, 25)
			if n.npc.Parent then n.npc:Destroy() end
		end)
	end
	task.wait(3)
	me.ocupada = false
end
function Tienda:cicloMesas()
	while self.abierta and self.modelo.Parent do
		task.wait(6 + math.random() * 8)
		if not self.abierta or self.puertasCerradas then break end
		local libres = {}
		for id, me in pairs(self.mesas or {}) do if not me.ocupada and not self.torneo then table.insert(libres, id) end end
		if #libres > 0 and math.random() < 0.7 then task.spawn(function() self:partidaMesa(libres[math.random(1, #libres)]) end) end
	end
end

function Tienda:xp(n) self.hoy.xp = (self.hoy.xp or 0) + n; Progreso.darXP(self.perfil, n, self.alSubir) end
function Tienda:sumar(key, n) Progreso.sumar(self.perfil, key, n, self.avisar) end
function Tienda:resena(tipo)
	Progreso.resena(self.perfil, tipo)
	self.hoy.resenas[tipo] = (self.hoy.resenas[tipo] or 0) + 1
end

-- Partidas de la prueba anterior (un solo estante + bodega) y arreglos al cargar
function Tienda:migrar()
	local p = self.perfil
	local ti = p.tienda or {}
	p.tienda = ti
	ti.dia = ti.dia or 1
	if not ti.estantes then
		ti.estantes = {}
		for i = 1, NUM_ESTANTES do ti.estantes[i] = { tipo = nil, n = 0 } end
		local viejos = (ti.estante or 0) + (ti.bodega or 0) + (ti.enCamino or 0)
		local enEstante = math.min(CAP_ESTANTE, ti.estante or 0)
		if enEstante > 0 then ti.estantes[1] = { tipo = "origen", n = enEstante } end
		viejos -= enEstante
		ti.cajas = {}
		while viejos > 0 and #ti.cajas < MAX_CAJAS do
			table.insert(ti.cajas, { tipo = "origen", n = math.min(CAJA_SOBRES, viejos) })
			viejos -= CAJA_SOBRES
		end
		ti.estante, ti.bodega, ti.enCamino = nil, nil, nil
	end
	while #ti.estantes < NUM_ESTANTES do table.insert(ti.estantes, { tipo = nil, n = 0 }) end
	ti.cajas = ti.cajas or {}
	-- lo que venía en camino cuando te saliste ya llegó
	for _, tipo in ipairs(ti.pendientes or {}) do table.insert(ti.cajas, { tipo = tipo, n = CAJA_SOBRES }) end
	ti.pendientes = {}
	for _, c in ipairs(ti.cajas) do c.mano = nil; c.manoA = nil; c.lleva = nil end
	-- precios y mercado (web: S.prices y S.market, empiezan en el precio de mercado)
	p.precios = p.precios or {}
	p.mercado = p.mercado or {}
	for _, k in ipairs(TIPOS) do
		local d = defSobre(k)
		p.mercado[k] = p.mercado[k] or d.mercado
		p.precios[k] = p.precios[k] or d.mercado
	end
end

function Tienda:mano(quien)
	local campo = (quien and quien ~= self.jugador) and "manoA" or "mano"
	for _, c in ipairs(self.perfil.tienda.cajas) do if c[campo] then return c end end
	return nil
end
-- cualquiera de las dos manos (para pintar los lugares verdes y los botones compartidos)
function Tienda:manoAlguna() return self:mano() or (self.ayudante and self:mano(self.ayudante)) end
function Tienda:puede(quien) return quien == self.jugador or (self.ayudante ~= nil and quien == self.ayudante) end
function Tienda:avisarA(quien, msg)
	if not quien or quien == self.jugador then self.avisar(msg); return end
	local t = Tienda.de(quien)
	if t and t.avisar then t.avisar(msg) end
end

function Tienda:tiposInfo()
	local p, lista = self.perfil, {}
	for _, k in ipairs(TIPOS) do
		local d = defSobre(k)
		local ok, motivo = disponible(p, k)
		if ok or not d.temporada then -- los de temporada solo se muestran en su temporada
			table.insert(lista, { id = k, nombre = d.corto, color = d.color, costoCaja = r2(d.costo * CAJA_SOBRES * self:factorMayoreo(k)), porCaja = self:sobresPorCaja(k), mercado = p.mercado[k], precio = p.precios[k], ok = ok, motivo = motivo })
		end
	end
	return lista
end

function Tienda:estado()
	if self.textoCalificacion then
		local cal, n = Progreso.calificacion(self.perfil)
		self.textoCalificacion.Text = cal and string.format("CALIFICACIÓN\n%.1f ★\n%d reseñas", cal, n) or "CALIFICACIÓN\n—\n¡Abre tu tienda!"
	end
	if self.pPuerta then
		self.pPuerta.Enabled = not (self.abierta and self.puertasCerradas)
		self.pPuerta.ActionText = self.abierta and "Cerrar puertas" or "Abrir tienda"
	end
	local ti = self.perfil.tienda
	local est = {}
	for i, e in ipairs(ti.estantes) do est[i] = { tipo = e.tipo, n = e.n, nombre = e.tipo and defSobre(e.tipo).corto or nil } end
	local m = self:mano()
	local piso = 0
	for _, c in ipairs(ti.cajas) do if not c.mano and not c.manoA then piso += 1 end end
	return { caja = self.caja, duracion = DURACION_DIA, capacidad = CAP_ESTANTE, estantes = est, cajasPiso = piso, enCamino = self.enCamino, espacio = self:espacioCajas(), maxCajas = MAX_CAJAS,
		mano = m and { tipo = m.tipo, n = m.n, nombre = defSobre(m.tipo).corto } or nil, tipos = self:tiposInfo(),
		dia = ti.dia, calificacion = (Progreso.calificacion(self.perfil)), merc = self.perfil.mercancia, nivel = self.perfil.nivel, abierta = self.abierta, puertasCerradas = self.puertasCerradas, clientes = self.clientes, restante = math.max(0, math.floor(self.restante)), hoy = self.hoy, fila = #self.fila }
end

-- Un sobre 3D (para estantes y cajas)
local function sobre3D(padre, tipo, cf, tam)
	local d = defSobre(tipo)
	local s = parte({ Name = "Sobre", Size = tam or Vector3.new(1, 1.5, 0.15), CFrame = cf, Color = colorHex(d.color), Material = Enum.Material.SmoothPlastic, CanCollide = false }, padre)
	local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Front; g.PixelsPerStud = 60; g.Parent = s
	if ArteSobres[tipo] then -- arte del sobre (con su brillo metálico); la pieza queda casi invisible detrás
		s.Transparency = 1
		local im = Instance.new("ImageLabel"); im.Size = UDim2.fromScale(1, 1); im.BackgroundTransparency = 1; im.Image = ArteSobres[tipo]; im.ScaleType = Enum.ScaleType.Fit; im.Parent = g
		return s
	end
	local tx = Instance.new("TextLabel"); tx.Size = UDim2.fromScale(1, 1); tx.BackgroundTransparency = 1; tx.TextScaled = true; tx.Font = Enum.Font.FredokaOne
	tx.TextColor3 = Color3.new(1, 1, 1); tx.TextStrokeTransparency = 0.6; tx.Text = "CRIATURAS\n" .. d.corto; tx.Parent = g
	return s
end

function Tienda:pintarEstantes()
	local p = self.perfil
	for i, e in ipairs(self.estantes) do
		local st = p.tienda.estantes[i]
		e.sobres:ClearAllChildren()
		if st.tipo and st.n > 0 then
			e.texto.Text = string.format("%s · %d/%d · $%s", defSobre(st.tipo).corto, st.n, CAP_ESTANTE, Coleccion.fmt(p.precios[st.tipo]))
		else
			e.texto.Text = "Vacío"
		end
		for k = 1, st.n do
			local fila, col = math.floor((k - 1) / 8), (k - 1) % 8
			local y = e.repisas[fila + 1]
			sobre3D(e.sobres, st.tipo, e.cf * CFrame.new(-4.03 + col * 1.15, y + 0.8, -0.3) * CFrame.Angles(math.rad(8), 0, 0))
		end
		-- Con una caja en los brazos: lugares en verde donde caben sus sobres
		local m = self:manoAlguna()
		if m and m.n > 0 and (not st.tipo or st.n == 0 or st.tipo == m.tipo) then
			for k = st.n + 1, math.min(CAP_ESTANTE, st.n + m.n) do
				local fila, col = math.floor((k - 1) / 8), (k - 1) % 8
				local y = e.repisas[fila + 1]
				parte({ Name = "Lugar", Size = Vector3.new(1, 1.5, 0.15), CFrame = e.cf * CFrame.new(-4.03 + col * 1.15, y + 0.8, -0.3) * CFrame.Angles(math.rad(8), 0, 0),
					Color = Color3.fromRGB(61, 220, 151), Material = Enum.Material.Neon, Transparency = 0.6, CanCollide = false, CastShadow = false }, e.sobres)
			end
		end
	end
	self:pintarPrompts()
end

function Tienda:pintarPrompts()
	local m = self:manoAlguna()
	local mia = self:mano()
	for i, e in ipairs(self.estantes) do
		e.prompt.ActionText = (m and m.n > 0) and string.format("Acomodar %s (%d)", defSobre(m.tipo).corto, m.n) or "Ver estante"
	end
	for i, e in ipairs(self.estantes) do e.pTomar.Enabled = mia == nil and self.perfil.tienda.estantes[i].n > 0 end
	self.pDejar.Enabled = m ~= nil and m.n > 0
	self.pTirar.Enabled = m ~= nil
	self.pTirar.ActionText = (m and m.n > 0) and "Tirar caja" or "Tirar caja vacía"
end

-- Cajas en la zona de entregas (cuadrícula de 3 x 2)
function Tienda:pintarCajas()
	self.cajasPiso:ClearAllChildren()
	local k = 0
	for _, c in ipairs(self.perfil.tienda.cajas) do
		if not c.mano and not c.manoA and not c.lleva then
			k += 1
			local col, fil = (k - 1) % 3, math.floor((k - 1) / 3)
			local caja = parte({ Name = "Caja", Size = Vector3.new(2.3, 1.8, 2.1), Position = self.zona + Vector3.new(-2.8 + col * 2.8, 1.66, -1.2 + fil * 2.4), Color = Color3.fromRGB(196, 150, 95), Material = Enum.Material.Cardboard }, self.cajasPiso)
			parte({ Name = "Cinta", Size = Vector3.new(2.32, 0.4, 2.12), Position = caja.Position + Vector3.new(0, 0.3, 0), Color = colorHex(defSobre(c.tipo).color), CanCollide = false }, self.cajasPiso)
			cartel(caja, string.format("%s\n%d", defSobre(c.tipo).corto, c.n), Enum.NormalId.Top)
			local pr = Instance.new("ProximityPrompt"); pr.Style = Enum.ProximityPromptStyle.Custom; pr.ActionText = "Cargar caja"; pr.ObjectText = string.format("%d sobres %s", c.n, defSobre(c.tipo).corto)
			pr.HoldDuration = 0; pr.MaxActivationDistance = 8; pr.RequiresLineOfSight = false; pr.Parent = caja
			pr.Triggered:Connect(function(quien) if self:puede(quien) then self:cargarCaja(c, quien) end end)
		end
	end
end

-- La caja que llevas en los brazos (soldada al personaje)
function Tienda:pintarMano()
	self:pintarManoDe(self.jugador)
	if self.ayudante then self:pintarManoDe(self.ayudante) end
end
function Tienda:pintarManoDe(quien)
	local char = quien.Character
	if not char then return end
	local vieja = char:FindFirstChild("CajaEnMano"); if vieja then vieja:Destroy() end
	local m = self:mano(quien)
	if not m then return end
	local raiz = char:FindFirstChild("HumanoidRootPart")
	if not raiz then return end
	local caja = Instance.new("Part"); caja.Name = "CajaEnMano"; caja.Size = Vector3.new(2.2, 1.5, 1.8); caja.Material = Enum.Material.Cardboard
	caja.Color = m.n > 0 and Color3.fromRGB(196, 150, 95) or Color3.fromRGB(150, 120, 85)
	caja.CanCollide = false; caja.CanQuery = false; caja.Massless = true
	caja.CFrame = raiz.CFrame * CFrame.new(0, 0.3, -1.5)
	local w = Instance.new("WeldConstraint"); w.Part0 = raiz; w.Part1 = caja; w.Parent = caja
	cartel(caja, m.n > 0 and string.format("%s · %d", defSobre(m.tipo).corto, m.n) or "vacía", Enum.NormalId.Top)
	caja.Parent = char
end

function Tienda:cambioCajas()
	self:pintarCajas(); self:pintarMano(); self:pintarEstantes(); self:emitir()
end

-- «Tomar uno»: saca un sobre del estante y lo abre el jugador (ya lo pagó al comprar la caja)
function Tienda:tomarUno(i)
	local st = self.perfil.tienda.estantes[i]
	if self:mano() or not st or st.n <= 0 or not st.tipo then return end
	if not self.abrirTomado then return end
	local tipo = st.tipo
	st.n -= 1
	if st.n == 0 then st.tipo = nil end
	self:pintarEstantes(); self:emitir()
	self.abrirTomado(tipo)
end

-- Carta dibujada en una pieza (su arte recortado de la hoja)
-- Carta dibujada en una pieza (su arte recortado de la hoja)
local function cartaEnPieza(parteBase, clave, cara)
	local info = Sobres.info(clave)
	local a = Arte.cartas[info.n]
	local g = Instance.new("SurfaceGui"); g.Face = cara or Enum.NormalId.Top; g.PixelsPerStud = 80; g.LightInfluence = 0; g.Parent = parteBase
	local img = Instance.new("ImageLabel"); img.Size = UDim2.fromScale(1, 1); img.BackgroundTransparency = 1
	if a then img.Image = Arte.hojas[a[1]]; img.ImageRectOffset = Vector2.new(a[2], a[3]); img.ImageRectSize = Vector2.new(Arte.ancho, Arte.alto) end
	img.Parent = g
	return g
end

Tienda.cartaEnPieza = cartaEnPieza

-- Gradeada en su cápsula: marco del color de su calificación (10 = rojo con filo dorado), etiqueta arriba y la carta abajo.
-- Va dibujada sobre la pieza (antes la nota flotaba en un letrerito aparte y se encimaba con las de al lado).
local function capsulaEnPieza(pieza, clave, nota, cara)
	local info = Sobres.info(clave)
	local a = Arte.cartas[info.n]
	pieza.Color = Grados.color(nota)
	local g = Instance.new("SurfaceGui"); g.Name = "Capsula"; g.Face = cara; g.PixelsPerStud = 100; g.LightInfluence = 0; g.Parent = pieza
	local marco = Instance.new("Frame"); marco.Name = "Marco"; marco.Size = UDim2.fromScale(1, 1); marco.BackgroundColor3 = Grados.color(nota); marco.BorderSizePixel = 0; marco.Parent = g
	if nota >= 10 then
		local filo = Instance.new("Frame"); filo.Name = "Filo"; filo.Size = UDim2.fromScale(0.94, 0.965); filo.Position = UDim2.fromScale(0.03, 0.0175); filo.BackgroundColor3 = Grados.ORO; filo.BorderSizePixel = 0; filo.Parent = marco
		local dentro = Instance.new("Frame"); dentro.Name = "Dentro"; dentro.Size = UDim2.new(1, -6, 1, -6); dentro.Position = UDim2.new(0, 3, 0, 3); dentro.BackgroundColor3 = Grados.color(nota); dentro.BorderSizePixel = 0; dentro.Parent = filo
	end
	local t = Instance.new("TextLabel"); t.Name = "Nota"; t.Size = UDim2.fromScale(0.86, 0.17); t.Position = UDim2.fromScale(0.07, 0.03); t.BackgroundTransparency = 1; t.ZIndex = 3
	t.TextColor3 = Color3.new(1, 1, 1); t.TextScaled = true; t.Font = Enum.Font.FredokaOne; t.Text = (nota >= 10 and "★ " or "") .. nota .. " / 10"; t.Parent = marco
	local img = Instance.new("ImageLabel"); img.Name = "Carta"; img.Size = UDim2.fromScale(0.86, 0.76); img.Position = UDim2.fromScale(0.07, 0.205); img.BackgroundTransparency = 1; img.ZIndex = 3
	if a then img.Image = Arte.hojas[a[1]]; img.ImageRectOffset = Vector2.new(a[2], a[3]); img.ImageRectSize = Vector2.new(Arte.ancho, Arte.alto) end
	img.Parent = marco
	return g
end
Tienda.capsulaEnPieza = capsulaEnPieza

-- Paquete de gradeo: una caja envuelta junto a la plataforma de entregas mientras haya cartas sin ver
function Tienda:pintarPaquete()
	local p = self.perfil
	local viejo = self.modelo:FindFirstChild("PaqueteGradeo")
	local n = #(p.paquete or {})
	if n == 0 then if viejo then viejo:Destroy() end return end
	if viejo then viejo:Destroy() end
	local pos = self.zona + Vector3.new(6.6, 1.5, 0)
	local caja = parte({ Name = "PaqueteGradeo", Size = Vector3.new(2.2, 1.6, 2.2), Position = pos, Color = Color3.fromRGB(108, 60, 224), Material = Enum.Material.SmoothPlastic }, self.modelo)
	parte({ Name = "Liston1", Size = Vector3.new(2.25, 1.65, 0.35), Position = pos, Color = Color3.fromRGB(255, 210, 61), CanCollide = false }, caja)
	parte({ Name = "Liston2", Size = Vector3.new(0.35, 1.65, 2.25), Position = pos, Color = Color3.fromRGB(255, 210, 61), CanCollide = false }, caja)
	local b = Instance.new("BillboardGui"); b.Size = UDim2.new(0, 200, 0, 40); b.StudsOffset = Vector3.new(0, 2.2, 0); b.AlwaysOnTop = true; b.MaxDistance = 80; b.Parent = caja
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundColor3 = Color3.fromRGB(108, 60, 224); t.TextColor3 = Color3.new(1, 1, 1); t.Font = Enum.Font.FredokaOne; t.TextScaled = true
	t.Text = "📦 Gradeo ×" .. n .. " · ¡ábrelo!"; t.Parent = b
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = t
	local pr = Instance.new("ProximityPrompt"); pr.Style = Enum.ProximityPromptStyle.Custom; pr.ActionText = "Abrir paquete"; pr.ObjectText = "Paquete de gradeo"
	pr.HoldDuration = 0; pr.MaxActivationDistance = 10; pr.RequiresLineOfSight = false; pr.Parent = caja
	pr.Triggered:Connect(function(quien) if quien == self.jugador and self.alAbrirPaquete then self.alAbrirPaquete() end end)
	local luz = Instance.new("PointLight"); luz.Color = Color3.fromRGB(255, 210, 61); luz.Range = 10; luz.Brightness = 2; luz.Parent = caja
	local ch = Instance.new("Sparkles"); ch.SparkleColor = Color3.fromRGB(255, 230, 120); ch.Parent = caja
end

-- Mesa de sueltas y vitrina de gradeadas
function Tienda:pintarExhibicion()
	local p = self.perfil
	Coleccion.asegurar(p)
	self.cartasMesa:ClearAllChildren()
	for i, m in ipairs(p.mesa) do
		local col, fil = (i - 1) % 4, math.floor((i - 1) / 4)
		local c = parte({ Name = "Suelta", Size = Vector3.new(1.3, 0.05, 1.8), Position = self.mesaPos + Vector3.new(-3.3 + col * 2.2, 3.53, -1.55 + fil * 2.5), CanCollide = false, Transparency = 1 }, self.cartasMesa)
		cartaEnPieza(c, m.clave, Enum.NormalId.Top)
		-- etiqueta de precio plana sobre la mesa, abajo de la carta (antes flotaba y se encimaban)
		local tag = parte({ Name = "Precio", Size = Vector3.new(1.3, 0.05, 0.45), Position = c.Position + Vector3.new(0, 0.01, 1.15), CanCollide = false, Color = Color3.fromRGB(255, 210, 61) }, self.cartasMesa)
		cartel(tag, "$" .. Coleccion.fmt(m.precio), Enum.NormalId.Top).TextColor3 = Color3.fromRGB(27, 21, 56)
	end
	self.cartasVitrina:ClearAllChildren()
	for i, g in ipairs(p.vitrina) do
		if type(g) == "table" then
			local c = parte({ Name = "Gradeada", Size = Vector3.new(0.16, 2.5, 1.45), Position = self.vitrinaPos + Vector3.new(-0.3, 5.35, -4 + (i - 1) * 1.6), CanCollide = false }, self.cartasVitrina)
			capsulaEnPieza(c, g.clave, g.nota, Enum.NormalId.Left)
		end
	end
end

-- ===== Decoración (web: DECOR) =====
-- REGLA (30 dic): ningún adorno, ni de compra ni de temporada, va enfrente de algo que se presume (colección, vitrina,
-- estantes, mesa de sueltas, pósters). El simulador lo revisa con todos los adornos puestos. Lo de temporada (árbol,
-- San Valentín…) va siempre en Ciudad.SITIO_TEMPORADA.
local SITIOS = { -- dónde va cada adorno en el local (relativo al origen del lote)
	tapete = function(o, m) parte({ Name = "Tapete", Size = Vector3.new(9, 0.1, 4), Position = o + Vector3.new(0, 1.05, 14.5), Color = Color3.fromRGB(200, 50, 60), Material = Enum.Material.Fabric, CanCollide = false }, m) end,
	plantas = function(o, m)
		for _, x in ipairs({ -7.6, 7.6 }) do
			parte({ Name = "Maceta", Size = Vector3.new(2, 2, 2), Position = o + Vector3.new(x, 2, 16.2), Color = Color3.fromRGB(190, 100, 60) }, m)
			local hoja = parte({ Name = "Planta", Size = Vector3.new(3, 3, 3), Position = o + Vector3.new(x, 4.3, 16.2), Color = Color3.fromRGB(60, 170, 80), Material = Enum.Material.Grass, CanCollide = false }, m)
			hoja.Shape = Enum.PartType.Ball
		end
	end,
	bocina = function(o, m)
		local b = parte({ Name = "Bocina", Size = Vector3.new(1.6, 2.6, 1.4), Position = o + Vector3.new(22.6, 10.6, 14), Color = Color3.fromRGB(40, 40, 50) }, m)
		cartel(b, "🔊", Enum.NormalId.Left)
	end,
	banca = function(o, m)
		parte({ Name = "Banca", Size = Vector3.new(1.8, 0.4, 7), Position = o + Vector3.new(7.6, 2.4, 1), Color = Color3.fromRGB(160, 110, 70), Material = Enum.Material.Wood }, m)
		parte({ Name = "PataBanca", Size = Vector3.new(1.6, 1.4, 0.4), Position = o + Vector3.new(7.6, 1.7, -2), Color = Color3.fromRGB(90, 60, 40) }, m)
		parte({ Name = "PataBanca", Size = Vector3.new(1.6, 1.4, 0.4), Position = o + Vector3.new(7.6, 1.7, 4), Color = Color3.fromRGB(90, 60, 40) }, m)
	end,
	neon = function(o, m)
		local p0 = o + Vector3.new(15, 8.5, 17.5)
		local n = parte({ Name = "Neon", Size = Vector3.new(9, 2, 0.2), CFrame = CFrame.lookAt(p0, p0 + Vector3.new(0, 0, 1)), Color = Color3.fromRGB(255, 80, 200), Material = Enum.Material.Neon, Transparency = 0.2, CanCollide = false }, m)
		cartel(n, "✦ CARTAS ✦").TextColor3 = Color3.new(1, 1, 1)
	end,
	figura = function(o, m)
		local p0 = o + Vector3.new(20, 5.2, 15)
		local f = parte({ Name = "Figura", Size = Vector3.new(5, 7.2, 0.3), CFrame = CFrame.lookAt(p0, p0 + Vector3.new(-0.6, 0, -1)), Color = Color3.new(1, 1, 1) }, m)
		cartaEnPieza(f, "206", Enum.NormalId.Front)
		parte({ Name = "BaseFigura", Size = Vector3.new(4, 0.6, 2), Position = o + Vector3.new(20, 1.3, 15), Color = Color3.fromRGB(46, 30, 96) }, m)
	end,
	arcade = function(o, m)
		local a = parte({ Name = "Arcade", Size = Vector3.new(3, 6, 2.6), Position = o + Vector3.new(-21.5, 4, 16), Color = Color3.fromRGB(70, 45, 140) }, m)
		local p0 = o + Vector3.new(-21.5, 5, 14.6)
		local pant = parte({ Name = "PantallaArcade", Size = Vector3.new(2.4, 1.8, 0.1), CFrame = CFrame.lookAt(p0, p0 + Vector3.new(0, 0, -1)), Color = Color3.fromRGB(61, 220, 151), Material = Enum.Material.Neon, CanCollide = false }, m)
		cartel(pant, "🕹️").TextColor3 = Color3.new(1, 1, 1)
	end,
	poster_set = function(o, m)
		local p0 = o + Vector3.new(23.3, 7, 10); local q = parte({ Name = "Poster", Size = Vector3.new(4, 5.6, 0.15), CFrame = CFrame.lookAt(p0, p0 + Vector3.new(-1, 0, 0)), Color = Color3.new(1, 1, 1) }, m)
		cartaEnPieza(q, "1", Enum.NormalId.Front)
	end,
	poster_despertar = function(o, m)
		local p0 = o + Vector3.new(23.3, 7, 4.5); local q = parte({ Name = "Poster", Size = Vector3.new(4, 5.6, 0.15), CFrame = CFrame.lookAt(p0, p0 + Vector3.new(-1, 0, 0)), Color = Color3.new(1, 1, 1) }, m)
		cartaEnPieza(q, "180", Enum.NormalId.Front)
	end,
	poster_premium = function(o, m)
		local p0 = o + Vector3.new(23.3, 7, -16); local q = parte({ Name = "Poster", Size = Vector3.new(4, 5.6, 0.15), CFrame = CFrame.lookAt(p0, p0 + Vector3.new(-1, 0, 0)), Color = Color3.new(1, 1, 1) }, m)
		cartaEnPieza(q, "200", Enum.NormalId.Front)
	end,
}
function Tienda:pintarDecor()
	local f = self.modelo:FindFirstChild("Decoracion")
	if f then f:Destroy() end
	f = Instance.new("Folder"); f.Name = "Decoracion"; f.Parent = self.modelo
	for _, id in ipairs(self.perfil.decor or {}) do if SITIOS[id] then pcall(SITIOS[id], self.o, f) end end
end
function Tienda:comprarDecor(id)
	local p = self.perfil
	local d = Progreso.DECOR_ID[id]
	if not d then return false, "No existe" end
	if table.find(p.decor, id) then return false, "Ya lo tienes" end
	if p.nivel < d.nivel then return false, "Se desbloquea en el nivel " .. d.nivel end
	if p.dinero < d.costo then return false, "No te alcanza: cuesta $" .. d.costo end
	p.dinero = r2(p.dinero - d.costo); self.hoy.gastos = r2((self.hoy.gastos or 0) + d.costo)
	table.insert(p.decor, id)
	self:pintarDecor()
	self.avisar("🛠️ ¡Pusiste " .. d.nombre .. "! Tu tienda atrae más clientes")
	return true
end

-- ===== Empleados (web: Toño; más empleados como en My Trading Card Shop) =====
-- Surtidores: caminan a la plataforma de entregas, cargan una caja, la llevan al estante y acomodan sobre por sobre.
-- Cajera: cobra en la caja con el cambio exacto. Promotora: más clientes y más paciencia (se aplica en abrir/nuevoCliente).
local PUERTA_DENTRO, PUERTA_FUERA = Vector3.new(0, 3, 12), Vector3.new(0, 3, 23)
function Tienda:pintarEmpleados()
	local p = self.perfil
	self.emp = self.emp or {}
	for id, e in pairs(self.emp) do
		if not p.empleados[id] then
			if e.npc then e.npc:Destroy() end
			if e.caja then e.caja.lleva = nil end
			self.emp[id] = nil
			self:pintarCajas()
		end
	end
	for _, def in ipairs(Progreso.EMPLEADOS) do
		if p.empleados[def.id] and not self.emp[def.id] then
			local e = { def = def }
			self.emp[def.id] = e
			local inicio = def.rol == "cajera" and (self:puestoCaja(def)) or (def.rol == "promotora" and Vector3.new(-4, 3, 27) or (def.rol == "sueltas" and Vector3.new(10, 3, -14) or Vector3.new(4, 3, -12)))
			local npc, hum = Personas.empleado(self.o + inicio, def.genero, def.id)
			if npc then
				npc.Name = def.nombre; npc.Parent = self.modelo; e.npc = npc; e.hum = hum
				local cab = npc:FindFirstChild("Head")
				if cab then
					local b = Instance.new("BillboardGui"); b.Size = UDim2.new(0, 140, 0, 26); b.StudsOffset = Vector3.new(0, 2.2, 0); b.Parent = cab
					local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Font = Enum.Font.FredokaOne; t.TextScaled = true
					t.Text = (def.genero == "mujer" and "👩 " or "👨 ") .. def.nombre; t.TextColor3 = Color3.new(1, 1, 1); t.TextStrokeTransparency = 0.3; t.Parent = b
				end
				if def.rol == "surtidor" then task.spawn(function() self:cicloSurtidor(e) end) end
				if def.rol == "cajera" then task.spawn(function() self:cicloCajera(e) end) end
				if def.rol == "promotora" then task.spawn(function() self:cicloPromotora(e) end) end
				if def.rol == "sueltas" and self.cicloSueltas then task.spawn(function() self:cicloSueltas(e) end) end
			end
		end
	end
end
Tienda.pintarEmpleado = Tienda.pintarEmpleados

function Tienda:contratar(id, si)
	local p = self.perfil
	local def = Progreso.EMPLEADO[id]
	if not def then return false, "Ese empleado no existe" end
	if si then
		if p.empleados[id] then return false, def.nombre .. " ya trabaja contigo" end
		if p.nivel < def.nivel then return false, "Desbloqueas a " .. def.nombre .. " en el nivel " .. def.nivel end
		p.sueldos = p.sueldos or {}
		if p.sueldos[id] ~= p.tienda.dia then
			if p.dinero < def.sueldo then return false, "No te alcanza para el sueldo de hoy ($" .. def.sueldo .. ")" end
			p.dinero = r2(p.dinero - def.sueldo); p.sueldos[id] = p.tienda.dia; self.hoy.gastos = r2((self.hoy.gastos or 0) + def.sueldo)
		end
		p.empleados[id] = true
		self.avisar((def.genero == "mujer" and "👩 " or "👨 ") .. def.nombre .. " empieza a trabajar. " .. def.txt)
	else
		p.empleados[id] = nil
		self.avisar(def.nombre .. " dejó la tienda. El sueldo de hoy ya estaba pagado.")
	end
	self:pintarEmpleados()
	return true
end

-- Camina por la puerta cuando hay que cruzar la fachada (la plataforma de entregas está afuera)
function Tienda:irA(e, destino)
	local raiz = e.npc and e.npc:FindFirstChild("HumanoidRootPart")
	if not raiz then return end
	local adentro = raiz.Position.Z < self.o.Z + 18
	local vaAdentro = destino.Z < self.o.Z + 18
	if adentro ~= vaAdentro then
		self:caminar(e.hum, self.o + (adentro and PUERTA_DENTRO or PUERTA_FUERA), 8)
		self:caminar(e.hum, self.o + (adentro and PUERTA_FUERA or PUERTA_DENTRO), 6)
	end
	self:caminar(e.hum, destino, 10)
end

function Tienda:cicloSurtidor(e)
	local p = self.perfil
	while self.modelo.Parent and self.emp and self.emp[e.def.id] == e and e.npc and e.npc.Parent do
		-- buscar una caja con sobres que quepan en algún estante
		local caja, est
		for _, c in ipairs(p.tienda.cajas) do
			if not c.mano and not c.manoA and not c.lleva and c.n > 0 then
				for i, st in ipairs(p.tienda.estantes) do
					if st.n < CAP_ESTANTE and (not st.tipo or st.n == 0 or st.tipo == c.tipo) then caja, est = c, i; break end
				end
				if caja then break end
			end
		end
		if not caja then
			task.wait(2)
			if math.random() < 0.3 then e.hum:MoveTo(self.o + Vector3.new(math.random(-8, 8), 3, math.random(-12, 4))) end
		else
			caja.lleva = e.def.id; e.caja = caja
			self:pintarCajas()
			self:irA(e, self.zona + Vector3.new(0, 2.5, -3.2))
			if not (e.npc and e.npc.Parent) then break end
			Personas.cargarCaja(e.npc, colorHex(defSobre(caja.tipo).color))
			self:irA(e, self.estantes[est].frente)
			-- acomodar sobre por sobre
			local st = p.tienda.estantes[est]
			while caja.n > 0 and st.n < CAP_ESTANTE and (not st.tipo or st.n == 0 or st.tipo == caja.tipo) and e.npc and e.npc.Parent do
				task.wait(0.9 / (e.def.velocidad or 1))
				st.tipo = caja.tipo; st.n += 1; caja.n -= 1
				self:pintarEstantes(); self:emitir()
			end
			Personas.soltarCaja(e.npc)
			if caja.n <= 0 then
				local i = table.find(p.tienda.cajas, caja)
				if i then table.remove(p.tienda.cajas, i) end
				Progreso.sumar(p, "cajasTiradas", 1, self.avisar)
			else
				caja.lleva = nil
			end
			e.caja = nil
			self:pintarCajas(); self:emitir()
		end
	end
end

-- Lugar de cada cajero detrás del mostrador (si hay dos, uno junto al otro)
function Tienda:puestoCaja(def)
	return def and def.id == "gabo" and Vector3.new(16.6, 3, 11) or Vector3.new(16.6, 3, 8)
end

-- Cajeros: Lupita tarda ~2 s por cliente, Gabo (velocidad 3) ~0.7 s. Si están los dos se turnan:
-- el que toma al cliente lo aparta (c.cajero) para que el otro no lo cobre doble.
function Tienda:cicloCajera(e)
	local vel = e.def.velocidad or 1
	local puesto = self:puestoCaja(e.def)
	while self.modelo.Parent and self.emp and self.emp[e.def.id] == e and e.npc and e.npc.Parent do
		task.wait(0.6 / vel)
		local raiz = e.npc:FindFirstChild("HumanoidRootPart")
		if raiz and (raiz.Position - (self.o + puesto)).Magnitude > 2 then e.hum:MoveTo(self.o + puesto) end
		local c = self.fila[1]
		-- cobra si el cliente ya llegó a la caja, nadie lo está cobrando y ningún otro cajero lo apartó
		if c and not c.enCobro and not c.cajero and c.hum and c.hum.Parent and c.npc.PrimaryPart and ((c.npc.PrimaryPart.Position - self.filaPos[1]) * Vector3.new(1, 0, 1)).Magnitude < 3 then
			c.cajero = e.def.id
			task.wait(1.4 / vel)
			if self.fila[1] == c and not c.enCobro then
				local tk = self:iniciarCobro()
				c.enCobro = false
				if tk then
					globo(e.npc:FindFirstChild("Head") or e.npc.PrimaryPart, tk.metodo == "tarjeta" and "Pase su tarjeta 💳" or "Su cambio, gracias 😊", 2)
					self:terminarCobro(tk.id, tk.metodo == "tarjeta" and tk.total or tk.cambio)
				end
			end
			if c.cajero == e.def.id then c.cajero = nil end
		end
	end
end

function Tienda:cicloPromotora(e)
	local frases = { "¡Pásele, hay sobres nuevos! 🎴", "¡Cartas a buen precio! ✨", "¡Entren a ver la vitrina! 🏅", "¡Aquí está la mejor tienda de la calle! 🏪" }
	while self.modelo.Parent and self.emp and self.emp[e.def.id] == e and e.npc and e.npc.Parent do
		e.hum:MoveTo(self.o + Vector3.new(math.random(-10, 10), 3, 27 + math.random(-1, 2)))
		task.wait(5)
		if self.abierta and math.random() < 0.6 then globo(e.npc:FindFirstChild("Head") or e.npc.PrimaryPart, frases[math.random(1, #frases)], 3) end
	end
end

-- ===== Exclusivo del día (web: EXCLUSIVOS) =====
function Tienda:comprarExclusivo()
	local p = self.perfil
	local e = Progreso.exclusivoHoy(p)
	if e.comprado then return false, "Ya compraste el exclusivo de hoy. Mañana hay otro." end
	if p.dinero < e.costo then return false, "No te alcanza" end
	if self:espacioCajas() < e.cajas then return false, "La plataforma de entregas está llena" end
	p.dinero = r2(p.dinero - e.costo); self.hoy.gastos = r2((self.hoy.gastos or 0) + e.costo)
	p.exclusivoDia = p.tienda.dia
	self.enCamino += e.cajas
	for _ = 1, e.cajas do table.insert(p.tienda.pendientes, e.tipo) end
	self.avisar(string.format("⭐ ¡Exclusivo comprado! Ahorraste $%s", Coleccion.fmt(r2(e.normal - e.costo))))
	task.delay((p.nivel or 1) >= 2 and 3 or 6, function() self:llegaRepartidor(e.tipo, e.cajas, e.n) end)
	return true
end

-- ===== Mercancía =====
-- Pedir cajas (web: orderBox). Llegan en camioneta a la plataforma de entregas de afuera.
function Tienda:espacioCajas()
	return math.max(0, MAX_CAJAS - #self.perfil.tienda.cajas - self.enCamino)
end

function Tienda:pedirCaja(tipo, cantidad)
	local p = self.perfil
	local d = defSobre(tipo)
	if not d then return false, "Sobre inválido" end
	cantidad = tonumber(cantidad) or 1
	if cantidad ~= cantidad or cantidad == math.huge or cantidad == -math.huge then cantidad = 1 end -- 7.15: NaN = compras gratis
	cantidad = math.clamp(math.floor(cantidad), 1, MAX_CAJAS)
	local ok, motivo = disponible(p, tipo)
	if not ok then return false, d.corto .. ": " .. motivo end
	local libre = self:espacioCajas()
	if libre <= 0 then return false, "La plataforma de entregas está llena" end
	if cantidad > libre then return false, string.format("Solo caben %d caja%s más en la plataforma", libre, libre == 1 and "" or "s") end
	local costo = r2(d.costo * CAJA_SOBRES * cantidad * self:factorMayoreo(tipo)) -- habilidad «Mayoreo» (7.12)
	if p.dinero < costo then return false, "No te alcanza: cuesta $" .. Coleccion.fmt(costo) end
	p.dinero = r2(p.dinero - costo)
	self.hoy.gastos = r2((self.hoy.gastos or 0) + costo)
	self.enCamino += cantidad
	for _ = 1, cantidad do table.insert(p.tienda.pendientes, tipo) end
	local espera = (p.nivel or 1) >= 2 and 3 or 6 -- web: deliveryDelay
	self.avisar(string.format("🚚 Pedido en camino: %d caja%s de %s", cantidad, cantidad == 1 and "" or "s", d.corto))
	local porCaja = self:sobresPorCaja(tipo) -- habilidad «Cajas extra» (7.12)
	task.delay(espera, function() self:llegaRepartidor(tipo, cantidad, porCaja) end)
	return true
end

-- Camioneta de reparto: el pivote queda a nivel de la calle (antes quedaba en el centro de la carrocería y se hundía)
local function camioneta(padre, cf)
	return Ciudad.vehiculo(padre, cf, Color3.fromRGB(245, 245, 250), "camioneta")
end

function Tienda:llegaRepartidor(tipo, cantidad, porCaja)
	cantidad = cantidad or 1
	if not self.modelo.Parent then return end
	local function entregarUna()
		local pend = self.perfil.tienda.pendientes
		local i = table.find(pend, tipo); if i then table.remove(pend, i) end
		self.enCamino = math.max(0, self.enCamino - 1)
		table.insert(self.perfil.tienda.cajas, { tipo = tipo, n = porCaja or CAJA_SOBRES })
		self:cambioCajas()
	end
	-- La camioneta llega por la calle y se estaciona frente a la plataforma
	local destino = CFrame.new(self.o + Vector3.new(-14, 0.4, 36.4))
	local van = camioneta(self.modelo, CFrame.new(self.o + Vector3.new(-60, 0.4, 36.4)))
	local cfv = Instance.new("CFrameValue"); cfv.Value = van:GetPivot()
	cfv.Changed:Connect(function(v) if van.Parent then van:PivotTo(v) end end)
	TweenService:Create(cfv, TweenInfo.new(2.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = destino }):Play()
	task.spawn(function()
		task.wait(2.5)
		local npc, hum = Personas.repartidor(self.o + Vector3.new(-14, 3, 33), colorHex(defSobre(tipo).color):Lerp(Color3.fromRGB(196, 150, 95), 0.6))
		if npc then
			npc.Parent = self.modelo
			self:caminar(hum, self.zona + Vector3.new(0, 3, 3.6), 6)
			local enBrazos = npc:FindFirstChild("CajaEnBrazos"); if enBrazos then enBrazos:Destroy() end
			globo(npc:FindFirstChild("Head"), "¡Paquete! 📦", 2.5)
		end
		for k = 1, cantidad do entregarUna(); if k < cantidad then task.wait(0.35) end end
		self.avisar(string.format("📦 ¡Llegó%s tu%s caja%s! Está%s en la plataforma de ENTREGA, afuera", cantidad > 1 and "ron" or "", cantidad > 1 and "s" or "", cantidad > 1 and "s" or "", cantidad > 1 and "n" or ""))
		task.wait(1)
		if npc then self:caminar(hum, self.o + Vector3.new(-14, 3, 33), 6); npc:Destroy() end
		TweenService:Create(cfv, TweenInfo.new(2.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = CFrame.new(self.o + Vector3.new(40, 0.4, 36.4)) }):Play()
		task.wait(2.3)
		van:Destroy(); cfv:Destroy()
	end)
end

function Tienda:cargarCaja(c, quien)
	quien = quien or self.jugador
	if self:mano(quien) then self:avisarA(quien, "Ya llevas una caja: acomódala o déjala en la plataforma de entregas"); return end
	if not table.find(self.perfil.tienda.cajas, c) or c.mano or c.manoA or c.lleva then return end
	if quien == self.jugador then c.mano = true else c.manoA = true end
	self:avisarA(quien, string.format("📦 Llevas %d sobres %s: ve a un estante y mantén presionado para acomodar", c.n, defSobre(c.tipo).corto))
	self:cambioCajas()
end

function Tienda:dejarCaja(quien)
	local m = self:mano(quien)
	if not m then return end
	m.mano = nil; m.manoA = nil
	self:cambioCajas()
end

function Tienda:tirarCaja(quien)
	local m = self:mano(quien)
	if not m then return end
	if m.n > 0 then self:avisarA(quien, string.format("Aún tiene %d sobres: acomódalos o déjala en la plataforma de entregas", m.n)); return end
	table.remove(self.perfil.tienda.cajas, table.find(self.perfil.tienda.cajas, m))
	self:avisarA(quien, "♻️ Caja reciclada")
	if quien and quien ~= self.jugador then self:premioAyudante(quien, 5) end
	self:sumar("cajasTiradas", 1)
	self:cambioCajas()
end

-- Acomodar un sobre en el estante i (web: restock). Devuelve si se puede seguir.
function Tienda:acomodar(i, primero, quien)
	local p = self.perfil
	local st = p.tienda.estantes[i]
	local m = self:mano(quien)
	if not m or m.n <= 0 then
		if primero then
			if st.tipo and st.n > 0 then self:avisarA(quien, string.format("Estante %d: %d sobres %s a $%s", i, st.n, defSobre(st.tipo).corto, Coleccion.fmt(p.precios[st.tipo])))
			else self:avisarA(quien, "Estante vacío: carga una caja de la plataforma de ENTREGA, afuera 📦") end
		end
		return false
	end
	if st.tipo and st.tipo ~= m.tipo and st.n > 0 then if primero then self:avisarA(quien, "Ese estante tiene otro producto") end return false end
	if st.n >= CAP_ESTANTE then if primero then self:avisarA(quien, "Estante lleno") end return false end
	st.tipo = m.tipo; st.n += 1; m.n -= 1
	self:pintarEstantes()
	if m.n <= 0 then
		m.n = 0
		self:avisarA(quien, "📦 Caja vacía: tírala en el contenedor verde ♻️")
		self:pintarMano(); self:emitir()
		return false
	end
	self:pintarMano(); self:emitir()
	return st.n < CAP_ESTANTE
end

-- Precio de venta de cada sobre: ±$0.50 (web: S.prices)
function Tienda:cambiarPrecio(tipo, delta)
	local p = self.perfil
	if not defSobre(tipo) or (delta ~= 0.5 and delta ~= -0.5) then return false end
	p.precios[tipo] = math.clamp(r2(p.precios[tipo] + delta), 0.5, 999)
	self:pintarEstantes(); self:emitir()
	return true
end

-- ===== Clientes =====
-- 0 = local, 1 = Sala de juego, 2 = Zona de coleccionistas (las puertas están en x = 18, una tras otra)
local Z_PUERTAS = { SALA_Z0, SALA_Z1 }
function Tienda:cuarto(pos)
	local z = pos.Z - self.o.Z
	if z < SALA_Z1 then return 2 elseif z < SALA_Z0 then return 1 end
	return 0
end
function Tienda:caminar(hum, destino, limite)
	-- si hay que pasar de un cuarto a otro, va por las puertas del fondo, una por una
	local raiz = hum.Parent and hum.Parent:FindFirstChild("HumanoidRootPart")
	if raiz and self.perfil.ampliado then
		local desde, hasta = self:cuarto(raiz.Position), self:cuarto(destino)
		while desde ~= hasta and hum.Parent do
			local paso = hasta > desde and 1 or -1
			local zp = Z_PUERTAS[paso == 1 and desde + 1 or desde]
			self:caminarDirecto(hum, self.o + Vector3.new(PUERTA_SALA_X, 3, zp + 4 * paso), 10)
			self:caminarDirecto(hum, self.o + Vector3.new(PUERTA_SALA_X, 3, zp - 4 * paso), 6)
			desde += paso
		end
	end
	self:caminarDirecto(hum, destino, limite)
end
function Tienda:caminarDirecto(hum, destino, limite)
	hum:MoveTo(destino)
	local hecho = false
	local c = hum.MoveToFinished:Connect(function() hecho = true end)
	local t0 = os.clock()
	while not hecho and os.clock() - t0 < (limite or 8) and hum.Parent do task.wait(0.1) end
	c:Disconnect()
end

function Tienda:acomodarFila()
	for i, c in ipairs(self.fila) do
		if c.hum.Parent then
			local raiz = c.npc and c.npc:FindFirstChild("HumanoidRootPart")
			local destino = self.filaPos[math.min(i, #self.filaPos)]
			if raiz and self:cuarto(raiz.Position) > 0 then task.spawn(function() self:caminar(c.hum, destino, 15) end) else c.hum:MoveTo(destino) end
		end
	end
	self.pCobrar.Enabled = #self.fila > 0
	if #self.fila > 0 then self.pCobrar.ObjectText = string.format("Caja · %d en fila", #self.fila) end
end

-- A qué estante va (web: goToShelf): uno con sobres; en temporada, 45 % prefiere el de temporada
function Tienda:elegirEstante()
	local est = self.perfil.tienda.estantes
	local conStock, todos = {}, {}
	for i, e in ipairs(est) do table.insert(todos, i); if e.n > 0 then table.insert(conStock, i) end end
	local pool = #conStock > 0 and conStock or todos
	local temp = temporadaHoy()
	local nav = {}
	if temp then for _, i in ipairs(pool) do if est[i].tipo == temp then table.insert(nav, i) end end end
	if #nav > 0 and math.random() < 0.45 then return nav[math.random(1, #nav)] end
	return pool[math.random(1, #pool)]
end

-- Decide en el estante (web: decideAtShelf). Devuelve las líneas del ticket o nil y la frase de salida.
function Tienda:decidirEnEstante(i, nino, regular)
	local p = self.perfil
	local st = p.tienda.estantes[i]
	if not st.tipo or st.n <= 0 then
		self.hoy.sinStock += 1; self:resena("sinStock")
		local quiere = st.tipo
		if not quiere then
			local disp = {}
			for _, k in ipairs(TIPOS) do if disponible(p, k) then table.insert(disp, k) end end
			quiere = disp[math.random(1, math.max(1, #disp))] or "origen"
		end
		local nom = defSobre(quiere).corto
		self.avisar(string.format("😞 Un cliente buscaba sobres %s y no había. ¡Surte ese estante!", nom))
		return nil, math.random() < 0.75 and frase("sinProducto", nom) or frase("vacio")
	end
	local precio = p.precios[st.tipo]
	-- habilidad «Fans» y clientes regulares: aguantan precios un poco más altos (7.12)
	local ratio = precio / p.mercado[st.tipo] - 0.1 * Progreso.nivelMejora(p, st.tipo, "fans") - (regular and 0.15 or 0)
	local prob = ratio <= 1 and 1 or ratio <= 1.25 and 0.75 or ratio <= 1.5 and 0.35 or 0.05
	if math.random() > prob then
		self.hoy.caros += 1; self:resena("caro")
		return nil, frase("caro", Coleccion.fmt(precio))
	end
	self.ultimoBarato = ratio < 0.9
	local n = 1 + math.floor(math.random() * 3) + (ratio < 0.9 and 1 or 0) + (regular and 1 or 0)
	n = math.min(n, st.n)
	st.n -= n
	local tipo = st.tipo
	if st.n == 0 then self.avisar(string.format("⚠️ ¡Se vació un estante de %s! Súrtelo con una caja de la plataforma de entregas", defSobre(tipo).corto)) end
	self:pintarEstantes()
	local lineas = {}
	for _ = 1, n do table.insert(lineas, { nombre = "Sobre " .. defSobre(tipo).corto, precio = precio, tipo = tipo }) end
	local nom = defSobre(tipo).corto
	local dicho
	if st.n > 0 and st.n <= 3 and math.random() < 0.6 then dicho = frase("poco", nom)
	elseif nino then dicho = frase("nino")
	elseif ratio < 0.9 then dicho = frase("barato", n)
	else dicho = frase("compra") end
	return lineas, dicho, i
end

function Tienda:nuevoCliente()
	if not self.abierta or self.clientes >= math.min(10, 3 + (self.perfil.nivel or 1)) then return end -- web: maxClientes
	local p = self.perfil
	Coleccion.asegurar(p)
	-- Tipo de cliente, como en la web (spawnCustomer): coleccionista, de sueltas o normal (sobres)
	local r = math.random()
	local coleccionista = #p.vitrina > 0 and r < ((p.nivel or 1) >= 8 and 0.28 or 0.2)
	local sueltas = not coleccionista and #p.mesa > 0 and r < 0.45
	local nino = not coleccionista and not sueltas and math.random() < 0.2
	local regular = (not coleccionista and not sueltas and not nino) and self:elegirRegular() or nil -- cliente regular (7.12)
	local npc, hum = Personas.cliente(self.puerta + Vector3.new(math.random(-4, 4), 0, 6), nino)
	if not npc then if regular then self:visitaRegular(regular, false) end return end
	npc.Parent = self.modelo -- 7.15: los clientes viven dentro de la tienda (si sale el dueño, se van con ella)
	self.clientes += 1
	local cabeza = npc:FindFirstChild("Head") or npc.PrimaryPart
	if regular then self:etiquetaRegular(npc, regular) end
	local pagoRegular = false
	local function irse(texto)
		if regular then self:visitaRegular(regular, pagoRegular); regular = nil end
		if texto then globo(cabeza, texto, 3) end
		self:caminar(hum, self.centro, 8)
		self:caminar(hum, self.puerta + Vector3.new(math.random(-3, 3), 0, 10), 10)
		npc:Destroy(); self.clientes -= 1
		if self.vivos then for k in pairs(self.vivos) do if k.npc == npc then self.vivos[k] = nil end end end
	end
	task.spawn(function()
		self:caminar(hum, self.puerta, 8)
		self:caminar(hum, self.centro + Vector3.new(math.random(-2, 2), 0, math.random(-1, 1)), 8)
		local c = { npc = npc, hum = hum, cobrado = false, lineas = {}, compra = nil }
		-- 7.15: se lleva la cuenta de los clientes vivos para devolver lo que traen en la mano si el dueño sale
		self.vivos = self.vivos or {}
		self.vivos[c] = true
		if coleccionista then
			globo(cabeza, frase("coleccionistaMira"), 2.5)
			self:caminar(hum, self.puntoVitrina and self:puntoVitrina() or (self.vitrinaPos + Vector3.new(-4, 3, 0)), 22)
			task.wait(1.2)
			local compra, motivo = Coleccion.compraColeccionista(p)
			self:pintarExhibicion()
			if not compra then return irse(motivo == "vacia" and "Vitrina vacía…" or frase("coleccionistaNo")) end
			c.compra = compra
			globo(cabeza, frase("coleccionistaCompra", compra.g.nota), 3)
		elseif sueltas then
			self:caminar(hum, self.puntoMesa and self:puntoMesa() or (self.mesaPos + Vector3.new(0, 3, -4)), 22)
			task.wait(1.2)
			local compra = Coleccion.compraSueltas(p)
			self:pintarExhibicion()
			if not compra then return irse(frase("sueltasNo")) end
			c.compra = compra
			globo(cabeza, frase("sueltasCompra"), 2.5)
		else
			local i = regular and self:estanteFavorito(regular) or self:elegirEstante()
			self:caminar(hum, self.estantes[i].frente + Vector3.new(math.random(-2, 2) * 0.5, 0, 0), i > 4 and 18 or 10)
			task.wait(1 + math.random())
			if not self.abierta then return irse(frase("vacio")) end
			local lineas, dicho, est = self:decidirEnEstante(i, nino, regular)
			if not lineas then return irse(dicho) end
			c.lineas = lineas; c.estante = est; c.barato = self.ultimoBarato
			globo(cabeza, dicho, 2.5)
			self:emitir()
			self:caminar(hum, self.centro, 6)
		end
		self:antojos(c, nino) -- botanas, refrescos, micas… (7.12)
		table.insert(self.fila, c)
		c.tFila = os.clock()
		self:acomodarFila()
		self:emitir()
		local t0 = os.clock()
		while not c.cobrado and npc.Parent and not c.sale do
			if c.enCobro then t0 = os.clock() end -- mientras le cobras, no se desespera
			if os.clock() - t0 >= PACIENCIA + Progreso.ambiente(p) * 1.5 + (table.find(p.decor or {}, "banca") and 15 or 0) + (Progreso.tiene(p, "promotora") and 15 or 0) then break end
			task.wait(0.25)
		end
		if not c.cobrado then
			c.devuelto = true
			local idx = table.find(self.fila, c); if idx then table.remove(self.fila, idx) end
			-- devuelve los sobres a su estante si todavía cabe ese producto
			if #c.lineas > 0 and c.estante then
				local st = p.tienda.estantes[c.estante]
				local tipo = c.lineas[1].tipo
				if not st.tipo or st.n == 0 or st.tipo == tipo then st.tipo = tipo; st.n = math.min(CAP_ESTANTE, st.n + #c.lineas) end
				self:pintarEstantes()
			end
			Coleccion.devolver(p, c.compra); self:pintarExhibicion()
			self:devolverExtras(c)
			self.hoy.enojados += 1; self:resena("espera")
			self.avisar(c.sale and "😠 El cliente se fue molesto por el cobro" or "😠 Un cliente se cansó de esperar en la caja")
			self:acomodarFila(); self:emitir()
			return irse(frase("enojo"))
		end
		pagoRegular = true
		globo(cabeza, regular and ("¡Hasta la próxima! ⭐") or c.despedida or frase("gracias"), 2.5)
		self:pagoExtras(c, cabeza)
		irse(nil)
	end)
end

local BILLETES = { 20, 50, 100, 200, 500 } -- web: BILLS

-- Abre el cobro del primer cliente de la fila: qué lleva, cuánto es y cómo paga (web: checkout)
function Tienda:iniciarCobro()
	local c = self.fila[1]
	if not c then return nil end
	if not c.ticket then
		local lineas = {}
		for _, l in ipairs(c.lineas) do table.insert(lineas, { nombre = l.nombre, precio = l.precio }) end
		for _, x in ipairs(c.extras or {}) do table.insert(lineas, { nombre = x.nombre, precio = x.precio }) end
		if c.compra then table.insert(lineas, { nombre = c.compra.nombre, precio = c.compra.precio, clave = c.compra.clave, gradeada = c.compra.tipo == "vitrina" }) end
		local total = 0
		for _, l in ipairs(lineas) do total = r2(total + l.precio) end
		local metodo = math.random() < 0.3 and "tarjeta" or "efectivo" -- web: 30 % tarjeta
		local pago
		if metodo == "efectivo" then
			local i = nil
			for k, b in ipairs(BILLETES) do if b >= total then i = k; break end end
			i = i or #BILLETES
			if i < #BILLETES and math.random() < 0.4 then i += 1 end
			pago = total > BILLETES[i] and math.ceil(total / 500) * 500 or BILLETES[i]
		end
		c.ticket = { id = tostring(math.random(100000, 999999)), lineas = lineas, total = total, metodo = metodo, pago = pago, cambio = pago and r2(pago - total) or 0 }
		if metodo == "tarjeta" then globo(c.npc:FindFirstChild("Head") or c.npc.PrimaryPart, frase("tarjeta"), 2.5) end
	end
	c.enCobro = true
	return c.ticket, #self.fila
end

function Tienda:cancelarCobro()
	local c = self.fila[1]
	if c then c.enCobro = false end
end

-- Tarjeta: el monto tecleado debe ser exacto (3 errores y el cliente se va).
-- Efectivo: hay que dar al menos el cambio; lo que des de más se pierde (web: confirmCobro).
function Tienda:terminarCobro(id, valor)
	local c = self.fila[1]
	if not c or not c.ticket or c.ticket.id ~= id then return false, "Ese cliente ya no está en la fila" end
	local tk = c.ticket
	-- 7.15: el monto tiene que ser finito y nunca mayor que lo que dio el cliente (antes un ayudante podía mandar
	-- 1e308 y dejar al dueño en dinero −∞)
	if typeof(valor) ~= "number" or valor ~= valor or valor == math.huge or valor == -math.huge or valor < 0 then return false, "Monto inválido" end
	valor = r2(valor)
	if tk.metodo ~= "tarjeta" and valor > (tk.pago or 0) + 0.001 then return false, "No puedes dar más cambio del que te pagaron" end
	local neto, extra = tk.total, 0
	if tk.metodo == "tarjeta" then
		if math.abs(valor - tk.total) > 0.001 then
			c.errores = (c.errores or 0) + 1
			globo(c.npc:FindFirstChild("Head") or c.npc.PrimaryPart, valor > tk.total and "¡Oiga, me está cobrando de más! 😠" or "Eh… ese no es el total 🤨", 2.5)
			if c.errores >= 3 then c.sale = true; return false, "El cliente se cansó y se fue" end
			return false, "Monto incorrecto: vuelve a teclear el total"
		end
		c.despedida = "¡Aprobado! Gracias 💳"
	else
		if valor < tk.cambio - 0.001 then return false, string.format("Te falta dar $%s de cambio", Coleccion.fmt(r2(tk.cambio - valor))) end
		extra = r2(valor - tk.cambio)
		neto = r2(tk.pago - valor)
		c.despedida = extra > 0 and frase("deMas") or frase("exacto")
	end
	table.remove(self.fila, 1)
	c.cobrado = true
	-- Entrega 8 · pase VIP: +20 % de dinero en cada venta (sobre lo que se gana, no sobre el cambio)
	if self.perfil.pases and self.perfil.pases.vip and neto > 0 then
		local bono = r2(neto * 0.2)
		neto = r2(neto + bono)
		c.despedida = (c.despedida or "") .. " 👑"
	end
	self.perfil.dinero = r2(self.perfil.dinero + neto)
	self.hoy.ventas += #c.lineas; self.hoy.ingresos = r2(self.hoy.ingresos + neto); self.hoy.served += 1; self.hoy.felices += 1
	-- Experiencia por venta (web: finishSale): sobre 2, carta suelta 8, gradeada 20, cambio exacto +2
	local xp = (extra == 0) and 2 or 0
	for _, l in ipairs(tk.lineas) do
		if not l.clave then xp += 2 elseif l.gradeada then xp += 20 else xp += 8 end
	end
	if c.compra and not tk.lineas[#tk.lineas].gradeada then self:sumar("singles", 1) end
	if #c.lineas > 0 then self:sumar("packs", #c.lineas) end
	for _, l in ipairs(c.lineas) do if l.tipo then Progreso.xpColeccion(self.perfil, l.tipo, 1, self.avisar, Tienda.nombreGrupo and Tienda.nombreGrupo(Progreso.grupoDe(l.tipo))) end end
	self:sumar("served", 1); self:sumar("income", neto)
	if extra == 0 then self:sumar("exact", 1) end
	self:xp(xp)
	if c.barato then self:resena("barato") elseif c.tFila and os.clock() - c.tFila < 15 then self:resena("rapido") elseif c.compra and tk.lineas[#tk.lineas].gradeada then self:resena("coleccion") else self:resena("bien") end
	if c.compra then self.hoy.cartas = (self.hoy.cartas or 0) + 1 end
	self.avisar(extra > 0 and string.format("⚠️ Diste $%s de más de cambio", Coleccion.fmt(extra)) or string.format("💰 +$%s", Coleccion.fmt(neto)))
	self:acomodarFila()
	self:emitir()
	return true
end

-- ===== El día =====
function Tienda:abrir(confirmado)
	if not confirmado and not self.abierta and self.antesDeAbrir and not self.antesDeAbrir() then return end
	if self.abierta then return end
	self.abierta = true; self.restante = DURACION_DIA; self.puertasCerradas = false
	task.spawn(function() self:cicloMesas() end)
	self.hoy = nuevoHoy()
	self.avisar("🔓 ¡Abriste la tienda! Día " .. self.perfil.tienda.dia)
	-- Misiones nuevas cada día y sueldo de Toño (web: nextDay)
	local pp = self.perfil
	Progreso.revisarMisiones(pp) -- las misiones cambian cada día real, no cada día de la tienda
	pp.sueldos = pp.sueldos or {}
	for _, def in ipairs(Progreso.EMPLEADOS) do
		if pp.empleados[def.id] and pp.sueldos[def.id] ~= pp.tienda.dia then
			if pp.dinero >= def.sueldo then
				pp.dinero = r2(pp.dinero - def.sueldo); pp.sueldos[def.id] = pp.tienda.dia; self.hoy.gastos += def.sueldo
				self.avisar(string.format("💼 Sueldo de %s: $%d", def.nombre, def.sueldo))
			else
				pp.empleados[def.id] = nil; self:pintarEmpleados()
				self.avisar("⚠️ No alcanzó para el sueldo de " .. def.nombre .. " y se fue. Puedes volver a contratarlo en 🛠️ Construir")
			end
		end
	end
	-- El mercado se mueve cada día (web: round05(market · (0.8 + rng · 0.45)))
	local p = self.perfil
	if (p.tienda.diaMercado or 0) < p.tienda.dia then
		p.tienda.diaMercado = p.tienda.dia
		for _, k in ipairs(TIPOS) do
			local antes = p.mercado[k]
			p.mercado[k] = round05(defSobre(k).mercado * (0.8 + math.random() * 0.45))
			local cambio = (p.mercado[k] - antes) / antes
			if math.abs(cambio) >= 0.1 and disponible(p, k) then
				self.avisar(string.format("%s el %s: mercado $%s", cambio > 0 and "📈 Subió" or "📉 Bajó", defSobre(k).nombre, Coleccion.fmt(p.mercado[k])))
			end
		end
		self:pintarEstantes()
	end
	local n = Coleccion.revisar(self.perfil)
	if n > 0 then
		self.avisar(string.format("📦 ¡Llegó tu paquete de gradeo con %d carta%s! Está junto a tu plataforma de entregas: ábrelo para ver sus calificaciones", n, n > 1 and "s" or ""))
		self:pintarPaquete()
	end
	self:emitir()
	task.spawn(function()
		local siguiente = 3
		while self.abierta and self.modelo.Parent do
			task.wait(1)
			self.restante -= 1
			siguiente -= 1
			if self.puertasCerradas then
				-- con las puertas cerradas ya no entra nadie; el día termina cuando se va el último cliente
				-- 7.15: el día no puede durar menos de 60 s si no atendiste a nadie (abrir y cerrar al instante
				-- adelantaba los gradeos, el exclusivo y el límite de un torneo por día)
				if self.clientes <= 0 and ((self.hoy.served or 0) > 0 or DURACION_DIA - self.restante >= DIA_MINIMO) then self:cerrar(); break end
			elseif siguiente <= 0 then
				self:nuevoCliente()
				-- web: max(3.5, 9 - nivel) · (0.6 a 1.4) · ambiente (la decoración atrae más clientes)
				local amb = math.max(0.65, 1 - Progreso.ambiente(self.perfil) * 0.022)
				if Progreso.tiene(self.perfil, "promotora") then amb *= 0.75 end -- la promotora trae más gente
				siguiente = math.max(3.5, 9 - (self.perfil.nivel or 1)) * (0.6 + math.random() * 0.8) * amb + 2
			end
			if self.tickInscripciones then pcall(self.tickInscripciones, self) end
			self:emitir()
			if self.restante == 30 then self.avisar("⏰ ¡Quedan 30 segundos del día!") end
			if self.restante <= 0 then self:cerrar() end
		end
	end)
end

-- ===== Abrir sobres frente a la multitud =====
local REACCION = {
	[0] = { "Mmm… otra", "Sigue, sigue", "👀", "Esa ya la tengo" },
	[1] = { "¡Ooh! ✨", "¡Nada mal!", "¡Bonita!", "👏" },
	[2] = { "¡WOW! 😱", "¡¿Viste eso?!", "¡Qué suerte! 🔥", "¡Esa vale!" },
	[3] = { "¡¡NO PUEDE SER!! 🤯", "¡¡LEGENDARIA!!", "¡¡QUÉ LOCURA!! 🔥🔥", "😱😱😱" },
}
-- Llegan fans al escenario. cartas = lo que salió en el sobre (se guarda para las propinas).
function Tienda:iniciarShow(cartas)
	if self.show then self:terminarShow(true) end
	local show = { npcs = {}, cartas = cartas, inicio = os.clock() }
	self.show = show
	local raiz = self.jugador.Character and self.jugador.Character:FindFirstChild("HumanoidRootPart")
	if raiz then -- te subes al escenario mirando al público
		local pos = self.escenario + Vector3.new(0, 4.6, 0.6)
		self.jugador.Character:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1)))
	end
	local n = self.abierta and math.random(5, 6) or math.random(3, 4)
	for i = 1, n do
		local nino = math.random() < 0.25
		local npc, hum = Personas.cliente(self.puerta + Vector3.new(math.random(-4, 4), 0, 4 + i), nino)
		if npc then
			npc.Parent = self.modelo -- 7.15: dentro de la tienda, para que se borren con ella si el dueño sale
			table.insert(show.npcs, { npc = npc, hum = hum })
			local ang = math.rad(-45 + (i - 1) * (90 / math.max(1, n - 1)))
			local destino = self.escenario + Vector3.new(math.sin(ang) * 6.5, 3, -math.cos(ang) * 6.5 - 1)
			task.spawn(function()
				self:caminar(hum, self.puerta, 6)
				self:caminar(hum, destino, 9)
				if npc.PrimaryPart then -- voltear a ver el escenario
					local p = npc.PrimaryPart.Position
					npc:PivotTo(CFrame.lookAt(p, Vector3.new(self.escenario.X, p.Y, self.escenario.Z)))
				end
				if math.random() < 0.5 then globo(npc:FindFirstChild("Head"), ({ "¡A ver qué sale!", "¡Ábrelo! 🎉", "¡Suerte!" })[math.random(1, 3)], 2) end
			end)
		end
	end
	self.avisar("🎤 ¡Llegó la multitud a ver tu apertura!")
end

function Tienda:reaccionShow(e)
	local show = self.show
	if not show then return end
	e = math.clamp(math.floor(tonumber(e) or 0), 0, 3)
	for k, f in ipairs(show.npcs) do
		if f.npc.Parent then
			task.delay(k * 0.08, function()
				if not f.npc.Parent then return end
				if e > 0 or math.random() < 0.4 then globo(f.npc:FindFirstChild("Head"), REACCION[e][math.random(1, #REACCION[e])], 1.8) end
				if e >= 2 then f.hum.Jump = true end
			end)
		end
	end
end

-- Al terminar: aplausos y propina si salió algo bueno (solo cuenta lo que el servidor sabe que salió)
function Tienda:terminarShow(silencioso)
	local show = self.show
	if not show then return end
	self.show = nil
	local mejor = 0
	for _, k in ipairs(show.cartas or {}) do mejor = math.max(mejor, Sobres.emocion(k)) end
	local propina = 0
	if not silencioso then
		for _, f in ipairs(show.npcs) do
			if f.npc.Parent then
				if mejor >= 3 then propina += 2 + math.random(0, 2) elseif mejor >= 2 then propina += math.random(1, 2) * 0.5 end
				globo(f.npc:FindFirstChild("Head"), mejor >= 2 and "👏👏👏" or "👏", 2)
			end
		end
		if propina > 0 then
			self.perfil.dinero = r2(self.perfil.dinero + propina)
			self.avisar(string.format("🎤 ¡La multitud te dio $%s de propina!", Coleccion.fmt(propina)))
			self:emitir()
		end
	end
	task.delay(silencioso and 0 or 2.2, function()
		for _, f in ipairs(show.npcs) do
			task.spawn(function()
				if not f.npc.Parent then return end
				self:caminar(f.hum, self.puerta + Vector3.new(math.random(-3, 3), 0, 10), 10)
				f.npc:Destroy()
			end)
		end
	end)
end

-- «Cerrar puertas» (como en My Trading Card Shop): no entran más clientes y el día acaba al irse el último
function Tienda:cerrarPuertas()
	if not self.abierta or self.puertasCerradas then return end
	self.puertasCerradas = true
	local faltan = DIA_MINIMO - (DURACION_DIA - self.restante)
	self.avisar(self.clientes > 0 and "🚪 Puertas cerradas: atiende a los que quedan"
		or ((self.hoy.served or 0) == 0 and faltan > 0) and string.format("🚪 Puertas cerradas: el día termina en %d s", math.ceil(faltan))
		or "🚪 Puertas cerradas")
	self:emitir()
end

function Tienda:cerrar()
	if not self.abierta then return end
	self.abierta = false
	-- Las misiones cumplidas se cobran solas al cerrar (web)
	local ms = self.perfil.misiones
	if ms then for i, m in ipairs(ms.lista) do if m.hecha and not m.cobrada then Progreso.cobrarMision(self.perfil, i, self.alSubir, self.avisar) end end end
	local h = self.hoy
	local res = {}
	for tipo, n in pairs(h.resenas) do table.insert(res, { txt = Progreso.RESENAS[tipo][2], n = n, estrellas = Progreso.RESENAS[tipo][1] }) end
	table.sort(res, function(a, b) return a.n > b.n end)
	local cal, nRes = Progreso.calificacion(self.perfil)
	local resumen = { cartas = h.cartas or 0, dia = self.perfil.tienda.dia, ventas = h.ventas, ingresos = h.ingresos, gastos = h.gastos, served = h.served, felices = h.felices,
		sinStock = h.sinStock, caros = h.caros, enojados = h.enojados, xp = h.xp, resenas = res, mejor = h.mejor, calificacion = cal, nResenas = nRes, mesas = h.mesas or 0, ingMesas = h.ingMesas or 0 }
	self.perfil.tienda.dia += 1
	self.emitirResumen(resumen)
	self:emitir()
end

-- 7.15: lo que traían en la mano los clientes que no alcanzaron a pagar regresa a la partida (antes, si salías
-- cuando un cliente llevaba tu gradeada de la vitrina, se perdía)
function Tienda:devolverPendientes()
	local p = self.perfil
	for c in pairs(self.vivos or {}) do
		if not c.cobrado and not c.devuelto then
			c.devuelto = true
			if #c.lineas > 0 and c.estante then
				local st = p.tienda.estantes[c.estante]
				local tipo = c.lineas[1].tipo
				if st and (not st.tipo or st.n == 0 or st.tipo == tipo) then st.tipo = tipo; st.n = math.min(CAP_ESTANTE, st.n + #c.lineas) end
			end
			if c.compra then pcall(Coleccion.devolver, p, c.compra) end
			if self.devolverExtras then pcall(self.devolverExtras, self, c) end
		end
	end
	self.vivos = {}
end
function Tienda:destruir()
	pcall(self.devolverPendientes, self)
	if self.alDestruir then pcall(self.alDestruir) end
	self.abierta = false
	if self.modelo then self.modelo:Destroy() end
	ocupados[self.lote] = nil
	if self.lote <= Ciudad.LOTES then pcall(Ciudad.liberar, self.lote) end -- vuelve el «local disponible»
	tiendas[self.jugador] = nil
end

-- Ayudantes para TiendaExtra (torneos, construir libre, zona de coleccionistas, mercancía, regulares…)
Tienda._h = { parte = parte, cartel = cartel, globo = globo, frase = frase, r2 = r2, defSobre = defSobre, cartaEnPieza = cartaEnPieza, capsulaEnPieza = capsulaEnPieza, construirEstante = construirEstante,
	CAJA_SOBRES = CAJA_SOBRES, CAP_ESTANTE = CAP_ESTANTE, SALA_Z0 = SALA_Z0, SALA_Z1 = SALA_Z1, PUERTA_SALA_X = PUERTA_SALA_X, POS_MESAS = POS_MESAS,
	POS_ESTANTES_SALA = POS_ESTANTES_SALA, temporadaHoy = temporadaHoy, disponible = disponible }
require(script.Parent:WaitForChild("TiendaExtra"))(Tienda)
require(script.Parent:WaitForChild("TiendaNegocio"))(Tienda)
require(script.Parent:WaitForChild("TiendaAmigos"))(Tienda)
require(script.Parent:WaitForChild("TiendaColeccion"))(Tienda)
return Tienda
