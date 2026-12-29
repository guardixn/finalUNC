local Bytes = require("@finalUNC/Support/Bytes")
local Env = require("@finalUNC/Core/Env")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local Drawing = {}

local Picture: string = [[
    89504E470D0A1A0A0000000D4948445200000002000000020802000000FDD49A73000000124944415478DA63F8CFC0C000C20CFF
    8100001FEE05FBF1ABBA770000000049454E44AE426082
]]

local Font: string = [[
    00010000000A0080000300204F532F32450044350000012800000060636D6170009800C3000001900000004C676C7966803C803A0000
    01E40000003468656164266D0F9C000000AC0000003668686561057A01C4000000E400000024686D7478025800640000018800000008
    6C6F6361000D0027000001DC000000086D6178700005000600000108000000206E616D6502F40AF4000002180000003A706F73740003
    000000000254000000200001000000010000B75ED8355F0F3CF5000303E800000000E27F660000000000E27F660000320000022602BC
    000000030002000000000000000100000320FF3800000258003200320226000100000000000000000000000000000001000100000003
    000400010000000000020000000000000000000000000000000000030258019000050004000000000000000000000000000000000000
    0000000000000000000000000000000000010000000000000000000000003F3F3F3F0000002000410320FF380000032000C800000000
    000000000000000000000020000002580032000000320000000200000003000000140003000100000014000400380000000A00080002
    00020020002E003F0041FFFF00000020002E003F0041FFFFFFE1FFD4FFC3FFC10001000000000000000000000000000D000D001A0001
    00320000022602BC00030000331121113201F402BCFD4400000100320000022602BC00030000331121113201F402BCFD440000000002
    001E0003000104090001000E00000003000104090002000E000E00730065007800790055004E00430052006500670075006C00610072
    00000003000000000000000000000000000000000000000000000000000000000000
]]

Drawing.Types = { "Line", "Text", "Image", "Circle", "Square", "Quad", "Triangle" }

function Drawing.Picture(): string
    return Bytes.FromHex(Picture)
end

function Drawing.Font(): string
    return Bytes.FromHex(Font)
end

function Drawing.Properties(Kind: string): { any }
    local Own: { [string]: { any } } = {
        Line = {
            { "From", Vector2.new(12, 34), Vector2.new(5, 6) },
            { "To", Vector2.new(156, 78), Vector2.new(8, 9) },
            { "Thickness", 3, 9 },
        },
        Text = {
            { "Text", Values.RandomName(), Values.RandomName(20) },
            { "Font", 3, 1 },
            { "Size", 24, 16 },
            { "Position", Vector2.new(120, 45), Vector2.new(5, 6) },
            { "Center", false, true },
            { "Outline", true, false },
            { "OutlineColor", Color3.new(0.75, 0.25, 0.5), Color3.new(0.5, 0.75, 0.25) },
        },
        Image = {
            { "Size", Vector2.new(64, 32), Vector2.new(8, 9) },
            { "Position", Vector2.new(120, 45), Vector2.new(5, 6) },
            { "Rounding", 6, 1 },
        },
        Circle = {
            { "NumSides", 40, 12 },
            { "Radius", 55, 21 },
            { "Position", Vector2.new(120, 45), Vector2.new(5, 6) },
            { "Thickness", 3, 9 },
            { "Filled", false, true },
        },
        Square = {
            { "Size", Vector2.new(64, 32), Vector2.new(8, 9) },
            { "Position", Vector2.new(120, 45), Vector2.new(5, 6) },
            { "Thickness", 3, 9 },
            { "Filled", false, true },
        },
        Quad = {
            { "PointA", Vector2.new(10, 20), Vector2.new(1, 2) },
            { "PointB", Vector2.new(30, 5), Vector2.new(3, 4) },
            { "PointC", Vector2.new(50, 60), Vector2.new(5, 6) },
            { "PointD", Vector2.new(70, 80), Vector2.new(7, 8) },
            { "Thickness", 3, 9 },
            { "Filled", false, true },
        },
        Triangle = {
            { "PointA", Vector2.new(10, 20), Vector2.new(1, 2) },
            { "PointB", Vector2.new(30, 5), Vector2.new(3, 4) },
            { "PointC", Vector2.new(50, 60), Vector2.new(5, 6) },
            { "Thickness", 3, 9 },
            { "Filled", false, true },
        },
    }

    local List: { any } = Own[Kind]

    table.insert(List, { "ZIndex", 7, 2 })
    table.insert(List, { "Transparency", 0.25, 0.75 })

    if Kind ~= "Image" then
        table.insert(List, { "Color", Color3.new(0.25, 0.5, 0.75), Color3.new(0.5, 0.25, 1) })
    end

    table.insert(List, { "Visible", true, false })

    for Index: number, v: any in List do
        List[Index] = {
            Name = v[1],
            Values = { v[2], v[3] },
        }
    end

    return List
