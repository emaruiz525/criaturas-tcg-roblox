--!nocheck
-- Música de fondo y efectos. Todas las pistas son de APM Music en la biblioteca con licencia de Roblox
-- (se pueden usar en cualquier experiencia). Cambia según dónde estás: tienda, Card Show o temporada navideña.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Musica = {}

local LISTAS = {
	tienda = {
		"rbxassetid://1840383905", -- Happy Shoppers (lounge)
		"rbxassetid://9046863253", -- Poolside (lo-fi)
		"rbxassetid://1845762662", -- Sunny Bunny (pop)
		"rbxassetid://9046862941", -- Sunset Chill (lo-fi)
		"rbxassetid://9047104411", -- Beach Cushions (relajada)
	},
	navidad = {
		"rbxassetid://1839945406", -- Jingle Bells (jazz)
		"rbxassetid://9038470423", -- Santa's Sleigh
		"rbxassetid://1842909673", -- Fun And Games (cascabeles)
		"rbxassetid://9046753811", -- Sleigh Ride
	},
	show = {
		"rbxassetid://1842174239", -- Game Show (animada)
		"rbxassetid://1841067510", -- Sunshine People (jazz-house)
		"rbxassetid://1841067564", -- Disco Fever
	},
}
local EFECTOS = {
	god = "rbxassetid://1839997904", -- Roll Reveal
	nota = "rbxassetid://1839997929", -- Correct Answer (al revelar la calificación)
}
local VOLUMEN_BASE = 0.32
local VOLUMEN = VOLUMEN_BASE
local factorEfectos = 1 -- ⚙️ Ajustes (7.12): 0 a 1

local grupo = Instance.new("SoundGroup"); grupo.Name = "Musica"; grupo.Volume = 1; grupo.Parent = SoundService
local sonido = Instance.new("Sound"); sonido.Name = "Fondo"; sonido.Volume = VOLUMEN; sonido.SoundGroup = grupo; sonido.Looped = true; sonido.Parent = SoundService
local CAMBIO_SEG = 180 -- cada canción se repite en loop y a los ~3 minutos pasa a la siguiente
local inicioPista = 0
local contexto, navidad, silencio = "tienda", false, false
local indice = {}

local function lista()
	if contexto == "show" then return LISTAS.show end
	if navidad then
		-- en temporada: alterna navideñas con las de la tienda
		local l = {}
		for i = 1, math.max(#LISTAS.navidad, #LISTAS.tienda) do
			if LISTAS.navidad[i] then table.insert(l, LISTAS.navidad[i]) end
			if LISTAS.tienda[i] then table.insert(l, LISTAS.tienda[i]) end
		end
		return l
	end
	return LISTAS.tienda
end

local function siguiente()
	if silencio then return end
	local l = lista()
	local k = (indice[contexto] or math.random(0, #l - 1)) % #l + 1
	indice[contexto] = k
	sonido.SoundId = l[k]
	sonido.TimePosition = 0
	sonido.Volume = 0
	sonido:Play()
	inicioPista = os.clock()
	TweenService:Create(sonido, TweenInfo.new(1.5), { Volume = VOLUMEN }):Play()
end
-- Vigilante: la música nunca se queda callada (si una pista no carga o algo la detiene, vuelve a sonar)
task.spawn(function()
	while true do
		task.wait(2)
		if not silencio and sonido.SoundId ~= "" then
			local cargo = sonido.IsLoaded
			if os.clock() - inicioPista > 12 and not cargo then siguiente() -- esa pista no cargó: la siguiente
			elseif os.clock() - inicioPista > CAMBIO_SEG and cargo then
				local t = TweenService:Create(sonido, TweenInfo.new(1.2), { Volume = 0 }); t:Play(); t.Completed:Wait()
				if not silencio then siguiente() end
			elseif not sonido.IsPlaying then sonido:Play() end
		end
	end
end)

function Musica.iniciar(esNavidad)
	navidad = esNavidad == true
	siguiente()
end
function Musica.temporada(esNavidad)
	if navidad == (esNavidad == true) then return end
	navidad = esNavidad == true
	if contexto == "tienda" then siguiente() end
end
-- "tienda" o "show"
function Musica.contexto(c)
	if c == contexto then return end
	contexto = c
	local t = TweenService:Create(sonido, TweenInfo.new(0.8), { Volume = 0 })
	t:Play()
	t.Completed:Once(siguiente)
end
function Musica.silenciar(si)
	silencio = si
	if si then sonido:Stop() else siguiente() end
end
function Musica.callada() return silencio end
function Musica.efecto(cual)
	local id = EFECTOS[cual]
	if not id then return end
	if factorEfectos <= 0 then return end
	local s = Instance.new("Sound"); s.SoundId = id; s.Volume = 0.6 * factorEfectos; s.Parent = SoundService
	s:Play()
	s.Ended:Once(function() s:Destroy() end)
	task.delay(15, function() if s.Parent then s:Destroy() end end)
end

-- ⚙️ Ajustes: música y efectos de 0 a 10 (0 = apagado)
function Musica.volumenes(musica, efectos)
	musica = math.clamp(tonumber(musica) or 10, 0, 10); efectos = math.clamp(tonumber(efectos) or 10, 0, 10)
	VOLUMEN = VOLUMEN_BASE * musica / 10
	factorEfectos = efectos / 10
	if musica <= 0 then
		if not silencio then Musica.silenciar(true) end
	else
		if silencio then Musica.silenciar(false) else sonido.Volume = VOLUMEN end
	end
end

return Musica
