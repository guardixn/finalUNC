local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Instances = require("@finalUNC/Support/Instances/Instances")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type SetScriptable = ExecutorTypes.Of<"setscriptable">
type SetHidden = ExecutorTypes.Of<"sethiddenproperty">
type GetHidden = ExecutorTypes.Of<"gethiddenproperty">
type Properties = ExecutorTypes.Table

type Property = {
    Name: string,
    Permits: { Read: unknown },
    Type: { EngineType: string },
}

export type Member = {
    Object: Instance,
    Name: string,
    Type: string,
    IsScriptable: boolean,
    Label: string,
}

type HiddenValues<T> = {
    ClassName: "BinaryStringValue" | "BlockMesh" | "ViewportFrame",
    Name: string,
    Values: { T },
}

type KnownClass =
    "Attachment"
    | "Beam"
    | "BlockMesh"
    | "ClickDetector"
    | "Decal"
    | "Fire"
    | "Folder"
    | "Humanoid"
    | "Model"
    | "Part"
    | "ParticleEmitter"
    | "PointLight"
    | "ProximityPrompt"
    | "Smoke"
    | "Sound"
    | "TextLabel"
    | "Trail"
    | "ViewportFrame"

local Reflection = {}

local KnownClasses: { KnownClass } = {
    "Attachment",
    "Beam",
    "BlockMesh",
    "ClickDetector",
    "Decal",
    "Fire",
    "Folder",
    "Humanoid",
    "Model",
    "Part",
    "ParticleEmitter",
    "PointLight",
    "ProximityPrompt",
    "Smoke",
    "Sound",
    "TextLabel",
    "Trail",
    "ViewportFrame",
}

function Reflection.CanWrite(Container: unknown, Key: string, Value: unknown): boolean
    return (pcall(Env.NewIndex, Container, Key, Value))
end

function Reflection.CanRead(Object: Object, Name: string): boolean
    local Success: boolean, Value: unknown = pcall(Env.Index, Object, Name)

    if not Success or not string.find(Name, "^%l") then
        return Success
    end

    local Twin: string = string.upper(string.sub(Name, 1, 1)) .. string.sub(Name, 2)
    local ReadsTwin: boolean = pcall(Env.Index, Object, Twin)

    return not ReadsTwin or Reflection.CanWrite(Object, Name, Value)
end

function Reflection.Restore(Set: SetScriptable, Object: Object, Name: string, State: boolean): ()
    pcall(Set, Object, Name, State)

    if Reflection.CanRead(Object, Name) ~= State then
        pcall(Set, Object, Name, not State)
    end
end

function Reflection.Repair(Object: Object, Name: string, Before: boolean): ()
    local Set = Env.Find("setscriptable")

    if Set and Reflection.CanRead(Object, Name) ~= Before then
        Reflection.Restore(Set, Object, Name, Before)
    end
end

function Reflection.Guard(Test: Types.TestBase, Object: Object, Name: string): ()
    local Before: boolean = Reflection.CanRead(Object, Name)

    Test:Defer(function(): ()
        Reflection.Repair(Object, Name, Before)
    end)
end

function Reflection.Hide(Test: Types.TestBase, Object: Object, Name: string): ()
    if not Reflection.CanRead(Object, Name) then
        return
    end

    local Set = Env.Find("setscriptable")

    if type(Set) == "function" then
        Test:Defer(function(): ()
            Reflection.Restore(Set, Object, Name, true)
        end)
        Reflection.Restore(Set, Object, Name, false)
    end

    if Reflection.CanRead(Object, Name) then
        Test:Skip(`{Object.ClassName}.{Name} is scriptable now and cannot be hidden again, so this check cannot use it`)
    end
end

function Reflection.NeedWriter(Test: Types.TestBase): SetHidden
    local Set, Fire, Size: number = Test:Need("sethiddenproperty"), Test:Make("Fire"), Values.RandomNumber(6, 20)

    pcall(Set, Fire, "size_xml", Size)

    if Fire.Size ~= Size then
        Test:Skip(
            "sethiddenproperty does not change a property, so this check has no value to look for. See its own result"
        )
    end

    return Set
end

function Reflection.NeedReader(Test: Types.TestBase): GetHidden
    local Get, Fire = Test:Need("gethiddenproperty"), Test:Make("Fire", { Size = Values.RandomNumber(6, 20) })
    local Success: boolean, Size: unknown = pcall(Get, Fire, "size_xml")

    if not Success or Size ~= Fire.Size then
        Test:Skip(
            "gethiddenproperty does not read a property, so this check cannot look at the result. See its own result"
        )
    end

    return Get
end

local function ListProperties(ClassName: string): { Property }?
    local Success: boolean, List: any = pcall(function(): any
        return game:GetService("ReflectionService"):GetPropertiesOfClass(ClassName, {
            Security = SecurityCapabilities.new(table.unpack(Enum.SecurityCapability:GetEnumItems())),
        })
    end)

    return Success and type(List) == "table" and List or nil
end

local function IsReadableByAll(Property: Property): boolean
    return tostring(Property.Permits.Read) == ""
end

local function CheckLooksNew(Test: Types.TestBase, Copy: Instance): ()
    local Reason: string = "of the clone, because only the hidden property may hold the value"
    local New: Instance, Attribute: string? = Instance.new(Copy.ClassName), next(Copy:GetAttributes())

    Test:Equal(Attribute, nil, `the first attribute {Reason}`)
    Test:Equal(Copy:GetTags()[1], nil, `the first tag {Reason}`)
    Test:Equal(Copy:GetChildren()[1], nil, `the first child {Reason}`)

    for _, v: Property in ListProperties(Copy.ClassName) or {} do
        if IsReadableByAll(v) then
            Test:Equal(Env.Read(Copy, v.Name), Env.Read(New, v.Name), `{v.Name} {Reason}`)
        end
    end
