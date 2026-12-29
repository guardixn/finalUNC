local Env = require("@finalUNC/Core/Env")
local Types = require("@finalUNC/Types")

local ModelFiles = {}

local HeaderSize: number = 32
local ChunkHeaderSize: number = 16
local ZstandardMagic: string = "\40\181\47\253"
local PublicHat: string = "rbxassetid://1028606"
local LoaderNames: { string } = { "getobjects", "GetObjects", "getobjectsasync", "get_objects" }
local Extensions: { string } = { "", ".rbxm", ".rbxmx", ".rbxl", ".rbxlx" }

local SampleFile: string = [[
<roblox version="4">
    <Item class="Folder" referent="A">
        <Properties>
            <string name="Name">NAME</string>
        </Properties>
        <Item class="StringValue" referent="B">
            <Properties>
                <string name="Name">Child</string>
                <string name="Value">VALUE</string>
            </Properties>
        </Item>
    </Item>
</roblox>]]

local Entities: { [string]: string } = {
    lt = "<",
    gt = ">",
    amp = "&",
    quot = '"',
    apos = "'",
}

function ModelFiles.IsBinary(Content: string): boolean
    return string.sub(Content, 1, 8) == "<roblox!"
end

function ModelFiles.HasHeader(Content: string): boolean
    return ModelFiles.IsBinary(Content) or string.find(string.sub(Content, 1, 1000), "<roblox ", 1, true) ~= nil
end

function ModelFiles.Count(Content: string): number
    return (string.unpack("<i4", Content, 21))
end

local function Unpack(Test: Types.Test, Data: string, Size: number): string?
    local IsZstandard: boolean = string.sub(Data, 1, 4) == ZstandardMagic
    local Decompress = Test:Find(IsZstandard and "zstddecompress" or "lz4decompress")
    local Success: boolean, Text: any = pcall(Decompress, Data, not IsZstandard and Size or nil)

    return Success and type(Text) == "string" and #Text == Size and Text or nil
end

local function ReadBinary(Test: Types.Test, Content: string): string?
    local Parts: { string }, Position: number = {}, HeaderSize + 1

    while Position + ChunkHeaderSize <= #Content do
        local _, Packed: number, Size: number = string.unpack("<c4I4I4", Content, Position)
        local Length: number = Packed > 0 and Packed or Size
        local Start: number = Position + ChunkHeaderSize
        local Data: string? = string.sub(Content, Start, Start + Length - 1)

        if Packed > 0 then
            Data = Unpack(Test, Data, Size)
        end

        if not Data then
            return nil
        end

        table.insert(Parts, Data)
        Position = Start + Length
    end

    return table.concat(Parts, "\n")
end

local function ReadEntity(Name: string): string?
    local Decimal: string?, Hex: string? = string.match(Name, "^#(%d+)$"), string.match(Name, "^#x(%x+)$")
    local Code: number? = Decimal and tonumber(Decimal) or Hex and tonumber(Hex, 16) or nil

    return Entities[Name] or Code and Code < 256 and string.char(Code) or nil
end

function ModelFiles.Text(Test: Types.Test, Content: string): string?
    if ModelFiles.IsBinary(Content) then
        return ReadBinary(Test, Content)
    end

    return (string.gsub(Content, "&(#?%w+);", ReadEntity))
end

function ModelFiles.NeedText(Test: Types.Test, Content: string): string
    return ModelFiles.Text(Test, Content)
        or Test:Skip("the file is compressed, and lz4decompress or zstddecompress of this executor cannot read it")
end

function ModelFiles.Holds(Test: Types.Test, Text: string, Words: { string }, Where: string): ()
    for _, v: string in Words do
        Test:True(string.find(Text, v, 1, true) ~= nil, `{Where} contains {v}`)
    end
end

local function IsList(Value: any): boolean
    return type(Value) == "table" and typeof(rawget(Value, 1)) == "Instance"
end

local function CallMethod(Id: string): any
    return game:GetObjects(Id)
end

