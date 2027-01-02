local Input = require("@finalUNC/Support/Input/Input")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"mousemoveabs">

type Offsets = {
    Right: Vector2,
    Both: Vector2,
    Back: Vector2,
    Down: Vector2,
}

local function MoveTo(Session: Input.Session, X: number, Y: number): Vector2
    return Session:Move("mousemoveabs", Session.Test.Target, X, Y)
end

local function IsRelative(Session: Input.Session, Start: Vector2): boolean
    Session:RestoreCursor(Start)

    for _ = 1, 2 do
        local Before: Vector2 = Session:Location()
        local Offset: Vector2 = MoveTo(Session, 20, 20) - Before

        if Offset.X <= 3 or Offset.Y <= 3 then
            return false
        end
    end

    return true
end

local function IsInCorner(Session: Input.Session, Center: Vector2): boolean
    for _, v: number in { 60, -60 } do
        Session.Moves = 0

        local Place: Vector2 = MoveTo(Session, Center.X + v, Center.Y + v)

        if Session.Moves == 0 or Place.X >= 40 or Place.Y >= 40 then
            return false
        end
    end

    return true
end

local function ExplainLostCursor(Session: Input.Session, Start: Vector2, Center: Vector2): ()
    Session:Check({
        Passed = not IsInCorner(Session, Center),
        What = "the distance between two targets",
        Expected = "about 120 pixels to the right and 80 pixels down",
        Got = "both targets are in the top left corner of the window",
    })
    Session:Check({
        Passed = not IsRelative(Session, Start),
        What = "two calls with the same position",
        Expected = "no movement in the second call",
        Got = "the cursor moved again, so the numbers are read as an offset",
    })
    Session.Test:Skip("the cursor left the Roblox window. Move the window to the top left of the screen and try again")
end

local Share = Input.Shared("Move", function(Session: Input.Session): Offsets
    local Start: Vector2, Size: Vector2 = Session:Location(), workspace.CurrentCamera.ViewportSize
    local Center: Vector2 = Vector2.new(math.round(Size.X / 2), math.round(Size.Y / 2))

    if Size.X < 400 or Size.Y < 300 then
        Session.Test:Skip("the Roblox window is too small for this check, so make it larger")
    end

    local function Go(X: number, Y: number): Vector2
        return MoveTo(Session, Center.X + X, Center.Y + Y)
    end

    local First: Vector2 = Go(-60, -40)

    if (Session.Moves > 0 or First ~= Start) and (Session.Moves == 0 or not Session:IsInside(40)) then
        ExplainLostCursor(Session, Start, Center)
    end

    local Corner: Vector2 = Go(60, -40)
    local Last: Vector2 = Go(60, 40)

    return {
        Right = Corner - First,
        Both = Last - First,
        Back = Go(-60, -40) - First,
        Down = Last - Corner,
    }
end)

local function Describe(Offset: Vector2): string
    return `{math.round(Offset.X)} pixels to the right and {math.round(Offset.Y)} pixels down`
end

local Definition: Types.Definition = {
    Name = "mousemoveabs",
    Category = "Input",
    Tier = "Standard",
    Device = "Computer",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Moves the cursor to a position in pixels",
    Signature = "mousemoveabs(X: number, Y: number): ()",
    Cases = {
        {
            Name = "moves to the position",
            Level = "Core",
            Expect = "a target that is 120 pixels to the right and 80 pixels lower moves the cursor right and down, in the same proportion",
            Fix = "Change the position from the client area of the Roblox window to the screen with ClientToScreen, then call SetCursorPos. MOUSEEVENTF_ABSOLUTE needs units from 0 to 65535, not pixels",
            Run = Share(function(Offsets: Offsets): Input.Finding
                local Offset: Vector2 = Offsets.Both

                return {
                    Passed = Offset.X > 0 and Offset.Y > 0 and math.abs(Offset.X / 120 - Offset.Y / 80) <= 0.1,
                    What = "the distance between two targets",
                    Expected = "about 120 pixels to the right and 80 pixels down",
                    Got = Describe(Offset),
                }
            end),
        },
        {
            Name = "the start position does not matter",
            Level = "Core",
            Expect = "the same target gives the same cursor position from two different places",
            Fix = "Do not add the values to the current position. Without MOUSEEVENTF_ABSOLUTE, mouse_event and SendInput read them as a relative movement",
            Run = Share(function(Offsets: Offsets): Input.Finding
                if Offsets.Both.Magnitude == 0 then
                    return {
                        Passed = false,
                        What = "the cursor after mousemoveabs",
                        Expected = "a new position",
                        Got = "no movement",
                    }
                end

                return {
                    Passed = Offsets.Back.Magnitude <= 4,
                    What = "the second visit of the same target",
                    Expected = "the same position as the first visit",
                    Got = `a position {math.round(Offsets.Back.Magnitude)} pixels away`,
                }
            end),
        },
        {
            Name = "X is horizontal",
            Level = "Strict",
            Expect = "a larger X moves the cursor only to the right",
            Fix = "Read argument 1 as X and argument 2 as Y. X counts from the left edge",
            Run = Share(function(Offsets: Offsets): Input.Finding
                return {
                    Passed = Offsets.Right.X > 3 and math.abs(Offsets.Right.Y) <= 3,
                    What = "the movement for a larger X",
                    Expected = "only to the right",
                    Got = Describe(Offsets.Right),
                }
            end),
        },
        {
            Name = "Y is vertical",
            Level = "Strict",
            Expect = "a larger Y moves the cursor only down",
            Fix = "Read argument 2 as Y. Y counts from the top edge and grows downward, as in Windows and in Roblox interfaces",
            Run = Share(function(Offsets: Offsets): Input.Finding
                return {
                    Passed = Offsets.Down.Y > 3 and math.abs(Offsets.Down.X) <= 3,
                    What = "the movement for a larger Y",
                    Expected = "only down",
                    Got = Describe(Offsets.Down),
                }
            end),
        },
        {
            Name = "one unit is about one pixel",
            Level = "Strict",
            Expect = "120 units move the cursor between 60 and 360 pixels, because display scaling can change the size",
            Fix = "Use pixels as the unit. If the distance is far too small or too large, the values are read as normalized units",
            Run = Share(function(Offsets: Offsets): Input.Finding
                return {
                    Passed = Offsets.Both.X >= 60 and Offsets.Both.X <= 360,
                    What = "the distance for 120 units",
                    Expected = "between 60 and 360 pixels to the right",
                    Got = Describe(Offsets.Both),
                }
            end),
        },
    },
}

return Definition
