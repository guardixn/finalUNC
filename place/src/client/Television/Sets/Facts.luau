--!strict
local Kit = require(script.Parent.Parent.Kit)
local Parts = require(script.Parent.Parts)
local Scenery = require(script.Parent.Parent.Scenery)

local Board: Color3 = Color3.fromRGB(84, 52, 34)
local Spines: {Color3} = {
    Color3.fromRGB(132, 52, 48),
    Color3.fromRGB(44, 84, 92),
    Color3.fromRGB(176, 128, 58),
    Color3.fromRGB(62, 74, 118),
    Color3.fromRGB(82, 104, 66),
    Color3.fromRGB(110, 70, 100)
}
local Shelves: {number} = {190, 366, 542}
local WindowLeft: number = 900
local WindowSize: number = 330

local function AddBooks(Back: Instance): ()
    local Dice: Random = Random.new(12)
    for Row: number, Y: number in Shelves do
        local X: number = 14
        while X < Kit.Width - 30 do
            local Width: number, Height: number = Dice:NextInteger(26, 50), Dice:NextInteger(86, 142)
            if Row < 3 and X + Width > WindowLeft - 20 and X < WindowLeft + WindowSize + 20 then
                X = WindowLeft + WindowSize + 24
                continue
            end

            local Color: Color3 = Spines[Dice:NextInteger(1, #Spines)]:Lerp(Color3.new(), Dice:NextNumber(0.1, 0.4))
            local Book: Frame = Kit.Frame(Back, X, Y - Height, Width, Height, Color, 2)
            Kit.Frame(Book, 0, 16, Width, 5, Kit.Colors.Amber, 2).BackgroundTransparency = 0.5
            X += Width + (Dice:NextNumber() < 0.12 and Dice:NextInteger(20, 70) or 3)
        end

        Kit.Frame(Back, 0, Y, Kit.Width, 18, Board, 3)
        Kit.Frame(Back, 0, Y + 18, Kit.Width, 10, Color3.new(), 2).BackgroundTransparency = 0.6
    end
end

local function AddWindow(Back: Instance): ()
    local Frame: Frame = Kit.Frame(Back, WindowLeft, 30, WindowSize, WindowSize, Board, 4)
    Kit.Round(Frame, WindowSize / 2)
    local Glass: Frame = Kit.Frame(Frame, 18, 18, WindowSize - 36, WindowSize - 36, Kit.Colors.White, 2)
    Kit.Round(Glass, WindowSize / 2)
    Kit.Shade(Glass, Color3.fromRGB(18, 30, 74), Color3.fromRGB(86, 96, 160), 90)
    Kit.Disc(Glass, 74, Color3.fromRGB(246, 240, 214), 0, 2).Position = UDim2.fromOffset(170, 50)

    local Dice: Random = Random.new(4)
    for _ = 1, 16 do
        local Star: ImageLabel = Kit.Disc(Glass, Dice:NextNumber(3, 6), Kit.Colors.White, 0.2, 2)
        Star.Position = UDim2.fromOffset(Dice:NextNumber(50, 240), Dice:NextNumber(40, 230))
    end

    Kit.Frame(Frame, WindowSize / 2 - 6, 10, 12, WindowSize - 20, Board, 3)
    Kit.Frame(Frame, 10, WindowSize / 2 - 6, WindowSize - 20, 12, Board, 3)
end

local function Paint(Back: Frame): Parts.Animate?
    Parts.Wall(Back, Color3.fromRGB(58, 38, 34), Color3.fromRGB(26, 18, 26))
    AddBooks(Back)
    AddWindow(Back)
    Kit.Glow(Back, 300, 320, 520, Kit.Colors.Amber, 0.42, 5)

    return nil
end

local function Furnish(Room: Instance, Store: Instance): ()
    Parts.Counter(Room, Color3.fromRGB(116, 72, 44), Color3.fromRGB(70, 42, 30), Color3.fromRGB(196, 146, 74))
    for Index: number, v: Color3 in {Spines[1], Spines[2], Spines[3]} do
        local Turn: CFrame = CFrame.new(3.1, -1.44 + Index * 0.3, -2.4) * CFrame.Angles(0, Index * 0.35, 0)
        Scenery.Block(Room, Vector3.new(1.7, 0.28, 1.2), Turn, v)
        Scenery.Block(
            Room,
            Vector3.new(1.62, 0.2, 1.22),
            Turn * CFrame.new(0.06, 0, -0.02),
            Color3.fromRGB(238, 228, 204)
        )
    end

    Scenery.Prop(Room, Store, "Globe", CFrame.new(-3.1, -0.62, -2.3), 0.34)
end

return {
    Accent = Color3.fromRGB(196, 124, 40),
    Dark = Color3.fromRGB(66, 38, 28),
    Eye = 0.95,
    Zoom = 1.04,
    Lift = 0.35,
    Paint = Paint,
    Furnish = Furnish
} :: Parts.Look