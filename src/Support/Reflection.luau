local Env = require("@finalUNC/Core/Env")
local Identity = require("@finalUNC/Support/Identity")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")
local Witness = require("@finalUNC/Support/Witness")

local Reflection = {}

local HiddenNumbers: { { string } } =
    { { "BlockMesh", "Bulge" }, { "BlockMesh", "Bevel" }, { "ViewportFrame", "CameraFieldOfView" } }

local KnownClasses: { string } = {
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

function Reflection.CanWrite(Container: any, Key: any, Value: any): boolean
    return (pcall(Env.NewIndex, Container, Key, Value))
end

function Reflection.CanRead(Container: any, Key: any): boolean
    local Success: boolean, Value: any = pcall(Env.Index, Container, Key)

    if not Success or not string.find(Key, "^%l") then
        return Success
    end

    local Twin: string = string.upper(string.sub(Key, 1, 1)) .. string.sub(Key, 2)
    local ReadsTwin: boolean = pcall(Env.Index, Container, Twin)

    return not ReadsTwin or Reflection.CanWrite(Container, Key, Value)
end

function Reflection.Restore(Set: any, Object: any, Name: string, State: boolean): ()
    pcall(Set, Object, Name, State)

    if Reflection.CanRead(Object, Name) ~= State then
        pcall(Set, Object, Name, not State)
    end
end

function Reflection.Repair(Object: any, Name: string, Before: boolean): ()
    local Set: any = Env.Find("setscriptable")

    if Set and Reflection.CanRead(Object, Name) ~= Before then
        Reflection.Restore(Set, Object, Name, Before)
    end
end

function Reflection.Guard(Test: Types.Test, Object: any, Name: string): ()
    local Before: boolean = Reflection.CanRead(Object, Name)

    Test:Defer(function()
        Reflection.Repair(Object, Name, Before)
    end)
end

function Reflection.Hide(Test: Types.Test, Object: any, Name: string): ()
    if not Reflection.CanRead(Object, Name) then
        return
    end

    local Set: any = Env.Find("setscriptable")

    if type(Set) == "function" then
        Test:Defer(function()
            Reflection.Restore(Set, Object, Name, true)
        end)
        Reflection.Restore(Set, Object, Name, false)
    end

    if Reflection.CanRead(Object, Name) then
        Test:Skip(`{Object.ClassName}.{Name} is scriptable now and cannot be hidden again, so this check cannot use it`)
    end
end

function Reflection.NewHiddenNumber(Test: Types.Test): (any, string, number)
    local ClassName: string, Name: string = table.unpack(Values.Shuffle(HiddenNumbers)[1])

    return Test:Make(ClassName), Name, Values.RandomNumber(64, 255) / 1024
end

function Reflection.NeedWriter(Test: Types.Test): any
    local Set = Test:Need("sethiddenproperty")
    local Fire, Size: number = Test:Make("Fire"), Values.RandomNumber(6, 20)

    pcall(Set, Fire, "size_xml", Size)

    if Fire.Size ~= Size then
        Test:Skip(
            "sethiddenproperty does not change a property, so this check has no value to look for. See its own result"
        )
    end

    return Set
end

function Reflection.NewImage(Test: Types.Test): any
    local Success: boolean, Image: any = pcall(function(): any
        return game:GetService("AssetService"):CreateEditableImage({
            Size = Vector2.new(4, 4),
        })
    end)

    if not Success or Values.TypeOf(Image) ~= "Object" then
        Test:Skip("this game cannot make an EditableImage, the only kind of Object that is not an Instance here")
    end

    Test:Defer(function()
        Image:Destroy()
    end)

    return Image
end

function Reflection.RandomMembers(Test: Types.Test): { any }
    local Found: { any }, Hidden: number = {}, 0

    for Position: number, Class: string in Values.Shuffle(KnownClasses) do
        local Object = Test:Make(Class)
        local Success: boolean, Members: any = pcall(function(): any
            local Filter: any = {
                Security = SecurityCapabilities.new(table.unpack(Enum.SecurityCapability:GetEnumItems())),
            }

            return game:GetService("ReflectionService"):GetPropertiesOfClass(Class, Filter)
        end)

        if not Success or type(Members) ~= "table" then
            Test:Skip("this client has no ReflectionService that lists the properties of a class")
        end

        for _, v: any in Values.Shuffle(Members) do
            local IsScriptable: boolean = v.Permits.Read ~= nil

            if Reflection.CanRead(Object, v.Name) == IsScriptable then
                Hidden += IsScriptable and 0 or 1
                Found[#Found + 1] = {
                    Object = Object,
                    Name = v.Name,
                    Type = v.Type.EngineType,
                    IsScriptable = IsScriptable,
                    Label = `{Class}.{v.Name}`,
                }
            end
        end

        if Position >= 3 and Hidden >= 5 then
            break
        end
    end

    return Found
end

function Reflection.ReadAll(Test: Types.Test, Object: any): any
    local What: string = `the call with a {Object.ClassName}`

    return Test:Type(Test:Runs(What, Test.Target, Object), "table", "the return value")
end

local function IsNameList(Properties: any): boolean
    return type(rawget(Properties, 1)) == "string"
end

function Reflection.HasProperty(Properties: any, Name: string): boolean
    if IsNameList(Properties) then
        return table.find(Properties, Name) ~= nil
    end

    return Properties[Name] ~= nil
end

function Reflection.NoteNameList(Test: Types.Test, Properties: any): ()
    if IsNameList(Properties) then
        Test:Note("this executor returns a list of names. Most executors return a dictionary with the values")
    end
end

function Reflection.CheckProperty(Test: Types.Test, Properties: any, Name: string, Value: any): ()
    if IsNameList(Properties) then
        Test:True(Reflection.HasProperty(Properties, Name), `whether the list of names has {Name}`)
        return
    end

    Test:Equal(Properties[Name], Value, `the value of {Name}`)
end

function Reflection.NeedValues(Test: Types.Test, Properties: any): ()
    if IsNameList(Properties) then
        Test:Skip("this executor returns only the names of the properties, so there are no values to compare")
    end
end

function Reflection.ComparePrinted(Test: Types.Test, Get: () -> any): ()
    local Print = Witness.Game(Test).printidentity
    local Printed: { [string]: number }, Returned: { [string]: any } = {}, {}
    local Count: number = 0

    Test:Connect(game:GetService("LogService").MessageOut, function(Text: string)
        local Label: string?, Number: string? = string.match(Text, "^identity of (%a+) (%d+)%s*$")

        if Label and Returned[Label] ~= nil then
            Count += 1
            Printed[Label] = tonumber(Number)
        end
    end)

    Identity.Apart(Test, function()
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

    for Label: string, v: any in Returned do
        Test:Equal(v, Printed[Label], "the return value, compared with the number that printidentity printed")
    end
end

return Reflection
