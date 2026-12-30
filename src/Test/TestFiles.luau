local Env = require("@finalUNC/Shared/Env")
local Safe = require("@finalUNC/Shared/Safe")
local Values = require("@finalUNC/Shared/Values")

local TestFiles = {}

local NameLength: number = 14

local IsProbing: { [string]: boolean }, IsExact: { [string]: boolean } = {}, {}
local Kept: { string } = {}

local function IsTemporaryName(Name: string): boolean
    local Letters: string?, Ending: string? = string.match(Name, "^finalUNC%-([%l%d]+)(.*)$")

    if not Letters or not Ending or #Letters ~= NameLength then
        return false
    end

    return Ending == "" or string.find(Ending, "^[%.%-][%w%._%- ]+$") ~= nil and not string.find(Ending, "..", 1, true)
end

function TestFiles.IsTemporary(Path: string): boolean
    local Folder: string?, Name: string? = string.match(Path, "^([^/\\]+)/([^/\\]+)$")

    if not Folder or not Name then
        return IsTemporaryName(Path)
    end

    if not IsTemporaryName(Folder) or string.find(Folder, "[^%w%-]") or string.sub(Name, 1, #Folder) ~= Folder then
        return false
    end

    return IsTemporaryName(Name)
end

function TestFiles.NewName(Extension: string?): string
    local Name: string = `finalUNC-{Values.RandomText(NameLength)}{Extension or ""}`

    if not TestFiles.IsTemporary(Name) then
        error(`Test:Path cannot use the extension {tostring(Extension)}`, 0)
    end

    return Name
end

local function Ask(Name: string, Path: string): boolean
    local Action: any = Env.Resolve(Name)

    if type(Action) ~= "function" then
        return false
    end

    local Success: boolean, Found: unknown = Safe.Call(Action, Path)

    return Success and Found == true
end

local function Exists(Path: string): boolean
    return Ask("isfile", Path) or Ask("isfolder", Path)
end

local function Remove(Name: string, Path: string): ()
    Safe.Call((Env.Find(Name)), Path)
end

local function KeepIfPresent(Path: string): ()
    if Exists(Path) and not table.find(Kept, Path) then
        table.insert(Kept, Path)
    end
end

local function RemovesOnlyItsPath(Name: string, Folder: string): boolean
    local IsForFiles: boolean = Name == "delfile"
    local Targets: { string }, Neighbor: string =
        { `{Folder}/{Folder}.txt`, `{Folder}/{Folder}` }, `{Folder}/{Folder}-keep.txt`

    Safe.Call(Env.Resolve("makefolder"), Folder)
    Safe.Call(Env.Resolve("writefile"), Neighbor, "finalUNC")

    for _, v: string in Targets do
        if IsForFiles then
            Safe.Call(Env.Resolve("writefile"), v, "finalUNC")
        else
            Safe.Call(Env.Resolve("makefolder"), v)
        end
    end

    for Removed: number = 0, #Targets do
        if Removed > 0 then
            Remove(Name, Targets[Removed])
        end

        for Index: number, v: string in Targets do
            if Ask(IsForFiles and "isfile" or "isfolder", v) ~= (Index > Removed) then
                return false
            end
        end

        if not Ask("isfile", Neighbor) or not Ask("isfolder", Folder) then
            return false
        end
    end

    return true
end

local function Probe(Name: string): ()
    local Folder: string = TestFiles.NewName()

    if Exists(Folder) or Exists(`{Folder}/{Folder}`) then
        IsExact[Name] = false
        return
    end

    local Success: boolean, Result: unknown = pcall(RemovesOnlyItsPath, Name, Folder)

    IsExact[Name] = Success and Result == true

    if TestFiles.CanRemove("delfolder") and Ask("isfolder", Folder) then
        Remove("delfolder", Folder)
    end

    KeepIfPresent(Folder)
end

function TestFiles.CanRemove(Name: string): boolean
    if not IsProbing[Name] then
        IsProbing[Name] = true
        task.spawn(Probe, Name)
    end

    while IsExact[Name] == nil do
        Safe.Rest()
    end

    return IsExact[Name]
end

function TestFiles.Clear(Path: string): ()
    if not TestFiles.IsTemporary(Path) then
        error(`finalUNC does not delete {Path}, because it did not make that name`, 0)
    end

    local IsFile: boolean, IsFolder: boolean = Ask("isfile", Path), Ask("isfolder", Path)

    if IsFile and not IsFolder and TestFiles.CanRemove("delfile") and Ask("isfile", Path) then
        Remove("delfile", Path)
    elseif IsFolder and not IsFile and TestFiles.CanRemove("delfolder") and Ask("isfolder", Path) then
        Remove("delfolder", Path)
    end

    KeepIfPresent(Path)
end

local function ListTemporary(): { string }
    local Names: { string } = {}
    local Success: boolean, Paths: any = Safe.Call(Env.Resolve("listfiles"), "")

    if not Success or type(Paths) ~= "table" then
        return Names
    end

    for _, v: unknown in next, Paths do
        local Name: string? = type(v) == "string" and string.match(v, "([^/\\]+)$") or nil

        if Name and TestFiles.IsTemporary(Name) and not table.find(Names, Name) then
            table.insert(Names, Name)
        end
    end

    return Names
end

function TestFiles.ClearAll(): { string }
    for _, v: string in ListTemporary() do
        Safe.Call(TestFiles.Clear, v)
    end

    local Left: { string } = ListTemporary()

    for _, v: string in Kept do
        if Exists(v) and not table.find(Left, v) then
            table.insert(Left, v)
        end
    end

    return Left
end

return TestFiles