local function DestroyLater(Test: Types.Test, Objects: { any }): { any }
    Test:Defer(function()
        for _, v: any in Objects do
            v:Destroy()
        end
    end)

    return Objects
end

function ModelFiles.Try(Test: Types.Test, Load: any, Id: string): (any, string?)
    local Success: boolean, Result: any = pcall(Load, Id)

    if Success and IsList(Result) then
        return DestroyLater(Test, Result), nil
    end

    return nil, Success and `it returned {Test.Describe(Result)}` or `the error {tostring(Result)}`
end

function ModelFiles.Read(Test: Types.Test, Id: string): (any, string?)
    local Objects, Problem: string? = ModelFiles.Try(Test, CallMethod, Id)

    local Load: any = Env.FindFirst(LoaderNames)

    if not Objects and Load then
        Objects = ModelFiles.Try(Test, Load, Id)
    end

    return Objects, Problem
end

function ModelFiles.Method(Test: Types.Test, Id: string): (any, string?)
    return ModelFiles.Try(Test, CallMethod, Id)
end

function ModelFiles.Asset(Test: Types.Test, Content: string): string?
    local Write, GetAsset = Test:Find("writefile"), Test:Find("getcustomasset")
    local Path: string = Test:Path(ModelFiles.IsBinary(Content) and ".rbxm" or ".rbxmx")
    local Success: boolean, Id: any = pcall(function()
        Write(Path, Content)

        return GetAsset(Path)
    end)

    return Success and type(Id) == "string" and Id or nil
end

function ModelFiles.Open(Test: Types.Test, Content: string): (any, string?)
    local Id: string? = ModelFiles.Asset(Test, Content)

    if not Id then
        return nil, "writefile and getcustomasset did not give a content ID for a model file"
    end

    return ModelFiles.Read(Test, Id)
end

function ModelFiles.Public(Test: Types.Test): (any, string?)
    return ModelFiles.Read(Test, PublicHat)
end

function ModelFiles.Sample(Name: string, Value: string): string
    local Text: string = string.gsub(SampleFile, "%u%u%u%u+", {
        NAME = Name,
        VALUE = Value,
    })

    return Text
end

function ModelFiles.NeedOpen(Test: Types.Test, Content: string): { any }
    local Objects, Problem: string? = ModelFiles.Open(Test, Content)

    if Objects then
        return Objects
    end

    if ModelFiles.Open(Test, ModelFiles.Sample("Control", "text")) then
        Test:Fail("the load of the saved file with game:GetObjects", "a table with the saved Instance", Problem)
    end

    return Test:Skip("game:GetObjects does not load a file in this executor, see its own result")
end

local function ReadOptions(Test: Types.Test, Base: string, Decompile: boolean): any
    local New = Test:Find("SaveInstanceOptions.new")

    if not New then
        return {
            FileName = Base,
            FilePath = Base,
            Decompile = Decompile,
            noscripts = not Decompile,
            NilInstances = false,
            CopyToClipboard = false,
            SafeMode = false,
            KillAllScripts = false,
            ShutdownWhenDone = false,
            AntiIdle = false,
            ReadMe = false,
            ShowStatus = false,
        }
    end

    local Success: boolean, Options: any = pcall(New)

    if not Success or Options == nil then
        Test:Skip("SaveInstanceOptions.new does not work in this executor, see its own result")
    end

    for Key: string, Value: any in
        {
            FileName = Base,
            FilePath = Base,
            DecompileScripts = Decompile,
            CopyToClipboard = false,
            DisableCompression = true,
        }
    do
        pcall(Env.NewIndex, Options, Key, Value)
    end

    return Options
end

local function ReadFolder(Test: Types.Test, Folder: string): { string }
    local Success: boolean, Result: any = pcall(Test:Need("listfiles"), Folder)

    return Success and type(Result) == "table" and Result or {}
end

local function IsModel(Path: string): boolean
    return string.find(string.lower(Path), "%.rbx[ml]?x?$") ~= nil and not string.find(Path, "finalUNC-", 1, true)
end

