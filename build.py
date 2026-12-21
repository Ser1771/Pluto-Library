"""
Bundles all modular Luau files under src/ into Library.lua (Pluto Library v2.0)
ready for Roblox Studio, executors, Wally/Rojo, or loadstring().
"""

from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent
SRC = ROOT / "src"
DIST = ROOT / "Library.lua"

MODULES = [
    "core/Services",
    "core/Context",
    "core/Maid",
    "core/Util",
    "core/Input",
    "theme/Theme",
    "anim/Animator",
    "render/Create",
    "render/Icons",
    "render/Primitives",
    "render/Screen",
    "overlay/Popup",
    "overlay/Tooltip",
    "overlay/Cursor",
    "overlay/Notify",
    "overlay/Dialog",
    "overlay/Loading",
    "elements/KeyPicker",
    "elements/ColorPicker",
    "elements/Settings",
    "elements/Addons",
    "elements/Toggle",
    "elements/Button",
    "elements/Slider",
    "elements/Input",
    "elements/Dropdown",
    "elements/Label",
    "elements/Media",
    "elements/ProgressBar",
    "elements/Segmented",
    "elements/List",
    "containers/DependencyBox",
    "containers/Groupbox",
    "containers/Tabbox",
    "containers/ModuleCard",
    "containers/Section",
    "containers/BaseContainer",
    "window/Drag",
    "window/Tab",
    "features/SettingsTab",
    "window/Window",
    "features/Search",
    "features/HUD",
    "features/KeybindList",
    "features/PlutoLoading",
    "features/DraggableLabel",
    "features/Floats",
    "features/MobileToggle",
    "features/Config",
    "features/Presets",
    "init",
]

HEADER = """--!nocheck
--[[
    Pluto Library v2.0.0
    Cosmic-midnight modular Roblox UI library.
    Auto-bundled from src/ via build.py — edit modules in src/ and rebuild.
]]

local __MODULES: { [string]: () -> any } = {}
local __CACHE: { [string]: any } = {}

local function __require(Name: string): any
    local Cached = __CACHE[Name]
    if Cached ~= nil then
        return Cached
    end
    local Loader = __MODULES[Name]
    assert(Loader, "[Pluto] unknown module: " .. tostring(Name))
    local Result = Loader()
    __CACHE[Name] = Result
    return Result
end
"""

REQUIRE_RE = re.compile(r'\brequire\s*\(\s*"([^"]+)"\s*\)')


def main() -> None:
    parts = [HEADER]
    for mod in MODULES:
        path = SRC / f"{mod}.lua"
        if not path.exists():
            raise FileNotFoundError(f"Missing module: {path}")
        source = path.read_text(encoding="utf-8")
        source = REQUIRE_RE.sub(r'__require("\1")', source)
        indented = "\n".join("    " + line if line else "" for line in source.splitlines())
        parts.append(f'__MODULES["{mod}"] = function()\n{indented}\nend\n')

    parts.append('return __require("init")\n')
    DIST.write_text("\n".join(parts), encoding="utf-8")
    lines = DIST.read_text(encoding="utf-8").count("\n")
    print(f"Built {DIST} ({lines} lines, {DIST.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
