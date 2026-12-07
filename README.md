# Criaturas TCG · versión Roblox

Versión de Roblox del juego de tienda de cartas. La versión web y celular vive en `criaturas-tcg`.

| Carpeta | Qué tiene |
|---|---|
| `src/server/` | Servidor: dinero, cartas, sobres, guardado (DataStore) y anti-trampas |
| `src/client/` | Cliente: pantallas (ScreenGui), cámara y controles |
| `src/shared/` | Código y datos compartidos |
| `src/shared/Datos/` | Cartas convertidas desde la versión web (no editar a mano) |
| `herramientas/` | Conversión de datos, subida de imágenes y publicación |
| `docs/` | Plan y decisiones |

Flujo: código en Luau → `rojo build -o CriaturasTCG.rbxl` → publicación con la API de Open Cloud.
Para probar en vivo: Roblox Studio + plugin de Rojo (`rojo serve`) o el servidor MCP de Studio.