end

function Reflection.HiddenNumbers(): HiddenValues<number>
    local Hidden: { HiddenValues<number> } = {
        { ClassName = "BlockMesh", Name = "Bulge", Values = {} },
        { ClassName = "BlockMesh", Name = "Bevel", Values = {} },
        { ClassName = "ViewportFrame", Name = "CameraFieldOfView", Values = {} },
    }
    local Picked: HiddenValues<number> = Values.Shuffle(Hidden)[1]

    for Position: number = 1, 3 do
        Picked.Values[Position] = Values.RandomNumber(Position * 64, Position * 64 + 63) / 1024
    end

    return Picked
end

function Reflection.CheckClones<T>(
    Test: Types.Test,
    Write: SetHidden,
    Hidden: HiddenValues<T>,
    Check: (Copy: Instance, Value: T) -> ()
): ()
    local Copies: { { Copy: Instance, Value: T } } = {}

    for Position: number, v: T in Hidden.Values do
        local Object = Test:Make(Hidden.ClassName)

        Test:Runs(`sethiddenproperty for {Hidden.Name}`, Write, Object, Hidden.Name, v)
        Copies[Position] = {
            Copy = Instances.Clone(Test, Object),
            Value = v,
        }
    end

    for _, v: { Copy: Instance, Value: T } in Values.Shuffle(Copies) do
        CheckLooksNew(Test, v.Copy)
        Check(v.Copy, v.Value)
    end
end

function Reflection.NewImage(Test: Types.TestBase): EditableImage
    local Success: boolean, Image: any = pcall(function(): any
        return game:GetService("AssetService"):CreateEditableImage({
            Size = Vector2.new(4, 4),
        })
    end)

    if not Success or Values.TypeOf(Image) ~= "Object" then
        Test:Skip("this game cannot make an EditableImage, the only kind of Object that is not an Instance here")
    end

    Test:Defer(function(): ()
        Image:Destroy()
    end)

    return Image
end

function Reflection.RandomMembers(Test: Types.TestBase): { Member }
    local Found: { Member }, Hidden: number = {}, 0

    for Position: number, ClassName: KnownClass in Values.Shuffle(KnownClasses) do
        local Object = Test:Make(ClassName)
        local List: { Property } = ListProperties(ClassName)
            or Test:Skip("this client has no ReflectionService that lists the properties of a class")

        for _, v: Property in Values.Shuffle(List) do
            local IsScriptable: boolean = v.Permits.Read ~= nil

            if Reflection.CanRead(Object, v.Name) ~= IsScriptable then
                continue
            end

            Hidden += IsScriptable and 0 or 1
            table.insert(Found, {
                Object = Object,
                Name = v.Name,
                Type = v.Type.EngineType,
                IsScriptable = IsScriptable,
                Label = `{ClassName}.{v.Name}`,
            })
        end

        if Position >= 3 and Hidden >= 5 then
            break
        end
    end

    return Found
end

function Reflection.ReadAll(Test: Types.Test, Object: Object): Properties
    return Test:Type(Test:Runs(`the call with a {Object.ClassName}`, Test.Target, Object), "table", "the return value")
end

local function IsNameList(Result: Properties): boolean
    return type(rawget(Result, 1)) == "string"
end

function Reflection.HasProperty(Result: Properties, Name: string): boolean
    if IsNameList(Result) then
        return table.find(Result, Name) ~= nil
    end

    return Result[Name] ~= nil
end

function Reflection.NoteNameList(Test: Types.TestBase, Result: Properties): ()
    if IsNameList(Result) then
        Test:Note("this executor returns a list of names. Most executors return a dictionary with the values")
    end
end

function Reflection.CheckProperty(Test: Types.TestBase, Result: Properties, Name: string, Value: unknown): ()
    if IsNameList(Result) then
        Test:True(Reflection.HasProperty(Result, Name), `whether the list of names has {Name}`)
        return
    end

    Test:Equal(Result[Name], Value, `the value of {Name}`)
end

function Reflection.NeedValues(Test: Types.TestBase, Result: Properties): ()
    if IsNameList(Result) then
        Test:Skip("this executor returns only the names of the properties, so there are no values to compare")
    end
end

function Reflection.ComparePrinted(Test: Types.TestBase, Get: () -> number): ()
    local Print = Witness.Game(Test).printidentity
    local Printed: { [string]: number? }, Returned: { [string]: number } = {}, {}
    local Count: number = 0

    Test:Connect(game:GetService("LogService").MessageOut, function(Text: string): ()
        local Label: string?, Number: string? = string.match(Text, "^identity of (%a+) (%d+)%s*$")

        if Label and Returned[Label] ~= nil then
            Count += 1
            Printed[Label] = tonumber(Number)
        end
    end)

    Identity.Apart(Test, function(): ()
        for _, v: number in Values.Shuffle({ 2, 3, 8 }) do
            local Label: string = Values.RandomName()

            Identity.Write(v)
            task.wait()
            Returned[Label] = Get()
            Print(`identity of {Label}`)
        end
    end)

    if not Test:Until(function(): boolean
        return Count >= 3
    end) then
        Test:Skip("the text of printidentity did not reach LogService.MessageOut")
    end

    for Label: string, v: number in Returned do
        Test:Equal(v, Printed[Label], "the return value, compared with the number that printidentity printed")
    end
end

return Reflection
