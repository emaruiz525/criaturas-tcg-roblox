--!strict
-- Color de cada calificación (30 dic). UN solo lugar para todo el juego: vitrinas, colección, álbum, paquete y Card Show.
-- Como las cápsulas de la vida real, que se reconocen de lejos por el color de su etiqueta. Son colores nuestros:
--   10 rojo con filo dorado · 9 morado · 8 azul · 7 verde · 6 o menos gris
local Grados = {}
Grados.ORO = Color3.fromRGB(255, 210, 61)
function Grados.color(n: number): Color3
	if n >= 10 then return Color3.fromRGB(222, 32, 48) end
	if n >= 9 then return Color3.fromRGB(140, 74, 232) end
	if n >= 8 then return Color3.fromRGB(36, 122, 232) end
	if n >= 7 then return Color3.fromRGB(28, 158, 92) end
	return Color3.fromRGB(112, 110, 136)
end
-- El mismo color, más claro: para letras sobre fondo oscuro
function Grados.claro(n: number): Color3
	return Grados.color(n):Lerp(Color3.new(1, 1, 1), 0.45)
end
return Grados
