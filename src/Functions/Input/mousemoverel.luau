local Input = require("@finalUNC/Support/Input")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"mousemoverel">

local Steps: { any } = {
    { "Right", 40, 0 },
    { "Down", 0, 40 },
    { "Left", -40, 0 },
    { "Up", 0, -40 },
    { "Away", -80, -60 },
    { "RightAgain", 40, 0 },
    { "Short", 10, 0 },
    { "Zero", 0, 0 },
}

local Share = Input.Shared("Move", {}, function(Session: any): any
    local Test: Test, Offsets: { [string]: any } = Session.Test, {}
    local Center, Absolute = workspace.CurrentCamera.ViewportSize / 2, Test:Find("mousemoveabs")

    if Absolute and (Session:Location() - Center).Magnitude > 100 then
        Session:Move("mousemoveabs", Absolute, math.round(Center.X), math.round(Center.Y))
    end

    if not Session:IsInside(150) then
        Test:Skip("the cursor is not near the middle of the Roblox window, so put it there and run this again")
    end

    for _, v: any in Steps do
        local Start = Session:Location()

        Offsets[v[1]] = Session:Move("mousemoverel", Test.Target, v[2], v[3]) - Start
    end

    return Offsets
end)

local function Describe(Offset: any): string
    return `{math.round(Offset.X)}, {math.round(Offset.Y)}`
end

local function CheckDirections(Along: string, Across: string, Forward: string, Back: string): (any) -> ()
    return Share(function(Offsets: any): ...any
        local First: any, Second: any = Offsets[Forward], Offsets[Back]
        local IsStraight: boolean = math.abs(First[Across]) <= 3 and math.abs(Second[Across]) <= 3

        return First[Along] > 0 and Second[Along] < 0 and IsStraight,
            "the two movements",
            string.lower(`first {Forward}, then {Back}`),
            `first {Describe(First)}, then {Describe(Second)}`
    end)
end

local Definition: Types.Definition = {
    Name = "mousemoverel",
    Category = "Input",
    Tier = "Standard",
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
            Run = CheckDirections("X", "Y", "Right", "Left"),
        },
        {
            Name = "Y moves down and up",
            Level = "Core",
            Expect = "a positive Y moves the cursor down, and a negative Y moves it up",
            Fix = "Put argument 2 in dy of MOUSEINPUT as a signed number. Positive is down on Windows, so do not change the sign",
            Run = CheckDirections("Y", "X", "Down", "Up"),
        },
        {
            Name = "a larger offset moves farther",
            Level = "Strict",
            Expect = "an offset of 40 moves the cursor farther than an offset of 10",
            Fix = "Send the full value of the argument. Do not limit it to one step and do not send only its sign",
            Run = Share(function(Offsets: any): ...any
                local Short: number, Long: number = Offsets.Short.X, Offsets.Right.X

                return Long > Short and Long > 0,
                    "the distance for 40 units",
                    `more than the {math.round(Short)} pixels for 10 units`,
                    `{math.round(Long)} pixels`
            end),
        },
        {
            Name = "zero does not move the cursor",
            Level = "Strict",
            Expect = "an offset of 0, 0 gives no movement and no error",
            Fix = "Send the values as a relative movement. With MOUSEEVENTF_ABSOLUTE, 0, 0 is the top left corner of the screen",
            Run = Share(function(Offsets: any): ...any
                local Text: string = `{math.round(Offsets.Zero.Magnitude)} pixels`

                return Offsets.Zero.Magnitude <= 1.5, "the movement for 0, 0", "no movement", Text, Text
            end),
        },
        {
            Name = "the start position does not matter",
            Level = "Strict",
            Expect = "the same offset gives about the same movement from two different places",
            Fix = "Do not use the MOUSEEVENTF_ABSOLUTE flag and do not pass the values to SetCursorPos directly. Add them to the result of GetCursorPos first",
            Run = Share(function(Offsets: any): ...any
                local First: any, Second: any = Offsets.Right, Offsets.RightAgain

                return First.Magnitude > 0 and (First - Second).Magnitude <= 20,
                    "the second movement by 40, 0",
                    `about {Describe(First)}`,
                    Describe(Second)
            end),
        },
    },
}

return Definition
