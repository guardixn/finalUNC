--!strict
local ContentProvider: ContentProvider = game:GetService("ContentProvider")

type Found = {
    Object: Instance,
    Distance: number
}

local BatchSize: number = 6
local Wide: number = 1.45
local Slant: number = 1.76

local Assets = {}

local function GetKey(Object: Instance): string?
    if Object:IsA("MeshPart") then
        return `{Object.MeshId}{Object.TextureID}`
    end

    if Object:IsA("Decal") then
        return Object.Texture
    end

    return Object:IsA("SpecialMesh") and Object.MeshId or nil
end

local function IsSeen(Way: Vector3, Look: Vector3, Radius: number): boolean
    local Depth: number = Way:Dot(Look)
    local Side: number = math.sqrt(math.max(Way:Dot(Way) - Depth * Depth, 0))

    return Depth > -Radius and Side <= math.max(Depth, 0) * Wide + Radius * Slant
end

local function Sort(List: {Found}): {Instance}
    local Result: {Instance} = {}
    table.sort(List, function(a: Found, b: Found)
        return a.Distance < b.Distance
    end)
    for Index: number, v: Found in List do
        Result[Index] = v.Object
    end

    return Result
end

function Assets.Find(Eye: Vector3, Look: Vector3, Reach: number): ({Instance}, {Instance})
    local Near: {[string]: Found}, Rest: {[string]: Found} = {}, {}
    for _, v: Instance in workspace:GetDescendants() do
        local Key: string? = GetKey(v)
        local Body: BasePart? = Key and (v:IsA("BasePart") and v or v:FindFirstAncestorWhichIsA("BasePart")) or nil
        if not Key or not Body or Key == "" then
            continue
        end

        local Way: Vector3 = Body.Position - Eye
        local List: {[string]: Found} = Way.Magnitude < Reach and IsSeen(Way, Look, Body.Size.Magnitude / 2) and Near or Rest
        local Known: Found? = List[Key]
        if not Known or Known.Distance > Way.Magnitude then
            List[Key] = {Object = v, Distance = Way.Magnitude}
        end
    end

    local First: {Found}, Later: {Found} = {}, {}
    for _, v: Found in Near do
        table.insert(First, v)
    end

    for Key: string, v: Found in Rest do
        if not Near[Key] then
            table.insert(Later, v)
        end
    end

    return Sort(First), Sort(Later)
end

local function Fetch(List: {Instance}, From: number): number
    local Batch: {Instance} = {}
    for Index = From, math.min(From + BatchSize - 1, #List) do
        table.insert(Batch, List[Index])
    end

    pcall(function()
        ContentProvider:PreloadAsync(Batch)
    end)

    return #Batch
end

function Assets.Load(List: {Instance}, Progress: (Share: number) -> ()): ()
    local Loaded: number = 0
    for Index = 1, #List, BatchSize do
        task.spawn(function()
            local Count: number = Fetch(List, Index)

            Loaded += Count
            Progress(Loaded / #List)
        end)
    end
end

function Assets.LoadSlowly(List: {Instance}): ()
    for Index = 1, #List, BatchSize do
        Fetch(List, Index)
        task.wait()
    end
end

return Assets