--!strict
-- Ciudad alrededor de cada tienda: calle con banquetas y cruce peatonal, locales vecinos con
-- toldos y letreros, árboles, faroles, bancas, parada de autobús y autos estacionados.
-- Todo es decorado: no tiene lógica. Los vehículos (camioneta y autos) también viven aquí.
local Ciudad = {}

local armando = false -- true mientras Ciudad.mundo() construye: cede un respiro cada 150 partes
local cuenta = 0
local piezas = 0
-- En la ciudad grande se omiten estos detalles diminutos (miles de piezas que casi no se ven)
local OMITIR = { Marco = true, Repisa = true, Manija = true, Flor = true }
local CONSERVAR_TRANSPARENCIA = { Agua = true, Chorro = true }
local function parte(props, padre): Part
	if armando then
		cuenta += 1
		if cuenta % 150 == 0 then task.wait() end
	end
	local p = Instance.new("Part")
	p.Anchored = true; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in pairs(props) do (p :: any)[k] = v end
	if armando then
		-- Ciudad grande ligera (investigación dic 2026: pocas piezas, sin transparencias a medias, sin sombras chicas)
		if OMITIR[p.Name] then return p end -- detalle diminuto: se crea pero no se pone en el mundo (no viaja al celular)
		if p.Transparency > 0 and p.Transparency < 1 and not CONSERVAR_TRANSPARENCIA[p.Name] then p.Transparency = 0 end
		if math.min(p.Size.X, p.Size.Y, p.Size.Z) < 2.5 then p.CastShadow = false end
		p.CanTouch = false
		piezas += 1
	end
	p.Parent = padre
	return p
end

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local function letrero(base: BasePart, texto: string, color: Color3, fuente: Enum.Font?, cara: Enum.NormalId?)
	-- cara: hacia dónde mira el texto. Front = -Z de la pieza; una pieza sin girar que da a la calle (+Z) usa Back
	local g = Instance.new("SurfaceGui"); g.Face = cara or Enum.NormalId.Front; g.PixelsPerStud = 30; g.MaxDistance = 150; g.Parent = base -- de lejos no se dibuja
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(0.92, 0.8); t.Position = UDim2.fromScale(0.04, 0.1)
	t.BackgroundTransparency = 1; t.TextScaled = true; t.Font = fuente or Enum.Font.FredokaOne
	t.TextColor3 = color; t.Text = texto; t.Parent = g
end

local VIDRIO = rgb(120, 170, 215)
local BLANCO = rgb(250, 248, 242)
local HIERRO = rgb(45, 48, 58)

-- Locales con nombres inventados: color de muro, color de planta baja, color del toldo, material
local NEGOCIOS = {
	{ "Panadería Luna", rgb(236, 196, 150), rgb(150, 90, 60), rgb(230, 80, 70), Enum.Material.Brick },
	{ "Café Nube", rgb(180, 210, 235), rgb(60, 80, 120), rgb(70, 140, 220), Enum.Material.SmoothPlastic },
	{ "Arcade Pixel", rgb(120, 90, 180), rgb(40, 30, 70), rgb(255, 90, 180), Enum.Material.SmoothPlastic },
	{ "Florería Pétalo", rgb(245, 215, 225), rgb(120, 160, 90), rgb(240, 120, 160), Enum.Material.SmoothPlastic },
	{ "Ramen Koi", rgb(210, 120, 100), rgb(70, 40, 35), rgb(240, 200, 70), Enum.Material.Brick },
	{ "Juguetería Trompo", rgb(255, 225, 140), rgb(60, 120, 200), rgb(60, 180, 120), Enum.Material.SmoothPlastic },
	{ "Librería Búho", rgb(170, 200, 170), rgb(80, 60, 45), rgb(120, 90, 60), Enum.Material.Brick },
	{ "Helados Polar", rgb(200, 235, 240), rgb(70, 150, 190), rgb(255, 150, 120), Enum.Material.SmoothPlastic },
	{ "Lavandería Burbuja", rgb(225, 225, 235), rgb(90, 100, 130), rgb(110, 190, 230), Enum.Material.Concrete },
	{ "Tacos El Güero", rgb(240, 170, 90), rgb(120, 50, 40), rgb(60, 160, 80), Enum.Material.Brick },
}

