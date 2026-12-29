local Input = require("@finalUNC/Support/Input")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"mousemoveabs">

local function IsRelative(Session: any, Target: any, Start: any): boolean
    Session:RestoreCursor(Start)

    for _ = 1, 2 do
        local Before = Session:Location()
        local Offset = Session:Move("mousemoveabs", Target, 20, 20) - Before

        if Offset.X <= 3 or Offset.Y <= 3 then
            return false
        end
    end

    return true
end

local function IsInCorner(Session: any, Target: any, Center: any): boolean
    for _, v: number in { 60, -60 } do
        Session.Moves = 0

        local Place = Session:Move("mousemoveabs", Target, Center.X + v, Center.Y + v)

        if Session.Moves == 0 or Place.X >= 40 or Place.Y >= 40 then
            return false
        end
    end

    return true
end

local Share = Input.Shared("Move", {}, function(Session: any): any
    local Test: Test, Start, Size = Session.Test, Session:Location(), workspace.CurrentCamera.ViewportSize
    local Center = Vector2.new(math.round(Size.X / 2), math.round(Size.Y / 2))

    if Size.X < 400 or Size.Y < 300 then
        Test:Skip("the Roblox window is too small for this check, so make it larger")
    end

    local function Go(X: number, Y: number): any
        return Session:Move("mousemoveabs", Test.Target, Center.X + X, Center.Y + Y)
    end

    local First = Go(-60, -40)

    if (Session.Moves > 0 or First ~= Start) and (Session.Moves == 0 or not Session:IsInside(40)) then
        Session:Check(
            not IsInCorner(Session, Test.Target, Center),
            "the distance between two targets",
            "about 120 pixels to the right and 80 pixels down",
            "both targets are in the top left corner of the window"
        )
        Session:Check(
            not IsRelative(Session, Test.Target, Start),
            "two calls with the same position",
            "no movement in the second call",
            "the cursor moved again, so the numbers are read as an offset"
        )
        Test:Skip("the cursor left the Roblox window. Move the window to the top left of the screen and try again")
    end

    return {
        Right = Go(0, -40) - First,
        Both = Go(60, 40) - First,
        Back = Go(-60, -40) - First,
        Down = Go(-60, 20) - First,
    }
end)

local function Describe(Offset: any): string
    return `{math.round(Offset.X)} pixels to the right and {math.round(Offset.Y)} pixels down`
end

local function CheckAxis(Name: string, Along: string, Across: string, What: string): (any) -> ()
    return Share(function(Offsets: any): ...any
        local Offset: any = Offsets[Name]

        return Offset[Along] > 3 and math.abs(Offset[Across]) <= 3,
            What,
            Name == "Right" and "only to the right" or "only down",
            Describe(Offset)
    end)
end

local Definition: Types.Definition = {
    Name = "mousemoveabs",
    Category = "Input",
    Tier = "Standard",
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
            Run = Share(function(Offsets: any): ...any
                local Offset: any = Offsets.Both

                return Offset.X > 0 and Offset.Y > 0 and math.abs(Offset.X / 120 - Offset.Y / 80) <= 0.1,
                    "the distance between two targets",
                    "about 120 pixels to the right and 80 pixels down",
                    Describe(Offset)
            end),
        },
        {
            Name = "the start position does not matter",
            Level = "Core",
            Expect = "the same target gives the same cursor position from two different places",
            Fix = "Do not add the values to the current position. Without MOUSEEVENTF_ABSOLUTE, mouse_event and SendInput read them as a relative movement",
            Run = Share(function(Offsets: any): ...any
                if Offsets.Both.Magnitude == 0 then
                    return false, "the cursor after mousemoveabs", "a new position", "no movement"
                end

                return Offsets.Back.Magnitude <= 4,
                    "the second visit of the same target",
                    "the same position as the first visit",
                    `a position {math.round(Offsets.Back.Magnitude)} pixels away`
            end),
        },
        {
            Name = "X is horizontal",
            Level = "Strict",
            Expect = "a larger X moves the cursor only to the right",
            Fix = "Read argument 1 as X and argument 2 as Y. X counts from the left edge",
            Run = CheckAxis("Right", "X", "Y", "the movement for a larger X"),
        },
        {
            Name = "Y is vertical",
            Level = "Strict",
            Expect = "a larger Y moves the cursor only down",
            Fix = "Read argument 2 as Y. Y counts from the top edge and grows downward, as in Windows and in Roblox interfaces",
            Run = CheckAxis("Down", "Y", "X", "the movement for a larger Y"),
        },
        {
            Name = "one unit is about one pixel",
            Level = "Strict",
            Expect = "120 units move the cursor between 60 and 360 pixels, because display scaling can change the size",
            Fix = "Use pixels as the unit. If the distance is far too small or too large, the values are read as normalized units",
            Run = Share(function(Offsets: any): ...any
                local X: number = Offsets.Both.X

                return X >= 60 and X <= 360,
                    "the distance for 120 units",
                    "between 60 and 360 pixels to the right",
                    Describe(Offsets.Both)
            end),
        },
    },
}

return Definition