local function NeedVisibleFolder(Test: Types.Test): ()
    local Folder: string = Test:Path()

    if not pcall(Test:Need("makefolder"), Folder) then
        Test:Skip("makefolder does not work in this executor, see its own result")
    end

    for _, v: string in ReadFolder(Test, "") do
        if string.find(v, Folder, 1, true) then
            return
        end
    end

    Test:Skip(
        `listfiles does not show a new folder, so this check cannot see if {Test.Definition.Name} would overwrite one of your files`
    )
end

local function ProtectFiles(Test: Types.Test): ()
    local IsFolder = Test:Need("isfolder")

    for _, v: string in ReadFolder(Test, "") do
        if IsModel(v) then
            Test:Skip(
                `the workspace folder has the Roblox file {v}. An executor that ignores the file name could overwrite it, so move it to another folder to run this check`
            )
        end

        local Success: boolean, Result: any = pcall(IsFolder, v)

        for _, Inner: string in (Success and Result == true and ReadFolder(Test, v) or {}) do
            if IsModel(Inner) and string.find(Inner, tostring(game.PlaceId), 1, true) then
                Test:Skip(
                    `the workspace folder has a saved copy of this place, {Inner}. An executor that ignores the file name could overwrite it, so move it to another folder to run this check`
                )
            end
        end
    end
end

local function FindFile(Test: Types.Test, Base: string, Before: { string }): string?
    local IsFile = Test:Need("isfile")

    for _, v: string in Extensions do
        if IsFile(`{Base}{v}`) then
            return `{Base}{v}`
        end
    end

    for _, v: string in ReadFolder(Test, "") do
        if not table.find(Before, v) and (IsModel(v) or string.find(v, Base, 1, true)) and IsFile(v) then
            return v
        end
    end

    return nil
end

local function ReadStable(Test: Types.Test, Path: string, Largest: number): any
    local ReadFile, Content: any, Stable: number = Test:Need("readfile"), nil, 0

    Test:Until(function(): boolean
        local Success: boolean, Result: any = pcall(ReadFile, Path)

        Stable = Success and Result == Content and Stable + 1 or 0
        Content = Success and Result

        return type(Content) == "string" and (#Content > Largest or Stable >= 10 and #Content > HeaderSize)
    end, 15)

    return Content
end

local function RemoveLater(Test: Types.Test, Path: string, Base: string): boolean
    local Name: string = string.gsub(Path, "^%.[/\\]", "")

    if string.sub(Name, 1, #Base) ~= Base or not Test.IsTemporary(Name) then
        Test:Note(
            `the executor wrote {string.match(Name, "[^/\\]+$")}, not {Base}. finalUNC deletes only files with its own names, so you can delete this one by hand`
        )

        return false
    end

    Test:Defer(function()
        Test.Clear(Name)
    end)

    return true
end

function ModelFiles.Save(Test: Types.Test, Settings: { [string]: any }, Action: (any) -> ()): any
    NeedVisibleFolder(Test)

    if not Settings.IsKnown then
        ProtectFiles(Test)
    end

    local Base: string, Before: { string } = Test:Path(), ReadFolder(Test, "")
    local Path: string? = nil

    Test:Runs(Test.Definition.Name, Action, ReadOptions(Test, Base, Settings.Decompile))
    Test:Until(function(): string?
        Path = FindFile(Test, Base, Before)

        return Path
    end, 15)

    if not Path then
        Test:Fail(
            "the new file in the workspace folder",
            `a new Roblox file with the name {Base}`,
            "no new Roblox file after 15 seconds"
        )
    end

    local HasName: boolean = RemoveLater(Test, Path, Base)
    local Content: string = Test:Type(ReadStable(Test, Path, Settings.Largest), "string", "the content of the file")

    if #Content > Settings.Largest then
        Test:Fail(
            "the size of the file",
            `less than {Settings.Largest} bytes for {Settings.What}`,
            `{#Content} bytes, so the file has more than that`
        )
    end

    return {
        Path = Path,
        HasName = HasName,
        Content = Content,
    }
end

return ModelFiles