-- Un edificio con local en planta baja. cf: centro del frente a nivel de piso; el frente mira hacia cf.LookVector.
local function edificio(padre: Instance, cf: CFrame, ancho: number, fondo: number, pisos: number, neg, rnd: Random)
	local nombre, muro, bajo, toldo, mat = neg[1], neg[2], neg[3], neg[4], neg[5]
	local alto = 7.5 + pisos * 5
	local function P(x, y, z) return cf * CFrame.new(x, y, z) end
	local ed = Instance.new("Model"); ed.Name = nombre; ed.Parent = padre
	parte({ Name = "Cuerpo", Size = Vector3.new(ancho, alto, fondo), CFrame = P(0, alto / 2, fondo / 2), Color = muro, Material = mat }, ed)
	-- Planta baja: aparador, puerta, toldo a rayas y letrero
	parte({ Name = "PlantaBaja", Size = Vector3.new(ancho + 0.2, 7.5, 0.5), CFrame = P(0, 3.75, -0.1), Color = bajo }, ed)
	local anchoAp = ancho - 5.4
	parte({ Name = "Aparador", Size = Vector3.new(anchoAp, 4.4, 0.3), CFrame = P(-ancho / 2 + 0.8 + anchoAp / 2, 3.7, -0.45), Color = VIDRIO, Reflectance = 0.25, CastShadow = false }, ed)
	parte({ Name = "Zoclo", Size = Vector3.new(anchoAp + 0.4, 0.5, 0.5), CFrame = P(-ancho / 2 + 0.8 + anchoAp / 2, 1.3, -0.55), Color = BLANCO }, ed)
	parte({ Name = "Puerta", Size = Vector3.new(2.8, 5.4, 0.3), CFrame = P(ancho / 2 - 2.3, 2.7, -0.45), Color = VIDRIO:Lerp(bajo, 0.5), Reflectance = 0.15 }, ed)
	parte({ Name = "Manija", Size = Vector3.new(0.2, 0.9, 0.3), CFrame = P(ancho / 2 - 3.3, 2.9, -0.65), Color = rgb(230, 200, 90), Material = Enum.Material.Metal, CanCollide = false }, ed)
	local franjas = math.max(4, math.floor(ancho / 2))
	local fa = (ancho + 0.4) / franjas
	for i = 0, franjas - 1 do
		parte({ Name = "Toldo", Size = Vector3.new(fa, 0.2, 3.2), CFrame = P(-ancho / 2 - 0.2 + fa * (i + 0.5), 6.6, -1.5) * CFrame.Angles(math.rad(-22), 0, 0),
			Color = i % 2 == 0 and toldo or BLANCO, Material = Enum.Material.Fabric, CanCollide = false, CastShadow = i % 2 == 0 }, ed)
	end
	local cartel = parte({ Name = "Letrero", Size = Vector3.new(ancho - 3, 1.5, 0.4), CFrame = P(0, 8.3, -0.55), Color = BLANCO }, ed)
	letrero(cartel, nombre, bajo)
	parte({ Name = "Cornisa", Size = Vector3.new(ancho + 0.4, 0.5, 0.8), CFrame = P(0, 7.6, -0.3), Color = BLANCO }, ed)
	-- Pisos de arriba: ventanas con marco y repisa; algunas con la luz prendida o con cortina
	local nVent = math.max(2, math.floor((ancho - 1) / 4))
	local paso = (ancho - 2) / nVent
	for f = 1, pisos do
		local y = 7.5 + (f - 1) * 5 + 2.9
		for v = 0, nVent - 1 do
			local x = -ancho / 2 + 1 + paso * (v + 0.5)
			local suerte = rnd:NextNumber()
			local color = suerte < 0.18 and rgb(255, 225, 150) or (suerte < 0.32 and toldo:Lerp(BLANCO, 0.45) or VIDRIO)
			parte({ Name = "Marco", Size = Vector3.new(2.7, 3.2, 0.3), CFrame = P(x, y, -0.12), Color = BLANCO, CastShadow = false }, ed)
			parte({ Name = "Ventana", Size = Vector3.new(2.2, 2.7, 0.3), CFrame = P(x, y, -0.22), Color = color, Reflectance = color == VIDRIO and 0.2 or 0, CastShadow = false, CanCollide = false }, ed)
			parte({ Name = "Repisa", Size = Vector3.new(3.1, 0.3, 0.7), CFrame = P(x, y - 1.75, -0.35), Color = BLANCO, CastShadow = false, CanCollide = false }, ed)
		end
	end
	-- Remate arriba y cosas en la azotea
	parte({ Name = "Remate", Size = Vector3.new(ancho + 0.8, 1.1, 1.1), CFrame = P(0, alto + 0.3, 0.1), Color = bajo }, ed)
	parte({ Name = "Pretil", Size = Vector3.new(ancho, 0.8, fondo - 0.6), CFrame = P(0, alto + 0.2, fondo / 2 + 0.3), Color = muro:Lerp(Color3.new(0, 0, 0), 0.12) }, ed)
	if rnd:NextNumber() < 0.6 then
		local ax = rnd:NextNumber(-ancho / 2 + 2, ancho / 2 - 2)
		parte({ Name = "Clima", Size = Vector3.new(2.4, 1.6, 1.8), CFrame = P(ax, alto + 1.4, fondo * 0.6), Color = rgb(200, 205, 210), CastShadow = false }, ed)
	end
	if rnd:NextNumber() < 0.45 then
		local tq = parte({ Name = "Tinaco", Size = Vector3.new(2.6, 2.2, 2.2), CFrame = P(rnd:NextNumber(-ancho / 2 + 2, ancho / 2 - 2), alto + 1.9, fondo * 0.4) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(40, 40, 45) }, ed)
		tq.Shape = Enum.PartType.Cylinder
	end
	return ed
end

local function arbol(padre: Instance, pos: Vector3, rnd: Random)
	local a = Instance.new("Model"); a.Name = "Arbol"; a.Parent = padre
	parte({ Name = "Cajete", Size = Vector3.new(3, 0.12, 3), Position = pos + Vector3.new(0, 0.06, 0), Color = rgb(95, 70, 50), Material = Enum.Material.Ground, CanCollide = false }, a)
	local tr = parte({ Name = "Tronco", Size = Vector3.new(6, 0.9, 0.9), CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(110, 75, 50), Material = Enum.Material.Wood }, a)
	tr.Shape = Enum.PartType.Cylinder
	local verdes = { rgb(70, 160, 75), rgb(90, 175, 80), rgb(60, 140, 70) }
	for i, d in ipairs({ { 0, 7, 0, 5.8 }, { 1.4, 8.4, 0.6, 4.6 }, { -1.3, 8, -0.7, 4.4 }, { 0.2, 9.6, -0.2, 3.6 } }) do
		local b = parte({ Name = "Copa", Size = Vector3.one * (d[4] * rnd:NextNumber(0.9, 1.1)), Position = pos + Vector3.new(d[1], d[2], d[3]), Color = verdes[(i % 3) + 1], Material = Enum.Material.Grass, CanCollide = false }, a)
		b.Shape = Enum.PartType.Ball
	end
end

