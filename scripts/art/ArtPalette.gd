class_name ArtPalette
extends RefCounted

## Supercell Clash Royale-inspired vibrant sunlit color palette for Crown Lane Clash.
## Strict compliance with PRD Section 6.3 constants and team color helpers.

# --- Arena Ground & Terrain ---
const GRASS_LIGHT: Color = Color("#7EC850")
const GRASS_DARK: Color = Color("#6EB642")
const GRASS_TUFTS: Color = Color("#5A9E34")
const GRASS_SUNLIT: Color = Color("#97DC65")
const LANE_PATH: Color = Color("#E0C98F")
const LANE_PATH_EDGE: Color = Color("#C2A66B")
const LANE_PATH_LIGHT: Color = Color("#EFE0B6")
const LANE_GROOVE: Color = Color("#B09257")

# --- Arena Walls & Stonework ---
const STONE_WALL: Color = Color("#6B635B")
const STONE_WALL_HIGHLIGHT: Color = Color("#8D847B")
const STONE_WALL_DARK: Color = Color("#4B443E")
const STONE_LIGHT: Color = Color("#B8B2A6")
const STONE_MID: Color = Color("#8F887D")
const STONE_DARK: Color = Color("#5E5850")
const FOLIAGE_LIGHT: Color = Color("#55B343")
const FOLIAGE_MID: Color = Color("#3A8E34")
const FOLIAGE_DARK: Color = Color("#246324")

# --- River & Wooden Bridges ---
const RIVER_DEEP: Color = Color("#1B9AAA")
const RIVER_MID: Color = Color("#2EC4D6")
const RIVER_LIGHT: Color = Color("#5ADDF0")
const RIVER_FOAM: Color = Color("#BDF4FA")
const BRIDGE_WOOD: Color = Color("#B5753C")
const BRIDGE_LIGHT: Color = Color("#D69658")
const BRIDGE_DARK: Color = Color("#7A4920")
const BRIDGE_ROPE: Color = Color("#D8B884")

# --- Factions: Royal Blue (Player) vs Fiery Crimson Red (AI) ---
const BLUE_PRIMARY: Color = Color("#2B8CFF")
const BLUE_LIGHT: Color = Color("#68B5FF")
const BLUE_DARK: Color = Color("#1553A8")
const BLUE_ACCENT: Color = Color("#A8DCFF")

const RED_PRIMARY: Color = Color("#F04438")
const RED_LIGHT: Color = Color("#FF7A70")
const RED_DARK: Color = Color("#9E1C16")
const RED_ACCENT: Color = Color("#FFB8B0")

# --- Gold, Crowns, Elixir & UI Accents ---
const GOLD_BRIGHT: Color = Color("#FFE047")
const GOLD_MID: Color = Color("#F5A623")
const GOLD_DARK: Color = Color("#A86008")
const GOLD_SHINE: Color = Color("#FFF7BD")

const ELIXIR_BRIGHT: Color = Color("#F266FF")
const ELIXIR_MID: Color = Color("#C82CE8")
const ELIXIR_DARK: Color = Color("#6B1285")
const ELIXIR_SHINE: Color = Color("#FFD6FF")

const GREEN_PLAY: Color = Color("#46C93A")
const GREEN_LIGHT: Color = Color("#7CE86A")
const GREEN_DARK: Color = Color("#247E1E")
const GRAY_BTN: Color = Color("#6E7D96")

# --- Outlines, Shadows & Panels ---
const OUTLINE_INK: Color = Color("#1B1410")
const OUTLINE_PLUM: Color = Color("#261B2E")
const SHADOW_GROUND: Color = Color(0.11, 0.14, 0.22, 0.30)
const PANEL_BG: Color = Color("#1E283B")
const PANEL_BG_DARK: Color = Color("#131B29")
const PANEL_BORDER: Color = Color("#496085")
const DOCK_BG: Color = Color("#192233")

# --- Deploy Zones & Reticles ---
const DEPLOY_VALID_FILL: Color = Color(0.28, 0.78, 1.0, 0.22)
const DEPLOY_VALID_BORDER: Color = Color(0.60, 0.92, 1.0, 0.78)
const DEPLOY_INVALID_FILL: Color = Color(0.98, 0.26, 0.24, 0.28)
const FIREBALL_RETICLE: Color = Color(1.0, 0.42, 0.12, 0.85)
const FIREBALL_RETICLE_FILL: Color = Color(1.0, 0.36, 0.08, 0.22)

# --- Character & VFX Materials ---
const SKIN_LIGHT: Color = Color("#FFD3AD")
const SKIN_SHADE: Color = Color("#E2A478")
const GOBLIN_SKIN: Color = Color("#5FD44A")
const GOBLIN_SHADE: Color = Color("#379929")
const BONE_WHITE: Color = Color("#F5F0E1")
const BONE_SHADE: Color = Color("#C9C0AA")
const STEEL_LIGHT: Color = Color("#E4EDF5")
const STEEL_MID: Color = Color("#A2B3C4")
const STEEL_DARK: Color = Color("#5D6B7A")
const LEATHER_MID: Color = Color("#8C542B")
const LEATHER_DARK: Color = Color("#593218")
const HAIR_GOLD: Color = Color("#FFCE44")
const HAIR_GINGER: Color = Color("#D96B27")
const HAIR_BROWN: Color = Color("#6B3B1E")
const BOMB_DARK: Color = Color("#2C2A35")
const BOMB_MID: Color = Color("#494657")
const FIRE_CORE: Color = Color("#FFF9C4")
const FIRE_YELLOW: Color = Color("#FFD036")
const FIRE_ORANGE: Color = Color("#FF6D1A")
const FIRE_RED: Color = Color("#E02819")
const SMOKE_LIGHT: Color = Color("#EDE8E1")
const SMOKE_DARK: Color = Color("#ABA298")

const TEAM_BLUE: int = 0
const TEAM_RED: int = 1


static func get_team_primary(team: int) -> Color:
	return BLUE_PRIMARY if team == TEAM_BLUE else RED_PRIMARY


static func get_team_light(team: int) -> Color:
	return BLUE_LIGHT if team == TEAM_BLUE else RED_LIGHT


static func get_team_dark(team: int) -> Color:
	return BLUE_DARK if team == TEAM_BLUE else RED_DARK


static func get_team_accent(team: int) -> Color:
	return BLUE_ACCENT if team == TEAM_BLUE else RED_ACCENT


static func lighten(c: Color, amount: float) -> Color:
	return c.lightened(clampf(amount, 0.0, 1.0))


static func darken(c: Color, amount: float) -> Color:
	return c.darkened(clampf(amount, 0.0, 1.0))


static func with_alpha(c: Color, alpha: float) -> Color:
	return Color(c.r, c.g, c.b, clampf(alpha, 0.0, 1.0))


static func blend(a: Color, b: Color, weight: float) -> Color:
	return a.lerp(b, clampf(weight, 0.0, 1.0))
