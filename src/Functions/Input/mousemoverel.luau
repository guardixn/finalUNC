local Input = require("@finalUNC/Support/Input/Input")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"mousemoverel">

type Offsets = {
    Right: Vector2,
    Down: Vector2,
    Back: Vector2,
    RightAgain: Vector2,
    Short: Vector2,
    Zero: Vector2,
}

local function MoveBy(Session: Input.Session, X: number, Y: number): Vector2
    local Start: Vector2 = Session:Location()

    return Session:Move("mousemoverel", Session.Test.Target, X, Y) - Start
end

local Share = Input.Shared("Move", function(Session: Input.Session): Offsets
    local Test: Test, Center: Vector2 = Session.Test, workspace.CurrentCamera.ViewportSize / 2
    local Absolute = Test:Find("mousemoveabs")

    if Absolute and (Session:Location() - Center).Magnitude > 100 then
        Session:Move("mousemoveabs", Absolute, math.round(Center.X), math.round(Center.Y))
    end

    if not Session:IsInside(150) then
        Test:Skip("the cursor is not near the middle of the Roblox window, so put it there and run this again")
    end

    local Right: Vector2, Down: Vector2 = MoveBy(Session, 40, 0), MoveBy(Session, 0, 40)

    return {
        Right = Right,
        Down = Down,
        Back = MoveBy(Session, -80, -60),
        RightAgain = MoveBy(Session, 40, 0),
        Short = MoveBy(Session, 10, 0),
        Zero = MoveBy(Session, 0, 0),
    }
end)

local function Describe(Offset: Vector2): string
    return `{math.round(Offset.X)}, {math.round(Offset.Y)}`
end

local function DescribeBoth(First: Vector2, Second: Vector2): string
    return `first {Describe(First)}, then {Describe(Second)}`
end

local Definition: Types.Definition = {
    Name = "mousemoverel",
    Category = "Input",
    Tier = "Standard",
    Device = "Computer",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Moves the cursor by an offset from its current position",
    Signature = "mousemoverel(X: number, Y: number): ()",
    Cases = {
        {
            Name = "X moves right and left",
            Level = "Core",
            Expect = "a positive X moves the cursor to the right, and a negative X moves it to the left",
            Fix = "Put argument 1 in dx of MOUSEINPUT as a signed number and use only the MOUSEEVENTF_MOVE flag",
            Run = Share(function(Offsets: Offsets): Input.Finding
                local Right: Vector2, Left: Vector2 = Offsets.Right, Offsets.Back

                return {
                    Passed = Right.X > 0 and Left.X < 0 and math.abs(Right.Y) <= 3,
                    What = "the two movements",
                    Expected = "first right, then left",
                    Got = DescribeBoth(Right, Left),
                }
            end),
        },
        {
            Name = "Y moves down and up",
            Level = "Core",
            Expect = "a positive Y moves the cursor down, and a negative Y moves it up",
            Fix = "Put argument 2 in dy of MOUSEINPUT as a signed number. Positive is down on Windows, so do not change the sign",
            Run = Share(function(Offsets: Offsets): Input.Finding
                local Down: Vector2, Up: Vector2 = Offsets.Down, Offsets.Back

                return {
                    Passed = Down.Y > 0 and Up.Y < 0 and math.abs(Down.X) <= 3,
                    What = "the two movements",
                    Expected = "first down, then up",
                    Got = DescribeBoth(Down, Up),
                }
            end),
        },
        {
            Name = "moves on both axes in one call",
            Level = "Strict",
            Expect = "an offset of -80, -60 moves the cursor left and up, in the same proportion",
            Fix = "Put argument 1 in dx and argument 2 in dy of the same MOUSEINPUT. Do not send only one of the two axes",
            Run = Share(function(Offsets: Offsets): Input.Finding
                local Left: number, Up: number = Offsets.Back.X / -80, Offsets.Back.Y / -60

                return {
                    Passed = Left > 0 and Up > 0 and math.abs(Left - Up) <= math.max(Left, Up) * 0.2,
                    What = "the movement for -80, -60",
                    Expected = "left and up, with 4 pixels to the left for each 3 pixels up",
                    Got = Describe(Offsets.Back),
                }
            end),
        },
        {
            Name = "a larger offset moves farther",
            Level = "Strict",
            Expect = "an offset of 40 moves the cursor farther than an offset of 10",
            Fix = "Send the full value of the argument. Do not limit it to one step and do not send only its sign",
            Run = Share(function(Offsets: Offsets): Input.Finding
                local Short: number, Long: number = Offsets.Short.X, Offsets.Right.X

                return {
                    Passed = Long > Short and Long > 0,
                    What = "the distance for 40 units",
                    Expected = `more than the {math.round(Short)} pixels for 10 units`,
                    Got = `{math.round(Long)} pixels`,
                }
            end),
        },
        {
            Name = "zero does not move the cursor",
            Level = "Strict",
            Expect = "an offset of 0, 0 gives no movement and no error",
            Fix = "Send the values as a relative movement. With MOUSEEVENTF_ABSOLUTE, 0, 0 is the top left corner of the screen",
            Run = Share(function(Offsets: Offsets): Input.Finding
                local Distance: string = `{math.round(Offsets.Zero.Magnitude)} pixels`

                return {
                    Passed = Offsets.Zero.Magnitude <= 1.5,
                    What = "the movement for 0, 0",
                    Expected = "no movement",
                    Got = Distance,
                    Sample = Distance,
                }
            end),
        },
        {
            Name = "the start position does not matter",
            Level = "Strict",
            Expect = "the same offset gives about the same movement from two different places",
            Fix = "Do not use the MOUSEEVENTF_ABSOLUTE flag and do not pass the values to SetCursorPos directly. Add them to the result of GetCursorPos first",
            Run = Share(function(Offsets: Offsets): Input.Finding
                local First: Vector2, Second: Vector2 = Offsets.Right, Offsets.RightAgain

                return {
                    Passed = First.Magnitude > 0 and (First - Second).Magnitude <= 20,
                    What = "the second movement by 40, 0",
                    Expected = `about {Describe(First)}`,
                    Got = Describe(Second),
                }
            end),
        },
    },
}

return Definition
