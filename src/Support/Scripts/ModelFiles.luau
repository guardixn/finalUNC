local Compression = require("@finalUNC/Support/Scripts/Compression")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")

type Load = (Id: string) -> unknown
export type SaveOptions = ExecutorTypes.SaveInstanceOptions | { [string]: any }

export type SaveSettings = {
    What: string,
    Largest: number,
    Decompile: boolean,
    IsKnown: boolean?,
}

export type SavedFile = {
    HasName: boolean,
    Content: string,
}

local ModelFiles = {}

local HeaderSize: number, ChunkHeaderSize: number, CountOffset: number = 32, 16, 20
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
    return buffer.readi32(buffer.fromstring(Content), CountOffset)
end

local function Decompress(Data: string, Size: number): string?
    if string.sub(Data, 1, #ZstandardMagic) == ZstandardMagic then
        return Compression.FromZstandard(Data)
    end

    return Compression.FromLz4(Data, Size)
end

local function ReadBinary(Content: string): string?
    local Source: buffer, Parts: { string }, Position: number = buffer.fromstring(Content), {}, HeaderSize

    while Position + ChunkHeaderSize < #Content do
        local Packed: number, Size: number = buffer.readu32(Source, Position + 4), buffer.readu32(Source, Position + 8)
        local Start: number, Length: number = Position + ChunkHeaderSize, Packed > 0 and Packed or Size
        local Data: string = string.sub(Content, Start + 1, Start + Length)
        local Text: string? = Packed > 0 and Decompress(Data, Size) or Packed == 0 and Data or nil

        if not Text then
            return nil
        end

        table.insert(Parts, Text)
        Position = Start + Length
    end

    return table.concat(Parts, "\n")
end

local function ReadEntity(Name: string): string
    local Decimal: string?, Hex: string? = string.match(Name, "^#(%d+)$"), string.match(Name, "^#x(%x+)$")
    local Code: number? = Decimal and tonumber(Decimal) or Hex and tonumber(Hex, 16) or nil

    return Entities[Name] or Code and Code < 256 and string.char(Code) or `&{Name};`
end

function ModelFiles.Text(Content: string): string?
    if ModelFiles.IsBinary(Content) then
        return ReadBinary(Content)
    end

    return (string.gsub(Content, "&(#?%w+);", ReadEntity))
end

function ModelFiles.NeedText(Test: Types.TestBase, Content: string): string
    return ModelFiles.Text(Content)
        or Test:Fail("the data in the file", "chunks that LZ4 or Zstandard can unpack", "other data")
end

function ModelFiles.Holds(Test: Types.TestBase, Text: string, Words: { string }, Where: string): ()
    for _, v: string in Words do
        Test:True(string.find(Text, v, 1, true) ~= nil, `{Where} contains {v}`)
    end
end

local function CallMethod(Id: string): unknown
    return game:GetObjects(Id)
end

local function DestroyLater(Test: Types.TestBase, Objects: { Instance }): { Instance }
    Test:Defer(function(): ()
        for _, v: Instance in Objects do
            v:Destroy()
        end
    end)

    return Objects
end

function ModelFiles.Try(Test: Types.TestBase, Load: Load, Id: string): ({ Instance }?, string)
    local Success: boolean, Result: any = pcall(Load, Id)

    if Success and type(Result) == "table" and typeof(rawget(Result, 1)) == "Instance" then
        return DestroyLater(Test, Result), ""
    end

    return nil, Success and `it returned {Test.Describe(Result)}` or `the error {tostring(Result)}`
end

function ModelFiles.Method(Test: Types.TestBase, Id: string): ({ Instance }?, string)
    return ModelFiles.Try(Test, CallMethod, Id)
end

function ModelFiles.Read(Test: Types.TestBase, Id: string): ({ Instance }?, string)
    local Objects: { Instance }?, Problem: string = ModelFiles.Method(Test, Id)
    local Load = Env.FindFirst(LoaderNames)

    if not Objects and Load then
        Objects = ModelFiles.Try(Test, Load, Id)
    end

    return Objects, Problem
end

function ModelFiles.Asset(Test: Types.TestBase, Content: string): string?
    local Write, GetAsset = Test:Find("writefile"), Test:Find("getcustomasset")
    local Path: string = Test:Path(ModelFiles.IsBinary(Content) and ".rbxm" or ".rbxmx")

    if not Write or not GetAsset then
        return nil
    end

    local Success: boolean, Id: any = pcall(function(): string
        Write(Path, Content)

        return GetAsset(Path)
    end)

    return Success and type(Id) == "string" and Id or nil
end

function ModelFiles.Open(Test: Types.TestBase, Content: string): ({ Instance }?, string)
    local Id: string? = ModelFiles.Asset(Test, Content)

    if not Id then
        return nil, "writefile and getcustomasset did not give a content ID for a model file"
    end

    return ModelFiles.Read(Test, Id)
end

function ModelFiles.Public(Test: Types.TestBase): { Instance }?
    return (ModelFiles.Read(Test, PublicHat))
end

function ModelFiles.Sample(Name: string, Value: string): string
    return (string.gsub(SampleFile, "%u%u%u%u+", {
        NAME = Name,
        VALUE = Value,
    }))
end

function ModelFiles.NeedOpen(Test: Types.TestBase, Content: string): { Instance }
    local Objects: { Instance }?, Problem: string = ModelFiles.Open(Test, Content)

    if Objects then
        return Objects
    elseif ModelFiles.Open(Test, ModelFiles.Sample("Control", "text")) then
        Test:Fail("the load of the saved file with game:GetObjects", "a table with the saved Instance", Problem)
    end

    return Test:Skip("game:GetObjects does not load a file in this executor, see its own result")
end

local function NewOptions(Test: Types.TestBase, Base: string, Decompile: boolean): SaveOptions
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

    local Success: boolean, Options: SaveOptions? = pcall(New)

    if not Success or Options == nil then
        return Test:Skip("SaveInstanceOptions.new does not work in this executor, see its own result")
    end

    local Fields: { [string]: string | boolean } = {
        FileName = Base,
        FilePath = Base,
        DecompileScripts = Decompile,
        CopyToClipboard = false,
        DisableCompression = true,
    }

    for Key: string, Value: string | boolean in Fields do
        pcall(Env.NewIndex, Options, Key, Value)
    end

    return Options
end

local function ReadFolder(Test: Types.TestBase, Folder: string): { string }
    local Success: boolean, Result: any = pcall(Test:Need("listfiles"), Folder)

    return Success and type(Result) == "table" and Result or {}
end

local function IsModel(Path: string): boolean
    return string.find(string.lower(Path), "%.rbx[ml]?x?$") ~= nil and not string.find(Path, "finalUNC-", 1, true)
end

local function NeedVisibleFolder(Test: Types.TestBase): ()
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

local function ProtectFiles(Test: Types.TestBase): ()
    local IsFolder = Test:Need("isfolder")

    for _, v: string in ReadFolder(Test, "") do
        if IsModel(v) then
            Test:Skip(
                `the workspace folder has the Roblox file {v}. An executor that ignores the file name could overwrite it, so move it to another folder to run this check`
            )
        end

        local Success: boolean, Result: boolean = pcall(IsFolder, v)

        for _, Inner: string in Success and Result == true and ReadFolder(Test, v) or {} do
            if IsModel(Inner) and string.find(Inner, tostring(game.PlaceId), 1, true) then
                Test:Skip(
                    `the workspace folder has a saved copy of this place, {Inner}. An executor that ignores the file name could overwrite it, so move it to another folder to run this check`
                )
            end
        end
    end
end

local function FindFile(Test: Types.TestBase, Base: string, Before: { string }): string?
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

local function WaitForFile(Test: Types.TestBase, Base: string, Before: { string }): string
    local Path: string? = nil

    Test:Until(function(): boolean
        Path = FindFile(Test, Base, Before)

        return Path ~= nil
    end, 15)

    return Path
        or Test:Fail(
            "the new file in the workspace folder",
            `a new Roblox file with the name {Base}`,
            "no new Roblox file after 15 seconds"
        )
end

local function ReadStable(Test: Types.TestBase, Path: string, Largest: number): string
    local ReadFile, Content: string?, Repeats: number = Test:Need("readfile"), nil, 0

    Test:Until(function(): boolean
        local Success: boolean, Result: any = pcall(ReadFile, Path)

        Repeats = Success and Result == Content and Repeats + 1 or 0
        Content = Success and type(Result) == "string" and Result or nil

        return Content ~= nil and (#Content > Largest or Repeats >= 10 and #Content > HeaderSize)
    end, 15)

    return Test:Type(Content, "string", "the content of the file")
end

local function RemoveLater(Test: Types.TestBase, Path: string, Base: string): boolean
    local Name: string = string.gsub(Path, "^%.[/\\]", "")

    if string.sub(Name, 1, #Base) ~= Base or not Test.IsTemporary(Name) then
        Test:Note(
            `the executor wrote {string.match(Name, "[^/\\]+$")}, not {Base}. finalUNC deletes only files with its own names, so you can delete this one by hand`
        )

        return false
    end

    Test:Defer(function(): ()
        Test.Clear(Name)
    end)

    return true
end

function ModelFiles.Save(Test: Types.TestBase, Settings: SaveSettings, Save: (Options: SaveOptions) -> ()): SavedFile
    NeedVisibleFolder(Test)

    if not Settings.IsKnown then
        ProtectFiles(Test)
    end

    local Base: string, Before: { string } = Test:Path(), ReadFolder(Test, "")

    Test:Runs(Test.Definition.Name, Save, NewOptions(Test, Base, Settings.Decompile))

    local Path: string = WaitForFile(Test, Base, Before)
    local HasName: boolean = RemoveLater(Test, Path, Base)
    local Content: string = ReadStable(Test, Path, Settings.Largest)

    if #Content > Settings.Largest then
        Test:Fail(
            "the size of the file",
            `less than {Settings.Largest} bytes for {Settings.What}`,
            `{#Content} bytes, so the file has more than that`
        )
    end

    return {
        HasName = HasName,
        Content = Content,
    }
end

return ModelFiles