local function farol(padre: Instance, pos: Vector3, haciaCalle: Vector3)
	local f = Instance.new("Model"); f.Name = "Farol"; f.Parent = padre
	parte({ Name = "Base", Size = Vector3.new(1, 0.6, 1), Position = pos + Vector3.new(0, 0.3, 0), Color = HIERRO }, f)
	local poste = parte({ Name = "Poste", Size = Vector3.new(11, 0.45, 0.45), CFrame = CFrame.new(pos + Vector3.new(0, 5.8, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = HIERRO }, f)
	poste.Shape = Enum.PartType.Cylinder
	local brazoC = pos + Vector3.new(0, 11, 0) + haciaCalle * 1.3
	parte({ Name = "Brazo", Size = Vector3.new(0.3, 0.3, 2.8), CFrame = CFrame.lookAt(brazoC, brazoC + haciaCalle), Color = HIERRO, CanCollide = false }, f)
	local cab = pos + Vector3.new(0, 10.75, 0) + haciaCalle * 2.6
	parte({ Name = "Cabeza", Size = Vector3.new(1.4, 0.5, 2), CFrame = CFrame.lookAt(cab, cab + haciaCalle), Color = HIERRO, CanCollide = false }, f)
	parte({ Name = "Foco", Size = Vector3.new(1, 0.15, 1.6), CFrame = CFrame.lookAt(cab - Vector3.new(0, 0.3, 0), cab - Vector3.new(0, 0.3, 0) + haciaCalle), Color = rgb(255, 240, 190), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false }, f)
end

local function banca(padre: Instance, cf: CFrame)
	local b = Instance.new("Model"); b.Name = "Banca"; b.Parent = padre
	local MAD = rgb(170, 115, 70)
	for i = 0, 2 do parte({ Name = "Tabla", Size = Vector3.new(4.2, 0.18, 0.4), CFrame = cf * CFrame.new(0, 1.6, -0.45 + i * 0.45), Color = MAD, Material = Enum.Material.Wood }, b) end
	for i = 0, 1 do parte({ Name = "Respaldo", Size = Vector3.new(4.2, 0.4, 0.15), CFrame = cf * CFrame.new(0, 2.3 + i * 0.55, 0.65) * CFrame.Angles(math.rad(-10), 0, 0), Color = MAD, Material = Enum.Material.Wood, CanCollide = false }, b) end
	for _, x in ipairs({ -1.8, 1.8 }) do parte({ Name = "Pata", Size = Vector3.new(0.25, 1.6, 1.4), CFrame = cf * CFrame.new(x, 0.8, 0.1), Color = HIERRO }, b) end
end

local function hidrante(padre: Instance, pos: Vector3)
	local c = parte({ Name = "Hidrante", Size = Vector3.new(2, 0.9, 0.9), CFrame = CFrame.new(pos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(220, 50, 50) }, padre)
	c.Shape = Enum.PartType.Cylinder
	local t = parte({ Name = "Tapa", Size = Vector3.new(0.8, 0.8, 0.8), Position = pos + Vector3.new(0, 2.05, 0), Color = rgb(240, 200, 60), CanCollide = false }, padre)
	t.Shape = Enum.PartType.Ball
	parte({ Name = "Salida", Size = Vector3.new(1.5, 0.35, 0.35), Position = pos + Vector3.new(0, 1.3, 0), Color = rgb(240, 200, 60), CanCollide = false }, padre)
end

local function cesto(padre: Instance, pos: Vector3)
	local c = parte({ Name = "Cesto", Size = Vector3.new(2.4, 1.4, 1.4), CFrame = CFrame.new(pos + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(40, 110, 80) }, padre)
	c.Shape = Enum.PartType.Cylinder
	local t = parte({ Name = "TapaCesto", Size = Vector3.new(0.3, 1.6, 1.6), CFrame = CFrame.new(pos + Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = HIERRO, CanCollide = false }, padre)
	t.Shape = Enum.PartType.Cylinder
end

local function maceta(padre: Instance, pos: Vector3, rnd: Random)
	parte({ Name = "Maceta", Size = Vector3.new(2.6, 1.4, 1.6), Position = pos + Vector3.new(0, 0.7, 0), Color = rgb(200, 120, 80), Material = Enum.Material.Concrete }, padre)
	parte({ Name = "Tierra", Size = Vector3.new(2.3, 0.2, 1.3), Position = pos + Vector3.new(0, 1.45, 0), Color = rgb(80, 60, 40), CanCollide = false }, padre)
	local flores = { rgb(255, 90, 120), rgb(255, 210, 60), rgb(180, 110, 255), rgb(255, 140, 60) }
	for i = 1, 5 do
		local f = parte({ Name = "Flor", Size = Vector3.one * rnd:NextNumber(0.6, 0.9), Position = pos + Vector3.new(-0.9 + i * 0.36, 1.8 + rnd:NextNumber(0, 0.3), rnd:NextNumber(-0.35, 0.35)),
			Color = i % 2 == 0 and rgb(80, 170, 80) or flores[rnd:NextInteger(1, #flores)], CanCollide = false, CastShadow = false }, padre)
		f.Shape = Enum.PartType.Ball
	end
end

local function parada(padre: Instance, cf: CFrame)
	local p = Instance.new("Model"); p.Name = "Parada"; p.Parent = padre
	parte({ Name = "Techo", Size = Vector3.new(8, 0.3, 3.2), CFrame = cf * CFrame.new(0, 7, 0.3), Color = rgb(60, 140, 210) }, p)
	for _, x in ipairs({ -3.8, 3.8 }) do parte({ Name = "Poste", Size = Vector3.new(0.3, 6.6, 0.3), CFrame = cf * CFrame.new(x, 3.6, 1.6), Color = HIERRO }, p) end
	parte({ Name = "Vidrio", Size = Vector3.new(7.6, 4.6, 0.15), CFrame = cf * CFrame.new(0, 3.8, 1.7), Color = rgb(190, 225, 245), Transparency = 0.55, CastShadow = false }, p)
	parte({ Name = "Asiento", Size = Vector3.new(5, 0.3, 1), CFrame = cf * CFrame.new(0, 1.8, 1.1), Color = HIERRO }, p)
	local s = parte({ Name = "Cartel", Size = Vector3.new(3, 1, 0.2), CFrame = cf * CFrame.new(0, 7.8, 0.3), Color = rgb(60, 140, 210), CanCollide = false }, p)
	letrero(s, "🚌 PARADA", BLANCO)
end

-- Un vehículo armado con piezas; mira hacia +X del cf y su pivote queda a nivel del piso
local function vehiculo(padre: Instance, cf: CFrame, color: Color3, tipo: string): Model
	local v = Instance.new("Model"); v.Name = tipo == "camioneta" and "Camioneta" or "Auto"
	local function pz(tam, x, y, z, col, props)
		local q = parte({ Size = tam, CFrame = cf * CFrame.new(x, y, z), Color = col, CanCollide = false }, v)
		for k, val in pairs(props or {}) do (q :: any)[k] = val end
		return q
	end
	local OSCURO = rgb(35, 35, 40)
	local ruedas
	if tipo == "camioneta" then
		pz(Vector3.new(9.4, 5, 5.6), -2, 3.9, 0, color) -- caja de carga
		pz(Vector3.new(4, 4.6, 5.4), 4.7, 3.7, 0, color) -- cabina
		pz(Vector3.new(1.6, 1.2, 5.4), 7.4, 2.2, 0, rgb(60, 60, 68)) -- parrilla
		local cofre = parte({ Size = Vector3.new(5.4, 1.4, 1.6), CFrame = cf * CFrame.new(7.4, 3.5, 0) * CFrame.Angles(0, math.rad(-90), 0), Color = color, CanCollide = false }, v)
		local w = Instance.new("SpecialMesh"); w.MeshType = Enum.MeshType.Wedge; w.Parent = cofre
		pz(Vector3.new(0.2, 2, 4.6), 6.75, 4.6, 0, VIDRIO, { Reflectance = 0.3 }) -- parabrisas
		for _, z in ipairs({ -2.72, 2.72 }) do pz(Vector3.new(2.6, 1.6, 0.1), 4.9, 4.6, z, VIDRIO, { Reflectance = 0.3 }) end -- ventanillas
		pz(Vector3.new(9.5, 0.9, 5.7), -2, 2.6, 0, rgb(255, 122, 61)) -- franja
		pz(Vector3.new(14.2, 0.8, 5.5), 0.8, 1.3, 0, OSCURO) -- chasis
		pz(Vector3.new(0.5, 0.7, 5.6), 8.1, 1.6, 0, rgb(200, 200, 205), { Material = Enum.Material.Metal }) -- defensa
		for _, z in ipairs({ -2, 2 }) do
			pz(Vector3.new(0.2, 0.6, 1), 8.15, 2.6, z, rgb(255, 250, 220), { Material = Enum.Material.Neon })
			pz(Vector3.new(0.2, 0.9, 0.7), -6.75, 2.4, z, rgb(230, 40, 40), { Material = Enum.Material.Neon })
		end
		local logoI = pz(Vector3.new(6, 2.4, 0.1), -2, 4.4, -2.86, color)
		letrero(logoI, "📦 CRIATURAS\nEXPRESS", rgb(46, 30, 96))
		local logoD = parte({ Size = Vector3.new(6, 2.4, 0.1), CFrame = cf * CFrame.new(-2, 4.4, 2.86) * CFrame.Angles(0, math.pi, 0), Color = color, CanCollide = false }, v)
		letrero(logoD, "📦 CRIATURAS\nEXPRESS", rgb(46, 30, 96))
		v.Name = "Camioneta"
		ruedas = { { -4.6, 2.6 }, { -4.6, -2.6 }, { 5.2, 2.6 }, { 5.2, -2.6 } }
	else
		pz(Vector3.new(8.4, 1.6, 4.2), 0, 1.9, 0, color) -- carrocería
		pz(Vector3.new(4.4, 1.6, 3.8), -0.4, 3.5, 0, color) -- cabina
		pz(Vector3.new(4.5, 1.2, 3.9), -0.4, 3.55, 0, VIDRIO, { Reflectance = 0.3 })
		pz(Vector3.new(4.6, 0.25, 4), -0.4, 4.35, 0, color) -- techo
		for _, z in ipairs({ -1.5, 1.5 }) do
			pz(Vector3.new(0.2, 0.5, 0.9), 4.25, 2.1, z, rgb(255, 250, 220), { Material = Enum.Material.Neon })
			pz(Vector3.new(0.2, 0.5, 0.8), -4.25, 2.1, z, rgb(230, 40, 40), { Material = Enum.Material.Neon })
		end
		pz(Vector3.new(8.8, 0.45, 4.3), 0, 1.15, 0, rgb(200, 200, 205), { Material = Enum.Material.Metal })
		ruedas = { { -2.7, 2.1 }, { -2.7, -2.1 }, { 2.7, 2.1 }, { 2.7, -2.1 } }
	end
	local radio = tipo == "camioneta" and 1.15 or 0.95
	for _, r in ipairs(ruedas) do
		local llanta = parte({ Size = Vector3.new(0.8, radio * 2, radio * 2), CFrame = cf * CFrame.new(r[1], radio, r[2]) * CFrame.Angles(0, math.rad(90), 0), Color = OSCURO, CanCollide = false }, v)
		llanta.Shape = Enum.PartType.Cylinder
		local rin = parte({ Size = Vector3.new(0.85, radio * 1.1, radio * 1.1), CFrame = llanta.CFrame, Color = rgb(200, 200, 210), Material = Enum.Material.Metal, CanCollide = false }, v)
		rin.Shape = Enum.PartType.Cylinder
	end
	for _, d in ipairs(v:GetDescendants()) do if d:IsA("BasePart") then d.CastShadow = d.Size.Magnitude > 3 end end
	-- El pivote es el cf a nivel del piso: así PivotTo/Tween la dejan sobre la calle y no hundida
	v.WorldPivot = cf
	v.Parent = padre
	return v
end

Ciudad.vehiculo = vehiculo

-- Adornos de temporada Navidad (como buildNavidad en la web): series de luces, árbol en la tienda y coronas
-- Lugar fijo para el adorno grande de cada temporada (árbol, San Valentín…): la esquina entre el escenario y la pared.
-- Hasta 4.8 de ancho. Aquí no tapa la colección, las vitrinas, los estantes ni la mesa (lo revisa el simulador).
Ciudad.SITIO_TEMPORADA = Vector3.new(-21, 1, 11.6)
function Ciudad.navidad(padre: Instance, o: Vector3)
	local f = Instance.new("Folder"); f.Name = "Navidad"; f.Parent = padre
	local COLORES = { rgb(230, 50, 50), rgb(60, 200, 90), rgb(255, 210, 61), rgb(80, 160, 255) }
	-- Serie de luces en la fachada (arriba del ventanal) y en el toldo
	for i = 0, 46 do
		local foco = parte({ Name = "Foco", Size = Vector3.new(0.45, 0.45, 0.45), Position = o + Vector3.new(-23 + i, 13.25 + math.sin(i * 0.9) * 0.25, 19.2), Color = COLORES[i % 4 + 1], Material = Enum.Material.Neon, CanCollide = false, CastShadow = false }, f)
		foco.Shape = Enum.PartType.Ball
	end
	-- Árbol de Navidad adentro, junto a la entrada
	local base = o + Ciudad.SITIO_TEMPORADA
	parte({ Name = "Maceta", Size = Vector3.new(2.2, 1.4, 2.2), Position = base + Vector3.new(0, 0.7, 0), Color = rgb(180, 40, 40) }, f)
	for k, d in ipairs({ { 5, 2.8 }, { 4, 4.8 }, { 2.9, 6.6 }, { 1.7, 8.2 } }) do
		local capa = parte({ Name = "Rama", Size = Vector3.new(2.4, d[1], d[1]), CFrame = CFrame.new(base + Vector3.new(0, d[2], 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(40, 130, 70), Material = Enum.Material.Grass, CanCollide = k == 1 }, f)
		capa.Shape = Enum.PartType.Cylinder
		for e = 1, 6 do
			local ang = e / 6 * math.pi * 2 + k
			local esf = parte({ Name = "Esfera", Size = Vector3.one * 0.55, Position = base + Vector3.new(math.cos(ang) * d[1] / 2, d[2] - 0.9, math.sin(ang) * d[1] / 2), Color = COLORES[(e + k) % 4 + 1], Material = Enum.Material.Neon, CanCollide = false, CastShadow = false }, f)
			esf.Shape = Enum.PartType.Ball
		end
	end
	parte({ Name = "Estrella", Size = Vector3.new(1.2, 1.2, 0.3), CFrame = CFrame.new(base + Vector3.new(0, 9.6, 0)) * CFrame.Angles(0, 0, math.rad(45)), Color = rgb(255, 210, 61), Material = Enum.Material.Neon, CanCollide = false }, f)
	for i, d in ipairs({ { 1.7, 1.2 }, { 1.8, -1 }, { 0.2, 2 } }) do -- regalos
		local r = parte({ Name = "Regalo", Size = Vector3.new(1.3, 1.1, 1.3), Position = base + Vector3.new(d[1], 0.55, d[2]), Color = COLORES[i], CanCollide = false }, f)
		parte({ Name = "Mono", Size = Vector3.new(1.32, 1.12, 0.25), Position = r.Position, Color = rgb(255, 255, 255), CanCollide = false }, f)
	end
	-- Coronas en los faroles de la tienda
	for _, x in ipairs({ -25, 25 }) do
		local cor = parte({ Name = "Corona", Size = Vector3.new(0.4, 2, 2), CFrame = CFrame.new(o + Vector3.new(x, 7, 31.2)) * CFrame.Angles(0, math.rad(90), 0), Color = rgb(40, 130, 70), Material = Enum.Material.Grass, CanCollide = false }, f)
		cor.Shape = Enum.PartType.Cylinder
		parte({ Name = "Mono", Size = Vector3.new(0.5, 0.6, 0.6), Position = o + Vector3.new(x, 6.1, 31.45), Color = rgb(220, 40, 40), CanCollide = false }, f)
	end
	return f
end

-- Construye la ciudad del lote. o: origen del lote. La fachada de la tienda está en z=18.
-- Banqueta z 18..32 · calle z 32..46 · banqueta de enfrente z 46..53 · edificios desde z 53.
function Ciudad.construir(padre: Instance, o: Vector3, lote: number)
	local rnd = Random.new(lote * 7919)
	local c = Instance.new("Folder"); c.Name = "Ciudad"; c.Parent = padre
	local CONCRETO = rgb(186, 186, 192)
	local BORDE = rgb(150, 150, 158)
	-- Banquetas con guarnición y calle con rayas
	parte({ Name = "Banqueta", Size = Vector3.new(70, 0.6, 14), Position = o + Vector3.new(0, 0.3, 25), Color = CONCRETO, Material = Enum.Material.Pavement }, c)
	parte({ Name = "Guarnicion", Size = Vector3.new(70, 0.75, 0.7), Position = o + Vector3.new(0, 0.38, 31.75), Color = BORDE, Material = Enum.Material.Concrete }, c)
	parte({ Name = "BanquetaEnfrente", Size = Vector3.new(70, 0.6, 7), Position = o + Vector3.new(0, 0.3, 49.5), Color = CONCRETO, Material = Enum.Material.Pavement }, c)
	parte({ Name = "Guarnicion", Size = Vector3.new(70, 0.75, 0.7), Position = o + Vector3.new(0, 0.38, 46.25), Color = BORDE, Material = Enum.Material.Concrete }, c)
	parte({ Name = "Calle", Size = Vector3.new(70, 0.4, 14), Position = o + Vector3.new(0, 0.2, 39), Color = rgb(58, 58, 66), Material = Enum.Material.Asphalt }, c)
	for k = -3, 3 do parte({ Name = "Raya", Size = Vector3.new(4.5, 0.05, 0.35), Position = o + Vector3.new(k * 10 + 5, 0.42, 39), Color = rgb(255, 215, 80), CanCollide = false, CastShadow = false }, c) end
	for _, z in ipairs({ 33.2, 44.8 }) do parte({ Name = "Orilla", Size = Vector3.new(70, 0.05, 0.25), Position = o + Vector3.new(0, 0.42, z), Color = BLANCO, CanCollide = false, CastShadow = false }, c) end
	-- Cruce peatonal frente a la puerta
	for k = -2, 2 do parte({ Name = "Cebra", Size = Vector3.new(1.2, 0.06, 11), Position = o + Vector3.new(k * 2.2, 0.43, 39), Color = BLANCO, CanCollide = false, CastShadow = false }, c) end
	local alc = parte({ Name = "Coladera", Size = Vector3.new(0.1, 2, 2), CFrame = CFrame.new(o + Vector3.new(14, 0.41, 40.5)) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(40, 40, 46), CanCollide = false, CastShadow = false }, c)
	alc.Shape = Enum.PartType.Cylinder
	parte({ Name = "Pasto", Size = Vector3.new(70, 0.3, 130), Position = o + Vector3.new(0, 0.05, -2), Color = rgb(105, 185, 95), Material = Enum.Material.Grass, CanCollide = false }, c)

	-- Locales de enfrente: cinco de 14 de ancho, alturas distintas
	local orden = {}
	for i = 1, #NEGOCIOS do orden[i] = i end
	for i = #orden, 2, -1 do local j = rnd:NextInteger(1, i); orden[i], orden[j] = orden[j], orden[i] end
	local pisosEnfrente = { 2, 4, 3, 5, 2 }
	for k = 0, 4 do
		local x = -28 + k * 14
		local fondo = 12 + (k % 2) * 2
		edificio(c, CFrame.new(o + Vector3.new(x, 0, 53.2)), 13.8, fondo, pisosEnfrente[(k + lote) % 5 + 1], NEGOCIOS[orden[k + 1]], rnd)
	end
	-- Vecinos a los lados de la tienda, mirando a la calle
	for i, lado in ipairs({ -1, 1 }) do
		edificio(c, CFrame.new(o + Vector3.new(lado * 30, 0, 17.6)) * CFrame.Angles(0, math.pi, 0), 9.6, 32, 2 + (i + lote) % 2, NEGOCIOS[orden[5 + i]], rnd)
	end

	-- Mobiliario de esta banqueta (z ~30.4). Se deja libre la zona de entregas (x -19..-9) y la puerta.
	arbol(c, o + Vector3.new(-31, 0.6, 30.2), rnd)
	arbol(c, o + Vector3.new(17, 0.6, 30.2), rnd)
	arbol(c, o + Vector3.new(31, 0.6, 30.2), rnd)
	farol(c, o + Vector3.new(-25, 0.6, 30.8), Vector3.new(0, 0, 1))
	farol(c, o + Vector3.new(25, 0.6, 30.8), Vector3.new(0, 0, 1))
	banca(c, CFrame.new(o + Vector3.new(22, 0.6, 28.6)) * CFrame.Angles(0, math.pi, 0))
	cesto(c, o + Vector3.new(12.5, 0.6, 30.4))
	hidrante(c, o + Vector3.new(-6.5, 0.6, 30.6))
	maceta(c, o + Vector3.new(-7.6, 0.6, 19.4), rnd)
	maceta(c, o + Vector3.new(7.6, 0.6, 19.4), rnd)
	-- Banqueta de enfrente (z ~47.6)
	for _, x in ipairs({ -24, 9, 28 }) do arbol(c, o + Vector3.new(x, 0.6, 47.8), rnd) end
	for _, x in ipairs({ -12, 19 }) do farol(c, o + Vector3.new(x, 0.6, 47.2), Vector3.new(0, 0, -1)) end
	parada(c, CFrame.new(o + Vector3.new(-1, 0.6, 48.6)))
	hidrante(c, o + Vector3.new(14, 0.6, 47.6))
	cesto(c, o + Vector3.new(-31, 0.6, 47.6))
	-- Autos estacionados del otro lado (no estorban el carril de la camioneta)
	local COLORES = { rgb(220, 60, 60), rgb(60, 120, 220), rgb(250, 200, 60), rgb(240, 240, 245), rgb(70, 180, 120), rgb(150, 90, 200) }
	for _, x in ipairs({ -25, 20 }) do
		vehiculo(c, CFrame.new(o + Vector3.new(x + rnd:NextNumber(-2, 2), 0.4, 43.4)) * CFrame.Angles(0, rnd:NextNumber() < 0.5 and 0 or math.pi, 0), COLORES[rnd:NextInteger(1, #COLORES)], "auto")
	end
	return c
end

-- ===== La ciudad completa (se construye una vez por servidor) =====
-- 6 lotes en fila sobre la misma calle (un servidor es de 6 jugadores). Los lotes sin dueño muestran un
-- «local disponible» para invitar amigos. Alrededor: avenidas en las esquinas, una plaza con fuente,
-- un centro comercial y edificios altos, para que al salir del lote no se vea un campo vacío.
Ciudad.LOTES = 6
-- Interruptor de la ciudad grande (plaza, torres, 6 lotes armados de una vez). Apagado desde la versión 41
-- mientras se encuentra por qué, con ella, el personaje y los empleados caen o se voltean al entrar.
-- Apagado: cada tienda arma solo su calle y sus vecinos, como en la versión 37, que sí funcionaba.
Ciudad.MUNDO_ACTIVO = true -- prendida de nuevo en la versión 43: ligera y detrás de la portada
Ciudad.SEPARACION = 70
function Ciudad.origen(lote: number): Vector3
	return Vector3.new(((lote - 1) % 6) * Ciudad.SEPARACION - 2.5 * Ciudad.SEPARACION, 0, -90 - math.floor((lote - 1) / 6) * 130)
end

local mundo: Folder? = nil
local vacios = {}
local reservados = {} -- lotes con tienda: ahí no va «local disponible» aunque el mundo se termine de armar después

-- Edificio alto sencillo: cuerpo, franjas de ventanas y azotea
local function torre(padre: Instance, pos: Vector3, ancho: number, fondo: number, alto: number, color: Color3, rnd: Random)
	local m = Instance.new("Model"); m.Name = "Torre"; m.Parent = padre
	parte({ Name = "Cuerpo", Size = Vector3.new(ancho, alto, fondo), Position = pos + Vector3.new(0, alto / 2, 0), Color = color, Material = Enum.Material.Concrete }, m)
	local pisos = math.floor((alto - 4) / 6)
	for f = 1, pisos, 2 do -- una franja cada dos pisos, opaca (antes: una por piso, de vidrio semitransparente)
		local y = 3 + f * 6
		local luz = rnd:NextNumber() < 0.25
		local c = luz and rgb(255, 225, 150) or VIDRIO
		parte({ Name = "Ventanas", Size = Vector3.new(ancho + 0.2, 3.2, fondo + 0.2), Position = pos + Vector3.new(0, y, 0), Color = c, Material = luz and Enum.Material.Neon or Enum.Material.SmoothPlastic, CastShadow = false, CanCollide = false }, m)
	end
	parte({ Name = "Azotea", Size = Vector3.new(ancho + 1, 1, fondo + 1), Position = pos + Vector3.new(0, alto + 0.5, 0), Color = color:Lerp(rgb(30, 30, 40), 0.3) }, m)
	if rnd:NextNumber() < 0.4 then parte({ Name = "Antena", Size = Vector3.new(0.6, 8, 0.6), Position = pos + Vector3.new(0, alto + 5, 0), Color = HIERRO }, m) end
end

-- Local disponible en un lote sin dueño
function Ciudad.ponerVacio(lote: number)
	if not mundo or vacios[lote] or reservados[lote] then return end
	local o = Ciudad.origen(lote)
	local m = Instance.new("Model"); m.Name = "LocalDisponible" .. lote; m.Parent = mundo
	vacios[lote] = m -- se registra ya: si mientras se arma entra alguien a este lote, quitarVacio lo encuentra
	parte({ Name = "Piso", Size = Vector3.new(48, 1, 40), Position = o + Vector3.new(0, 0.5, -2), Color = rgb(200, 195, 185), Material = Enum.Material.Concrete }, m)
	parte({ Name = "Cuerpo", Size = Vector3.new(48, 13, 39), Position = o + Vector3.new(0, 6.5, -2.5), Color = rgb(230, 225, 240) }, m)
	parte({ Name = "Fachada", Size = Vector3.new(48, 13, 0.8), Position = o + Vector3.new(0, 6.5, 17.6), Color = rgb(150, 140, 175) }, m)
	for _, x in ipairs({ -15, 15 }) do
		local v = parte({ Name = "VentanalTapado", Size = Vector3.new(18, 6, 0.3), Position = o + Vector3.new(x, 6.5, 18.1), Color = rgb(245, 240, 220), Material = Enum.Material.Fabric }, m)
		letrero(v, "SE RENTA", rgb(200, 60, 60), nil, Enum.NormalId.Back) -- mira a la calle (+Z)
	end
	local puerta = parte({ Name = "Cortina", Size = Vector3.new(10, 8, 0.3), Position = o + Vector3.new(0, 5, 18.1), Color = rgb(120, 120, 130), Material = Enum.Material.Metal }, m)
	local cartel = parte({ Name = "Letrero", Size = Vector3.new(26, 3.4, 0.5), Position = o + Vector3.new(0, 14.8, 18.2), Color = rgb(46, 30, 96) }, m)
	letrero(cartel, "🏪 Local disponible", rgb(255, 210, 61), nil, Enum.NormalId.Back)
	-- letrero flotante: delante de la fachada (si queda dentro, las paredes lo tapan según el ángulo) y medido en
	-- pasos (escala), para que se lea igual de cerca y de lejos
	local b = Instance.new("BillboardGui"); b.Size = UDim2.new(16, 0, 2.6, 0); b.StudsOffsetWorldSpace = Vector3.new(0, 4.2, 3); b.MaxDistance = 90; b.LightInfluence = 0; b.Parent = puerta
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundColor3 = rgb(46, 30, 96); t.BackgroundTransparency = 0.15; t.TextColor3 = rgb(255, 255, 255)
	t.Font = Enum.Font.FredokaOne; t.TextScaled = true; t.Text = "Aquí abre la tienda de tu amigo · ¡invítalo!"; t.Parent = b
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = t
	if reservados[lote] or vacios[lote] ~= m then m:Destroy(); if vacios[lote] == m then vacios[lote] = nil end end
end
function Ciudad.quitarVacio(lote: number)
	reservados[lote] = true
	if vacios[lote] then vacios[lote]:Destroy(); vacios[lote] = nil end
end
function Ciudad.liberar(lote: number)
	reservados[lote] = nil
	Ciudad.ponerVacio(lote)
end

-- Zonas donde NO puede ir un edificio: alrededor de cada SpawnLocation (ahí aparece el jugador al entrar).
-- La versión 38 puso una torre encima del SpawnLocation y el jugador aparecía dentro de una pared.
local function libre(x: number, z: number, ancho: number, fondo: number): boolean
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("SpawnLocation") then
			local p = (d :: BasePart).Position
			if math.abs(p.X - x) < ancho / 2 + 14 and math.abs(p.Z - z) < fondo / 2 + 14 then return false end
		end
	end
	return true
end

local function armarMundo(f: Folder)
	local rnd = Random.new(20261212)
	-- Piso de toda la zona (para que no se vea el pasto plano de Roblox)
	parte({ Name = "PisoCiudad", Size = Vector3.new(620, 1, 420), Position = Vector3.new(0, -0.45, -30), Color = rgb(170, 172, 180), Material = Enum.Material.Pavement }, f)
	-- La calle con los 6 lotes
	for lote = 1, Ciudad.LOTES do
		local ok, err = pcall(Ciudad.construir, f, Ciudad.origen(lote), lote)
		if not ok then table.insert(Ciudad.diag.errores, "lote " .. lote .. ": " .. tostring(err)) end
		ok, err = pcall(Ciudad.ponerVacio, lote)
		if not ok then table.insert(Ciudad.diag.errores, "local disponible " .. lote .. ": " .. tostring(err)) end
	end
	local zCalle = Ciudad.origen(1).Z + 39
	local xFin = Ciudad.origen(Ciudad.LOTES).X + 35
	local xIni = Ciudad.origen(1).X - 35
	-- Avenidas en las dos esquinas (de arriba abajo), con banquetas
	for _, x in ipairs({ xIni - 9, xFin + 9 }) do
		parte({ Name = "Avenida", Size = Vector3.new(18, 0.4, 260), Position = Vector3.new(x, 0.2, zCalle - 20), Color = rgb(58, 58, 66), Material = Enum.Material.Asphalt }, f)
		for k = -12, 12 do parte({ Name = "Raya", Size = Vector3.new(0.35, 0.05, 4.5), Position = Vector3.new(x, 0.42, zCalle - 20 + k * 10), Color = rgb(255, 215, 80), CanCollide = false }, f) end
		for k = -2, 2 do parte({ Name = "Cebra", Size = Vector3.new(16, 0.06, 1.2), Position = Vector3.new(x, 0.43, zCalle - 10 + k * 2.2), Color = BLANCO, CanCollide = false }, f) end
	end
	-- Plaza con fuente, árboles y bancas al final de la calle (izquierda)
	local plaza = Vector3.new(xIni - 52, 0, zCalle)
	parte({ Name = "Plaza", Size = Vector3.new(66, 0.6, 90), Position = plaza + Vector3.new(0, 0.3, 0), Color = rgb(225, 215, 195), Material = Enum.Material.Brick }, f)
	local fu = parte({ Name = "Fuente", Size = Vector3.new(3, 18, 18), CFrame = CFrame.new(plaza + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(200, 200, 210), Material = Enum.Material.Marble }, f)
	fu.Shape = Enum.PartType.Cylinder
	local agua = parte({ Name = "Agua", Size = Vector3.new(0.6, 15, 15), CFrame = CFrame.new(plaza + Vector3.new(0, 3.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(80, 170, 230), Material = Enum.Material.Glass, Transparency = 0.25 }, f)
	agua.Shape = Enum.PartType.Cylinder
	local chorro = parte({ Name = "Chorro", Size = Vector3.new(1.2, 6, 1.2), Position = plaza + Vector3.new(0, 6, 0), Color = rgb(170, 220, 255), Material = Enum.Material.Neon, Transparency = 0.4, CanCollide = false }, f)
	local pe = Instance.new("ParticleEmitter"); pe.Rate = 40; pe.Lifetime = NumberRange.new(1, 1.6); pe.Speed = NumberRange.new(10, 14); pe.SpreadAngle = Vector2.new(15, 15)
	pe.Acceleration = Vector3.new(0, -30, 0); pe.Color = ColorSequence.new(rgb(200, 235, 255)); pe.Size = NumberSequence.new(0.6, 0.2); pe.Transparency = NumberSequence.new(0.2, 1); pe.Parent = chorro
	for _, d in ipairs({ { -22, -30 }, { 22, -30 }, { -22, 30 }, { 22, 30 }, { -26, 0 }, { 26, 0 } }) do arbol(f, plaza + Vector3.new(d[1], 0.6, d[2]), rnd) end
	for _, d in ipairs({ { 0, -14, 0 }, { 0, 14, math.pi }, { -14, 0, math.pi / 2 }, { 14, 0, -math.pi / 2 } }) do banca(f, CFrame.new(plaza + Vector3.new(d[1], 0.6, d[2])) * CFrame.Angles(0, d[3], 0)) end
	for _, d in ipairs({ { -10, -20 }, { 10, 20 } }) do farol(f, plaza + Vector3.new(d[1], 0.6, d[2]), Vector3.new(0, 0, 1)) end
	-- Centro comercial al final de la calle (derecha)
	local cc = Vector3.new(xFin + 50, 0, zCalle)
	parte({ Name = "CentroComercial", Size = Vector3.new(60, 26, 80), Position = cc + Vector3.new(0, 13, 0), Color = rgb(235, 235, 245), Material = Enum.Material.SmoothPlastic }, f)
	parte({ Name = "Vitral", Size = Vector3.new(0.6, 14, 50), Position = cc + Vector3.new(-30.2, 11, 0), Color = VIDRIO, Material = Enum.Material.Glass, Transparency = 0.15 }, f)
	local lcc = parte({ Name = "LetreroCC", Size = Vector3.new(0.8, 5, 34), Position = cc + Vector3.new(-30.6, 22, 0), Color = rgb(46, 30, 96) }, f)
	local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Left; g.PixelsPerStud = 20; g.Parent = lcc
	local tl = Instance.new("TextLabel"); tl.Size = UDim2.fromScale(1, 1); tl.BackgroundTransparency = 1; tl.TextScaled = true; tl.Font = Enum.Font.FredokaOne; tl.TextColor3 = rgb(255, 210, 61); tl.Text = "PLAZA CRIATURAS"; tl.Parent = g
	-- Edificios altos alrededor (atrás de las tiendas, atrás de los locales de enfrente y en las orillas)
	local COLORES = { rgb(205, 190, 175), rgb(170, 185, 205), rgb(220, 205, 190), rgb(150, 160, 180), rgb(190, 170, 200), rgb(230, 220, 205), rgb(140, 150, 165) }
	local function fila(z, x0, x1, fondoMin, fondoMax, altoMin, altoMax)
		local x = x0
		while x < x1 do
			local ancho = rnd:NextInteger(18, 30)
			local pos = Vector3.new(x + ancho / 2, 0, z + rnd:NextNumber(-3, 3))
			local fondo = rnd:NextInteger(fondoMin, fondoMax)
			local alto = rnd:NextInteger(altoMin, altoMax)
			local color = COLORES[rnd:NextInteger(1, #COLORES)]
			if libre(pos.X, pos.Z, ancho, fondo) then torre(f, pos, ancho - 1, fondo, alto, color, rnd) end
			x += ancho
		end
	end
	local zAtras = Ciudad.origen(1).Z - 88 -- se recorrió 10 para la Zona de coleccionistas más grande
	fila(zAtras, xIni - 120, xFin + 120, 18, 26, 30, 70)          -- atrás de las tiendas (deja lugar a la sala de juego)
	fila(zCalle + 46, xIni - 120, xFin + 120, 18, 26, 35, 85)      -- atrás de los locales de enfrente
	for _, x in ipairs({ xIni - 108, xFin + 108 }) do              -- orillas
		local z = zAtras + 14
		while z < zCalle + 40 do
			local fondo = rnd:NextInteger(18, 28)
			local ancho, alto, color = rnd:NextInteger(20, 28), rnd:NextInteger(30, 75), COLORES[rnd:NextInteger(1, #COLORES)]
			if libre(x, z + fondo / 2, ancho, fondo) then torre(f, Vector3.new(x, 0, z + fondo / 2), ancho, fondo - 1, alto, color, rnd) end
			z += fondo
		end
	end
end

-- Diagnóstico para el botón de Pruebas (qué tanto se armó, cuánto tardó y qué falló)
Ciudad.diag = { errores = {}, inicio = nil, fin = nil }
function Ciudad.mundo()
	if mundo then return end
	local f = Instance.new("Folder"); f.Name = "Mundo"; f.Parent = workspace
	mundo = f
	armando = true
	Ciudad.diag.inicio = os.clock()
	local ok, err = pcall(armarMundo, f)
	if not ok then table.insert(Ciudad.diag.errores, "ciudad: " .. tostring(err)); warn("[Ciudad] " .. tostring(err)) end
	armando = false
	-- un lote que ya tiene tienda nunca se queda con «local disponible» (pudo crearse mientras la tienda se armaba)
	for lote, m in pairs(vacios) do if reservados[lote] then m:Destroy(); vacios[lote] = nil end end
	Ciudad.diag.fin = os.clock()
	-- el celular espera a tener todas estas piezas antes de dejar entrar (portada); se marca SIEMPRE, aunque algo falle
	f:SetAttribute("Piezas", #f:GetDescendants())
	f:SetAttribute("Listo", true)
end
function Ciudad.diagnostico()
	local f = mundo
	local lotes, vac = 0, {}
	if f then
		for _, h in ipairs(f:GetChildren()) do
			if h.Name == "Ciudad" then lotes += 1 end
			local n = string.match(h.Name, "^LocalDisponible(%d+)$"); if n then table.insert(vac, tonumber(n)) end
		end
	end
	return {
		streaming = workspace.StreamingEnabled, activa = Ciudad.MUNDO_ACTIVO, existe = f ~= nil,
		listo = f and f:GetAttribute("Listo") or false, piezas = f and f:GetAttribute("Piezas") or 0, ahora = f and #f:GetDescendants() or 0,
		segundos = Ciudad.diag.inicio and ((Ciudad.diag.fin or os.clock()) - Ciudad.diag.inicio) or nil, terminada = Ciudad.diag.fin ~= nil,
		lotes = lotes, vacios = vac, errores = Ciudad.diag.errores,
	}
end

return Ciudad
