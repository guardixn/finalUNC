local Drawing = require("@finalUNC/Support/Screen/Drawing")
local DrawnShapes = require("@finalUNC/Support/Screen/DrawnShapes")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"Drawing.new">
type Object = ExecutorTypes.Drawing

local Amount: number, Sample: number = 1000, 100
local SecondNames: { [string]: string } = {
    Center = "Centered",
    Outline = "Outlined",
}

local function KindOf(Index: number): string
    return Drawing.Types[Index % #Drawing.Types + 1]
end

local function HasName(Object: Object, Name: string): boolean
    return Env.Read(Object, Name) ~= nil
end

local function CountNew(Stats: Stats, Action: () -> ()): number
    local Before: number = Stats.InstanceCount

    Action()

    return Stats.InstanceCount - Before
end

local function RoundTrip(Kind: string): (Test: Types.Test) -> ()
    return function(Test: Types.Test): ()
        Drawing.RoundTrip(Test, Kind, Env.NewIndex, Env.Index)
    end
end

local Definition: Types.Definition = {
    Name = "Drawing.new",
    Category = "Drawing",
    Tier = "Standard",
    Aliases = { "createrenderobj", "createrenderobject" },
    Purpose = "Creates a 2D shape, text or image that the executor draws over the game",
    Signature = "Drawing.new(Type: string): Drawing",
    Blind = "A script cannot see the screen, so this function has a result only with the Prompt setting. Then you read a number that the shapes form",
    Lane = "Drawing",
    Cases = Proof.AfterEach(DrawnShapes.NeedProof, {
        {
            Name = "makes each of the seven types",
            Level = "Core",
            Expect = "Line, Text, Image, Circle, Square, Quad and Triangle each give an object whose __OBJECT_EXISTS is true, also after a call with an unknown name",
            Fix = "Map each of the seven names to a class. Return a userdata whose __index answers __OBJECT_EXISTS from the state of the object",
            Run = function(Test: Test)
                pcall(Test.Target, Values.RandomName())

                for _, Kind: string in Drawing.Types do
                    Drawing.Exists(Test, Drawing.New(Test, Kind), true, `a new {Kind}`)
                end
            end,
        },
        {
            Name = "new objects start hidden",
            Level = "Core",
            Expect = "Visible is false on a new object of each type",
            Fix = "Set Visible to false in the constructor of the shared state. A visible start shows a shape before the script gives it a position",
            Run = function(Test: Test)
                for _, Kind: string in Drawing.Types do
                    Test:False(Drawing.New(Test, Kind).Visible, `Visible of a new {Kind}`)
                end
            end,
        },
        {
            Name = "makes no Roblox object",
            Level = "Core",
            Expect = "Stats.InstanceCount stays the same while the script makes 100 visible squares",
            Fix = "Draw over the finished frame, for example in a hook of the Present function of the swap chain. A library that makes a Frame in a ScreenGui for each shape is not a Drawing library, and the game can find its objects",
            Run = function(Test: Test)
                local Stats = game:GetService("Stats")
                local Folder = Test:Make("Folder", {
                    Name = Values.RandomName(),
                    Parent = game:GetService("SoundService"),
                })

                Test:Type(Stats, "Instance", "the service Stats")

                local Counted: number = CountNew(Stats, function()
                    for _ = 1, Sample do
                        Instance.new("Folder").Parent = Folder
                    end
                end)

                if Counted < Sample then
                    Test:Skip("Stats.InstanceCount does not count new objects in this version of Roblox")
                end

                local Made: number = CountNew(Stats, function()
                    for _, v: Object in Drawing.Many(Test, Sample, KindOf) do
                        v.Visible = true
                    end
                end)

                if Made >= Sample then
                    Test:Fail(`the Roblox objects that appeared with {Sample} drawings`, "none", tostring(Made))
                end

                Test:True(Made < Sample, "the drawings are no Roblox objects")
            end,
        },
        {
            Name = "a Line keeps its properties",
            Level = "Core",
            Expect = "From, To, Thickness, ZIndex, Transparency, Color and Visible of a Line give back what was written",
            Fix = "Give the Line class a table of {name, type, offset} and use it in __index and __newindex. A wrong offset makes From and To share one field",
            Run = RoundTrip("Line"),
        },
        {
            Name = "a Text keeps its properties",
            Level = "Core",
            Expect = "Text, Font, Size, Position, Center, Outline, OutlineColor and the shared properties of a Text give back what was written",
            Fix = "Size of a Text is a number, not a Vector2. Keep Outline and OutlineColor as two fields, and store Font as the number that you received",
            Run = RoundTrip("Text"),
        },
        {
            Name = "an Image keeps its properties",
            Level = "Core",
            Expect = "Size, Position, Rounding, ZIndex, Transparency and Visible of an Image give back what was written",
            Fix = "Keep Size as the value that the script wrote. Do not replace it with the size of the decoded texture, and add a Rounding field",
            Run = RoundTrip("Image"),
        },
        {
            Name = "a Circle keeps its properties",
            Level = "Core",
            Expect = "NumSides, Radius, Position, Thickness, Filled and the shared properties of a Circle give back what was written",
            Fix = "Store the center in Position and do not subtract the Radius before you store it. Keep NumSides even if the renderer picks its own segment count",
            Run = RoundTrip("Circle"),
        },
        {
            Name = "a Square keeps its properties",
            Level = "Core",
            Expect = "Size, Position, Thickness, Filled and the shared properties of a Square give back what was written",
            Fix = "Store Position and Size as they are. If you store two corners, a later write to Position also changes the Size that you give back",
            Run = RoundTrip("Square"),
        },
        {
            Name = "a Quad keeps its properties",
            Level = "Core",
            Expect = "PointA, PointB, PointC, PointD, Thickness, Filled and the shared properties of a Quad give back what was written",
            Fix = "Use four separate Vector2 fields. Do not sort the points for the renderer inside the state that __index reads",
            Run = RoundTrip("Quad"),
        },
        {
            Name = "a Triangle keeps its properties",
            Level = "Core",
            Expect = "PointA, PointB, PointC, Thickness, Filled and the shared properties of a Triangle give back what was written",
            Fix = "Use three separate Vector2 fields. Do not reorder the points in the stored state to get a winding order",
            Run = RoundTrip("Triangle"),
        },
        {
            Name = "start values have the documented type",
            Level = "Strict",
            Expect = "each property has a value of its own type before the script writes it, for example a Vector2 in From of a new Line",
            Fix = "Fill each field in the constructor. A nil start value breaks code such as Line.From + Offset",
            Run = function(Test: Test)
                for _, Kind: string in Drawing.Types do
                    local Object = Drawing.New(Test, Kind)

                    for _, v: Drawing.Property in Drawing.Properties(Kind) do
                        Drawing.CheckType(Test, Object[v.Name], v.Values[1], `{Kind}.{v.Name} of a new object`)
                    end
                end
            end,
        },
        {
            Name = "points and switches start at zero",
            Level = "Strict",
            Expect = "each point is 0, 0 and Rounding is 0. Center and Outline are false, and OutlineColor is black",
            Fix = "Set these fields in the constructor. Memory that is not set gives a shape with random points as soon as it is visible",
            Run = function(Test: Test)
                local Starts: { [string]: { [string]: unknown } } = {
                    Line = { From = Vector2.zero, To = Vector2.zero },
                    Text = { Position = Vector2.zero, Center = false, Outline = false, OutlineColor = Color3.new() },
                    Image = { Position = Vector2.zero, Rounding = 0 },
                    Circle = { Position = Vector2.zero },
                    Square = { Position = Vector2.zero },
                    Quad = {
                        PointA = Vector2.zero,
                        PointB = Vector2.zero,
                        PointC = Vector2.zero,
                        PointD = Vector2.zero,
                    },
                    Triangle = { PointA = Vector2.zero, PointB = Vector2.zero, PointC = Vector2.zero },
                }

                for Kind: string, Properties: { [string]: unknown } in Starts do
                    local Object = Drawing.New(Test, Kind)

                    for Name: string, Value: unknown in Properties do
                        Test:Equal(Object[Name], Value, `{Kind}.{Name} of a new object`)
                    end
                end

                local Line = Drawing.New(Test, "Line")
                local ZIndex: string = Test.Describe(Line.ZIndex)
                local Transparency: string = Test.Describe(Line.Transparency)

                Test:Note(
                    `a new Line has ZIndex {ZIndex} and Transparency {Transparency}, which differ between executors`
                )
            end,
        },
        {
            Name = "each call makes an independent object",
            Level = "Core",
            Expect = "a write to one Line does not change another Line, and Destroy on one keeps the other alive",
            Fix = "Allocate one state block for each call and keep its pointer in the userdata. Static fields or a shared table make all shapes move together",
            Run = function(Test: Test)
                local First, Second = Drawing.New(Test, "Line"), Drawing.New(Test, "Line")

                Test:Differs(First, Second, "the second object")

                First.Thickness = 3
                Second.Thickness = 9

                Test:Equal(First.Thickness, 3, "Thickness of the first Line after a write to the second")

                Drawing.Destroy(First)

                Drawing.Exists(Test, Second, true, "the second Line after Destroy on the first")
            end,
        },
        {
            Name = "Destroy ends the object",
            Level = "Core",
            Expect = "__OBJECT_EXISTS of each type becomes false after Destroy, and the read raises no error",
            Fix = "In Destroy, take the state out of the render list and mark it as destroyed. Answer __OBJECT_EXISTS in __index before you look up the state",
            Run = function(Test: Test)
                for _, Kind: string in Drawing.Types do
                    local Object = Drawing.New(Test, Kind)

                    Test:Runs(`{Kind}:Destroy()`, function()
                        Object:Destroy()
                    end)
                    Drawing.Exists(Test, Object, false, `a {Kind} after Destroy`)
                end
            end,
        },
        {
            Name = "Destroy also works as a plain call",
            Level = "Strict",
            Expect = "Object.Destroy(Object) does the same as Object:Destroy()",
            Fix = "Return the method from __index too. A userdata that has only __namecall answers the colon form but gives nil for Object.Destroy",
            Run = function(Test: Test)
                local Other, Object = Drawing.New(Test, "Circle"), Drawing.New(Test, "Circle")

                if not pcall(function()
                    Other:Destroy()
                end) then
                    Test:Skip(
                        "Object:Destroy() does not work here. See the check with the name Destroy ends the object"
                    )
                end

                local Destroy = Test:Runs("reading Object.Destroy", Env.Index, Object, "Destroy")

                Test:Type(Destroy, "function", "Object.Destroy")
                Test:Runs("Object.Destroy(Object)", Destroy, Object)
                Drawing.Exists(Test, Object, false, "a Circle after Object.Destroy(Object)")
            end,
        },
        {
            Name = "Remove does the same as Destroy",
            Level = "Strict",
            Expect = "if the object has a Remove method, __OBJECT_EXISTS is false after the call",
            Fix = "Point Remove and Destroy to the same C function. A Remove that only hides the shape leaks its state for the whole session",
            Run = function(Test: Test)
                local Object = Drawing.New(Test, "Square")

                if not HasName(Object, "Remove") then
                    Test:Skip(
                        "drawing objects of this executor have no Remove method, and the standard asks only for Destroy"
                    )
                end

                Test:Runs("Object:Remove()", function()
                    Object:Remove()
                end)
                Drawing.Exists(Test, Object, false, "a Square after Remove")
            end,
        },
        {
            Name = "a destroyed object never comes back",
            Level = "Strict",
            Expect = "an old handle stays dead after 50 new Lines are made, and a write through it changes none of them",
            Fix = "Do not use a slot number as the only identity. Add a generation counter to the slot and compare it with the counter in the handle",
            Run = function(Test: Test)
                Drawing.WritesDestroyed(Test, Env.NewIndex)
            end,
        },
        {
            Name = "a read after Destroy is safe",
            Level = "Strict",
            Expect = "each property of a destroyed object gives an error, nil or a value of its own type, and never a value of a new object",
            Fix = "Check the destroyed mark before you follow the pointer. Freed memory soon belongs to another shape, and the read gives its values",
            Run = function(Test: Test)
                Drawing.ReadsDestroyed(Test, Env.Index)
            end,
        },
        {
            Name = "a second Destroy hits no other object",
            Level = "Strict",
            Expect = "Destroy on a destroyed Line raises an error or does nothing, and 20 newer Lines stay alive",
            Fix = "Return from Destroy when the object has the destroyed mark. A second release of the same slot removes the shape that uses it now",
            Run = function(Test: Test)
                local Old = Drawing.New(Test, "Line")

                Drawing.Destroy(Old)

                local Lines: { Object } = Drawing.Many(Test, 20, function()
                    return "Line"
                end)

                Drawing.Destroy(Old)
                Drawing.Exists(Test, Old, false, "the destroyed Line")

                for Index: number, v: Object in Lines do
                    Drawing.Exists(Test, v, true, `new Line number {Index}`)
                end
            end,
        },
        {
            Name = "an object lives longer than the thread that made it",
            Level = "Strict",
            Expect = "a Line from a finished coroutine still exists in the next frame and keeps its values",
            Fix = "Do not store the lua_State of the caller in the object. Keep the state in the module of the executor and use the lua_State of each call",
            Run = function(Test: Test)
                local Made: { Object } = {}

                coroutine.wrap(function()
                    local Object = Drawing.New(Test, "Line")

                    Object.Thickness = 3
                    Made[1] = Object
                end)()
                Test:Until(function()
                    return Made[1] ~= nil
                end, 2)
                task.wait()

                Drawing.Exists(Test, Made[1], true, "the Line in the next frame")
                Test:Equal(Made[1].Thickness, 3, "Thickness of the Line in the next frame")
            end,
        },
        {
            Name = "values of the wrong type do not get in",
            Level = "Strict",
            Expect = "a table, a text or a CFrame in the wrong property raises an error or does nothing. This is true for each property of each type",
            Fix = "Check the type in __newindex before you store the value: luaL_checknumber, luaL_checkboolean or a check for Vector2 and Color3",
            Run = function(Test: Test)
                Drawing.RefusesWrongTypes(Test, Env.NewIndex)
            end,
        },
        {
            Name = "unknown properties do not exist",
            Level = "Strict",
            Expect = "a property that no type has gives nil or an error, also after a write to it",
            Fix = "Look the name up in the property table of the class and refuse it when it is missing. A plain table keeps each typing mistake",
            Run = function(Test: Test)
                Drawing.HasNoUnknown(Test, Env.Index)
            end,
        },
        {
            Name = "Thickness keeps fractions",
            Level = "Strict",
            Expect = "a Thickness of 2.5 is 2.5 when it is read",
            Fix = "Store Thickness as a float and read it with luaL_checknumber. luaL_checkinteger cuts it to 2",
            Run = function(Test: Test)
                local Object = Drawing.New(Test, "Line")

                Object.Thickness = 2.5

                Test:Equal(Object.Thickness, 2.5, "Thickness of the Line")
            end,
        },
        {
            Name = "positions keep fractions and negative numbers",
            Level = "Strict",
            Expect = "-1500.5 and 98765.25 come back from Position and from each point, because shapes often start outside of the screen",
            Fix = "Store each point as two floats. An integer loses the fraction, and an unsigned or a clamped value moves shapes back to the edge",
            Run = function(Test: Test)
                local Far: Vector2 = Vector2.new(-1500.5, 98765.25)

                for _, Kind: string in Drawing.Types do
                    local Object = Drawing.New(Test, Kind)

                    for _, v: Drawing.Property in Drawing.Properties(Kind) do
                        if typeof(v.Values[1]) == "Vector2" and v.Name ~= "Size" then
                            Object[v.Name] = Far
                            Test:Equal(Object[v.Name], Far, `{Kind}.{v.Name}`)
                        end
                    end
                end
            end,
        },
        {
            Name = "ZIndex keeps negative numbers",
            Level = "Strict",
            Expect = "a ZIndex of -5 and one of 100000 are the same when they are read",
            Fix = "Store ZIndex as a signed 32-bit integer. An unsigned field turns -5 into a very high layer, and 8 or 16 bits cut 100000",
            Run = function(Test: Test)
                local Object = Drawing.New(Test, "Square")

                for _, v: number in { -5, 100000 } do
                    Object.ZIndex = v
                    Test:Equal(Object.ZIndex, v, `ZIndex after a write of {v}`)
                end
            end,
        },
        {
            Name = "read-only properties do not change",
            Level = "Strict",
            Expect = "a write to TextBounds or __OBJECT_EXISTS raises an error or does nothing, and the old value stays",
            Fix = "Mark TextBounds and __OBJECT_EXISTS as read-only in the property table and refuse them in __newindex",
            Run = function(Test: Test)
                Drawing.KeepsReadOnly(Test, Env.NewIndex)
            end,
        },
        {
            Name = "TextBounds gives the size of a Text",
            Level = "Core",
            Timeout = 15,
            Expect = "TextBounds is a Vector2 with a width and a height above 0 when the Text is not empty",
            Fix = "Measure the text with the real font, for example ImFont::CalcTextSizeA, and return X and Y as a Vector2",
            Run = function(Test: Test)
                local Object = Drawing.New(Test, "Text")

                Object.Size = 16
                Object.Text = Values.RandomName()

                Test:Type(Object.TextBounds, "Vector2", "TextBounds")

                Drawing.Measure(Test, Object, function()
                    return Object.TextBounds.X > 0 and Object.TextBounds.Y > 0
                end)

                Test:True(Object.TextBounds.X > 0, "TextBounds.X > 0")
                Test:True(Object.TextBounds.Y > 0, "TextBounds.Y > 0")
            end,
        },
        {
            Name = "TextBounds follows Text and Size",
            Level = "Strict",
            Timeout = 20,
            Expect = "20 letters are wider than one letter, and Size 48 is wider and higher than Size 16",
            Fix = "Measure again after each change of Text, Size or Font. A value that is measured once at creation puts every background box in the wrong place",
            Run = function(Test: Test)
                local Object = Drawing.New(Test, "Text")

                Object.Size = 16
                Object.Text = "i"

                Test:True(
                    Drawing.Measure(Test, Object, function()
                        return Object.TextBounds.X > 0
                    end),
                    "TextBounds.X > 0 for one letter"
                )

                local Small: Vector2 = Object.TextBounds

                Object.Text = string.rep("W", 20)

                Test:True(
                    Drawing.Measure(Test, Object, function()
                        return Object.TextBounds.X > Small.X
                    end),
                    "TextBounds.X grows with 20 letters"
                )

                local Wide: Vector2 = Object.TextBounds

                Object.Size = 48

                Test:True(
                    Drawing.Measure(Test, Object, function()
                        return Object.TextBounds.X > Wide.X and Object.TextBounds.Y > Wide.Y
                    end),
                    "TextBounds grows in X and Y with Size 48"
                )
            end,
        },
        {
            Name = "TextBounds knows the width of each letter",
            Level = "Strict",
            Timeout = 20,
            Expect = "WWWWWWWW is wider than iiiiiiii in at least one of the fonts UI, System and Plex",
            Fix = "Add the advance width of each glyph of the font. A width that comes only from the number of letters is wrong for each normal text",
            Run = function(Test: Test)
                local Widths: { string } = {}

                for Font: number = 0, 2 do
                    local Wide: number = Drawing.WidthOf(Test, Font, string.rep("W", 8))
                    local Narrow: number = Drawing.WidthOf(Test, Font, string.rep("i", 8))

                    if Wide > Narrow then
                        Test:True(Wide > Narrow, "WWWWWWWW is wider than iiiiiiii")
                        return
                    end

                    table.insert(Widths, string.format("%.1f and %.1f", Wide, Narrow))
                end

                Test:Fail(
                    "the widths of WWWWWWWW and iiiiiiii with the fonts 0, 1 and 2",
                    "a larger first width with at least one font",
                    table.concat(Widths, ", ")
                )
            end,
        },
        {
            Name = "a Text keeps UTF-8 and long text",
            Level = "Strict",
            Expect = "letters outside ASCII and a text of 10000 bytes come back without a change",
            Fix = "Store the text in a std::string with the length from luaL_checklstring. A fixed char buffer cuts long text, and a code page conversion breaks UTF-8",
            Run = function(Test: Test)
                local Object = Drawing.New(Test, "Text")

                for _, v: string in { "caf\u{E9} \u{4F60}\u{597D}", string.rep(Values.RandomName(), 1000) } do
                    Object.Text = v
                    Test:Equal(Object.Text, v, `Text after a write of {#v} bytes`)
                end
            end,
        },
        {
            Name = "an Image takes binary data",
            Level = "Strict",
            Expect = "Data accepts a PNG file that contains zero bytes, and a readable Data gives all 75 bytes or an empty string",
            Fix = "Read the value with luaL_checklstring and keep the length. strlen or lua_tostring stops at the first zero byte, which is byte 9 of each PNG",
            Run = function(Test: Test)
                local Object = Drawing.New(Test, "Image")
                local Picture: string = Drawing.Picture()

                Test:Runs("writing Image.Data", Env.NewIndex, Object, "Data", Picture)
                Drawing.Exists(Test, Object, true, "the Image after a write to Data")

                local Success: boolean, Got: unknown = pcall(Env.Index, Object, "Data")

                if not Success or Got == nil then
                    Test:Note("Image.Data is write-only in this executor")
                    return
                end

                Test:OneOf(Got, { Picture, "" }, "Image.Data after a write of 75 bytes")
            end,
        },
        {
            Name = "Loaded tells when an Image is ready",
            Level = "Strict",
            Timeout = 15,
            Expect = "if Loaded exists, it is false for a new Image and true after the script gives it a PNG file",
            Fix = "Decode Data with the image loader, make the texture on the render thread, then set Loaded to true. Wrong bytes leave it false",
            Run = function(Test: Test)
                local Object = Drawing.New(Test, "Image")

                if not HasName(Object, "Loaded") then
                    Test:Skip("an Image has no Loaded here, and the standard does not ask for it")
                end

                Test:False(Object.Loaded, "Loaded of a new Image")

                Object.Size = Vector2.one
                Object.Data = Drawing.Picture()

                Test:True(
                    Drawing.WhenDrawn(Test, Object, "loads an image", function()
                        return Object.Loaded == true
                    end),
                    "Loaded == true after a write of a PNG file"
                )
            end,
        },
        {
            Name = "both names of a Text property agree",
            Level = "Strict",
            Expect = "if Centered and Outlined exist, they always have the same value as Center and Outline",
            Fix = "Point both names to the same field. Two fields give two answers, and the renderer reads only one of them",
            Run = function(Test: Test)
                local Object, Found: number = Drawing.New(Test, "Text"), 0

                for Name: string, Second: string in SecondNames do
                    if not HasName(Object, Second) then
                        continue
                    end

                    Found += 1
                    Object[Second] = true
                    Test:True(Object[Name], `{Name} after a write of true to {Second}`)

                    Object[Name] = false
                    Test:False(Object[Second], `{Second} after a write of false to {Name}`)
                end

                if Found == 0 then
                    Test:Skip("a Text has only the names Center and Outline here, which are the names in the standard")
                end
            end,
        },
        {
            Name = "a visible shape can change in each frame",
            Level = "Strict",
            Expect = "a visible Line takes a new To in 10 RenderStepped events and gives it back each time",
            Fix = "Hold the lock of the shape list only for the copy of one frame. If the renderer holds it during RenderStepped, the write waits forever",
            Run = function(Test: Test)
                local Object = Drawing.New(Test, "Line")
                local Frames: number, Success: boolean, Problem: unknown = 0, true, nil

                Object.Visible = true
                Test:Connect(game:GetService("RunService").RenderStepped, function(): ()
                    Frames += 1

                    if not Success or Frames > 10 then
                        return
                    end

                    Success, Problem = pcall(function()
                        local Point: Vector2 = Vector2.new(1, Frames / 4)

                        Object.To = Point
                        assert(Object.To == Point, "To gives back another point")
                    end)
                end)

                if
                    not Test:Until(function()
                        return Frames >= 10 or not Success
                    end, 3)
                then
                    Test:Skip("Roblox draws too few frames now")
                end

                if not Success then
                    Test:Fail("a write to Line.To in RenderStepped", "no error and the same point", tostring(Problem))
                end

                Drawing.Exists(Test, Object, true, "the Line after 10 frames")
            end,
        },
        {
            Name = "1000 objects live at the same time",
            Level = "Strict",
            Expect = "1000 objects of mixed types each keep their own ZIndex. After Destroy on every second one, the other 500 still have theirs",
            Fix = "Use a list that grows and never move a state that a handle points to. A std::vector of states moves all of them when it grows",
            Run = function(Test: Test)
                local Objects: { Object } = Drawing.Many(Test, Amount, KindOf)

                for Index: number, v: Object in Objects do
                    v.ZIndex = Index
                end

                for Index: number, v: Object in Objects do
                    Test:Equal(v.ZIndex, Index, `ZIndex of object number {Index} of {Amount}`)
                end

                for Index: number = 2, Amount, 2 do
                    Drawing.Destroy(Objects[Index])
                end

                for Index: number, v: Object in Objects do
                    local IsAlive: boolean = Index % 2 == 1

                    Drawing.Exists(Test, v, IsAlive, `object number {Index} after Destroy on every second object`)

                    if IsAlive then
                        Test:Equal(v.ZIndex, Index, `ZIndex of object number {Index} after Destroy on the others`)
                    end
                end
            end,
        },
        {
            Name = "1000 objects are fast",
            Level = "Strict",
            Expect = "1000 calls of Drawing.new take less than 1 second. 10000 writes and 10000 reads also take less than 1 second, all in one frame",
            Fix = "Write to the state directly. Do not wait for the render thread in a write, do not search the list for the object, and do not upload in __newindex",
            Run = function(Test: Test)
                local Frames: () -> number, Objects: { Object } = Drawing.CountFrames(Test), {}

                local Making: number = Drawing.Time(Test, `{Amount} calls of Drawing.new`, 1, function()
                    Objects = Drawing.Many(Test, Amount, KindOf)
                end)

                local Using: number = Drawing.Time(Test, `{Amount * 10} writes and {Amount * 10} reads`, 1, function()
                    for Turn: number = 1, 10 do
                        for _, v: Object in Objects do
                            v.Transparency = Turn / 16
                            Test:Equal(v.Transparency, Turn / 16, "Transparency")
                        end
                    end
                end)

                Test:Equal(Frames(), 0, "the frames that passed during the calls")
                Test:Note(string.format("Drawing.new: %.3f ms, one write and one read: %.4f ms", Making, Using / 10))
            end,
        },
        {
            Name = "an unknown type raises an error",
            Level = "Strict",
            Expect = "Drawing.new raises an error for a name that is not a type, for a userdata and for no name",
            Fix = "Read the name with luaL_checkstring, compare it with your class names, and call luaL_argerror when none matches. Do not return nil or a default shape",
            Run = function(Test: Test)
                local Create: ExecutorTypes.Function = Test.Target

                Test:Rejects("Drawing.new with an unknown name", function()
                    Drawing.Keep(Test, Create(Values.RandomName()))
                end)
                Test:Rejects("Drawing.new with a userdata", function()
                    Drawing.Keep(Test, Create(newproxy(true)))
                end)
                Test:Rejects("Drawing.new without a name", function()
                    Drawing.Keep(Test, Create())
                end)
            end,
        },
        DrawnShapes.NewCase(),
    }),
}

return Definition