end

local function Compare(Test: Types.Test, Got: any, Want: any, What: string): ()
    if typeof(Want) == "Color3" then
        Test:Type(Got, "Color3", What)

        for _, v: string in { "R", "G", "B" } do
            Test:Near(Got[v], Want[v], 0.005, `{What}.{v}`)
        end
    elseif type(Want) == "number" then
        Test:Near(Got, Want, 0.005, What)
    else
        Test:Equal(Got, Want, What)
    end
end

function Drawing.Destroy(Object: any): ()
    if not pcall(function()
        Object:Destroy()
    end) then
        pcall(function()
            Object:Remove()
        end)
    end
end

local function Create(Test: Types.Test, Kind: string): any
    return Test:Runs(`Drawing.new("{Kind}")`, Test:Need("Drawing.new"), Kind)
end

function Drawing.Keep(Test: Types.Test, Object: any): any
    Test:Defer(function()
        Drawing.Destroy(Object)
    end)

    return Object
end

function Drawing.New(Test: Types.Test, Kind: string): any
    local Object = Drawing.Keep(Test, Create(Test, Kind))

    Test:OneOf(type(Object), { "table", "userdata" }, `the type of the result of Drawing.new("{Kind}")`)

    return Object
end

function Drawing.Many(Test: Types.Test, Count: number, GetKind: (number) -> string): { any }
    local Objects: { any } = {}

    Test:Defer(function()
        for _, v: any in Objects do
            Drawing.Destroy(v)
        end
    end)

    for Index: number = 1, Count do
        table.insert(Objects, Create(Test, GetKind(Index)))
    end

    return Objects
end

function Drawing.Exists(Test: Types.Test, Object: any, Want: boolean, What: string): ()
    local Got = Test:Runs(`reading __OBJECT_EXISTS of {What}`, Env.Index, Object, "__OBJECT_EXISTS")

    Test:Equal(Got, Want, `__OBJECT_EXISTS of {What}`)
end

function Drawing.RoundTrip(Test: Types.Test, Kind: string, Set: (any, string, any) -> (), Get: (any, string) -> any): ()
    local Object = Drawing.New(Test, Kind)
    local Properties: { any } = Drawing.Properties(Kind)

    for Round: number = 1, 2 do
        for _, v: any in Properties do
            Test:Runs(`writing {Kind}.{v.Name}`, Set, Object, v.Name, v.Values[Round])
        end

        for _, v: any in Properties do
            local Got = Test:Runs(`reading {Kind}.{v.Name}`, Get, Object, v.Name)

            Compare(Test, Got, v.Values[Round], `{Kind}.{v.Name} after all writes`)
        end
    end
end

function Drawing.ReadAll(Test: Types.Test, Kind: string): ()
    local Object = Drawing.New(Test, Kind)
    local Properties: { any } = Drawing.Properties(Kind)

    for Round: number = 1, 2 do
        for _, v: any in Properties do
            Env.NewIndex(Object, v.Name, v.Values[Round])
        end

        for _, v: any in Properties do
            local What: string = `getrenderproperty with {Kind} and "{v.Name}"`
            local Got = Test:Runs(What, Test.Target, Object, v.Name)

            Test:Type(Got, typeof(v.Values[Round]), What)
            Compare(Test, Got, Env.Index(Object, v.Name), What)
        end
    end
end

local function KeepsValue(Test: Types.Test, Object: any, Name: string, Want: any, What: string): ()
    local Got = Test:Runs(`reading {What}`, Env.Index, Object, Name)

    Test:Type(Got, typeof(Want), What)

    if type(Want) ~= "string" and type(Want) ~= "boolean" then
        Compare(Test, Got, Want, What)
    end
end

function Drawing.RefusesWrongTypes(Test: Types.Test, Set: (any, string, any) -> ()): ()
    local Wrong: { [string]: any } = {
        ["a table"] = {},
        ["text"] = "wide",
        ["a CFrame"] = CFrame.identity,
    }

    for _, Kind: string in Drawing.Types do
        local Object = Drawing.New(Test, Kind)

        for _, v: any in Drawing.Properties(Kind) do
            Env.NewIndex(Object, v.Name, v.Values[1])

            for Description: string, Value: any in Wrong do
                if typeof(Value) ~= typeof(v.Values[1]) then
                    pcall(Set, Object, v.Name, Value)
                    KeepsValue(Test, Object, v.Name, v.Values[1], `{Kind}.{v.Name} after a write of {Description}`)
                end
            end
        end
    end
