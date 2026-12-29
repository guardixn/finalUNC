--!strict
local Kit = require(script.Parent.Parent.Kit)
local Parts = require(script.Parent.Parts)
local Scenery = require(script.Parent.Parent.Scenery)

local Tile: number = 90
local Wood: Color3 = Color3.fromRGB(150, 98, 58)
local Copper: Color3 = Color3.fromRGB(206, 122, 74)
local Jars: {Color3} = {
    Color3.fromRGB(236, 214, 168),
    Color3.fromRGB(190, 74, 62),
    Color3.fromRGB(120, 78, 52),
    Color3.fromRGB(232, 184, 88),
    Color3.fromRGB(150, 172, 98)
}

local function AddTiles(Back: Instance): ()
    for X = Tile, Kit.Width, Tile do
        Kit.Frame(Back, X, 0, 5, Kit.Height, Kit.Colors.White, 2).BackgroundTransparency = 0.62
    end

    for Y = Tile, Kit.Height, Tile do
        Kit.Frame(Back, 0, Y, Kit.Width, 5, Kit.Colors.White, 2).BackgroundTransparency = 0.62
    end
end

local function AddPan(Back: Instance, X: number, Size: number): ()
    Kit.Frame(Back, X - 5, 44, 10, 74, Color3.fromRGB(70, 48, 40), 4)
    Kit.Round(Kit.Frame(Back, X - Size / 2, 112, Size, Size, Copper, 4), Size / 2)
    Kit.Round(
        Kit.Frame(Back, X - Size / 2 + 12, 124, Size - 24, Size - 24, Copper:Lerp(Color3.new(), 0.25), 5),
        Size / 2
    )
end

local function AddShelf(Back: Instance, X: number, First: number): ()
    Kit.Frame(Back, X, 330, 420, 20, Wood, 4)
    Kit.Frame(Back, X, 350, 420, 10, Color3.new(), 3).BackgroundTransparency = 0.75
    for Index = 0, 4 do
        local Height: number = 92 + (Index + First) % 3 * 22
        local Jar: Frame =
            Kit.Frame(Back, X + 16 + Index * 80, 330 - Height, 62, Height, Color3.fromRGB(226, 240, 240), 4)
        Kit.Round(Jar, 12)
        Kit.Round(Kit.Frame(Jar, 5, 30, 52, Height - 36, Jars[(Index + First) % #Jars + 1], 2), 9)
        Kit.Round(Kit.Frame(Jar, -3, -8, 68, 20, Wood:Lerp(Color3.new(), 0.2), 3), 6)
    end
end

local function Paint(Back: Frame): Parts.Animate?
    Parts.Wall(Back, Color3.fromRGB(150, 206, 188), Color3.fromRGB(88, 148, 138))
    AddTiles(Back)
    Kit.Glow(Back, 720, 220, 620, Color3.fromRGB(255, 226, 170), 0.5, 3)
    Kit.Frame(Back, 0, 36, Kit.Width, 12, Color3.fromRGB(70, 48, 40), 5)
    AddShelf(Back, 20, 0)
    AddShelf(Back, 1000, 2)
    AddPan(Back, 520, 116)
    AddPan(Back, 930, 104)

    return nil
end

local function Furnish(Room: Instance, Store: Instance): ()
    Parts.Counter(Room, Color3.fromRGB(196, 142, 92), Color3.fromRGB(238, 232, 218), Color3.fromRGB(190, 74, 62))
    Scenery.Prop(Room, Store, "SoupPot", CFrame.new(3.5, -0.36, -2.2) * CFrame.Angles(0, -0.3, 0), 0.5)
    Scenery.Prop(Room, Store, "CookieJar", CFrame.new(-3.4, -0.55, -2.3), 0.4)
    Scenery.Block(
        Room,
        Vector3.new(1.9, 0.1, 1.2),
        CFrame.new(-1, -1.25, -2.8) * CFrame.Angles(0, 0.15, 0),
        Wood,
        Enum.Material.Wood
    )
end

return {
    Accent = Color3.fromRGB(200, 84, 62),
    Dark = Color3.fromRGB(40, 92, 88),
    Eye = 0.95,
    Zoom = 1.04,
    Lift = 0.45,
    Paint = Paint,
    Furnish = Furnish
} :: Parts.Look