end

function Drawing.KeepsReadOnly(Test: Types.Test, Set: (any, string, any) -> ()): ()
    local Object = Drawing.New(Test, "Text")

    pcall(Set, Object, "TextBounds", Vector2.new(4321, 1234))
    pcall(Set, Object, "__OBJECT_EXISTS", false)

    Test:Differs(Object.TextBounds, Vector2.new(4321, 1234), "TextBounds after a write")
    Drawing.Exists(Test, Object, true, "a live Text after a write of false")
end

function Drawing.HasNoUnknown(Test: Types.Test, Get: (any, string) -> any): ()
    local Object, Name: string = Drawing.New(Test, "Line"), `Unknown{Test:Random(6)}`

    for _, When: string in { "before", "after" } do
        local Success: boolean, Got: any = pcall(Get, Object, Name)

        Test:Equal(Success and Got or nil, nil, `an unknown property {When} a write to it`)
        pcall(Env.NewIndex, Object, Name, 5)
    end
end

function Drawing.ReadsDestroyed(Test: Types.Test, Get: (any, string) -> any): ()
    for _, Kind: string in Drawing.Types do
        local Old = Drawing.New(Test, Kind)

        Drawing.Destroy(Old)

        for _, v: any in
            Drawing.Many(Test, 20, function()
                return Kind
            end)
        do
            v.ZIndex = 1234
        end

        for _, v: any in Drawing.Properties(Kind) do
            local Success: boolean, Got: any = pcall(Get, Old, v.Name)

            if Success and Got ~= nil then
                Test:Type(Got, typeof(v.Values[1]), `{Kind}.{v.Name} after Destroy`)
            end

            Test:Differs(
                Success and Got or nil,
                1234,
                `{Kind}.{v.Name} after Destroy, while new objects have ZIndex 1234`
            )
        end

        Drawing.Exists(Test, Old, false, `the destroyed {Kind}`)
    end
end

function Drawing.WritesDestroyed(Test: Types.Test, Set: (any, string, any) -> ()): ()
    local Old = Drawing.New(Test, "Line")

    Drawing.Destroy(Old)

    local Lines: { any } = Drawing.Many(Test, 50, function()
        return "Line"
    end)

    for _, v: any in Lines do
        v.Thickness = 3
    end

    pcall(Set, Old, "Thickness", 99)
    Drawing.Exists(Test, Old, false, "the destroyed Line")

    for _, v: any in Lines do
        Test:Equal(v.Thickness, 3, "Thickness of a new Line after a write to the destroyed Line")
    end
end

function Drawing.CountFrames(Test: Types.Test): () -> number
    local Frames: number = 0

    Test:Connect(game:GetService("RunService").RenderStepped, function()
        Frames += 1
    end)

    return function(): number
        return Frames
    end
end

function Drawing.WhenDrawn(Test: Types.Test, Object: any, What: string, Condition: () -> any): boolean
    if Object.Visible then
        return Test:Until(Condition, 2)
    end

    if Test:Until(Condition, 0.5) then
        return true
    end

    local Frames: () -> number = Drawing.CountFrames(Test)

    Object.Visible = true

    if Test:Until(Condition, 2) then
        Test:Note(`this executor {What} only while the object is visible`)
        return true
    end

    if Frames() == 0 then
        Test:Skip(`Roblox does not draw frames now, so this check cannot see if the executor {What}`)
    end

    return false
end

function Drawing.Measure(Test: Types.Test, Object: any, Condition: () -> any): boolean
    return Drawing.WhenDrawn(Test, Object, "measures a text", Condition)
end

function Drawing.WidthOf(Test: Types.Test, Font: number, Text: string): number
    local Object = Drawing.New(Test, "Text")

    Object.Font = Font
    Object.Size = 32
    Object.Text = Text

    Test:True(
        Drawing.Measure(Test, Object, function()
            return Object.TextBounds.X > 0
        end),
        `TextBounds.X > 0 with font number {Font}`
    )

    return Object.TextBounds.X
end

function Drawing.Time(Test: Types.Test, What: string, Limit: number, Action: () -> ()): number
    local Started: number = os.clock()

    Action()

    local Seconds: number = os.clock() - Started

    Test:True(Seconds < Limit, `{What} in less than {Limit} {Limit == 1 and "second" or "seconds"}`)

    return Seconds
end

return Drawing
