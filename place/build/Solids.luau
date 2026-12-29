local GeometryService: GeometryService = game:GetService("GeometryService")

local Kept: {string} = {"Material", "Reflectance", "Transparency", "CastShadow", "CanCollide", "CanQuery"}
local SmoothAngle: number = 50
local RoundWidth: number = 1.2
local MostTriangles: number = 15000
local Options: {[string]: any} = {
    CollisionFidelity = Enum.CollisionFidelity.Box,
    RenderFidelity = Enum.RenderFidelity.Automatic,
    SplitApart = false
}

local Solids: {[string]: any} = {
    Upright = CFrame.Angles(0, 0, math.pi / 2),
    Single = "Single"
}

function Solids.Raw(Kind: Enum.PartType, Size: Vector3, CF: CFrame): Part
    local Object: Part = Instance.new("Part")
    Object.Shape = Kind
    Object.Anchored = true
    Object.TopSurface = Enum.SurfaceType.Smooth
    Object.BottomSurface = Enum.SurfaceType.Smooth
    Object.Size = Size
    Object.CFrame = CF

    return Object
end

function Solids.Combine(Parts: {BasePart}, Kind: string?): PartOperation
    local Name: string = `{Kind or "Union"}Async`
    local Rest: {BasePart} = table.move(Parts, 2, #Parts, 1, {})
    local Result: PartOperation = (GeometryService :: any)[Name](GeometryService, Parts[1], Rest, Options)[1]
    for _, v: BasePart in Parts do
        v:Destroy()
    end

    return Result
end

local function Cone(Low: {number}, High: {number}, Sides: number): BasePart
    local Height: number, Middle: CFrame = High[2] - Low[2], CFrame.new(0, (High[2] + Low[2]) / 2, 0)
    local Wide: number, Narrow: number = math.max(Low[1], High[1]), math.min(Low[1], High[1])
    if Wide - Narrow < 0.01 and Wide > RoundWidth then
        return Solids.Raw(Enum.PartType.Cylinder, Vector3.new(Height, Wide, Wide), Middle * Solids.Upright)
    end

    local Slope: number = math.atan2((Wide - Narrow) / 2, Height)
    local Reach: number = (Wide + Narrow) / 4 * math.cos(math.pi / Sides)
    local Pieces: {BasePart} = {
        Solids.Raw(Enum.PartType.Block, Vector3.new(Wide * 1.1, Height, Wide * 1.1), CFrame.identity)
    }
    for Index = 1, Sides do
        local Turn: CFrame = CFrame.Angles(0, Index * math.pi * 2 / Sides, 0) * CFrame.new(Reach, 0, 0)
        local Tilt: CFrame = CFrame.Angles(0, 0, Slope) * CFrame.new(Wide / 2, 0, 0)
        table.insert(Pieces, Solids.Raw(Enum.PartType.Block, Vector3.new(Wide, Height * 3 + Wide, Wide), Turn * Tilt))
    end

    local Result: PartOperation = Solids.Combine(Pieces, "Subtract")
    Result.CFrame = Middle * CFrame.Angles(High[1] > Low[1] and math.pi or 0, 0, 0) * Result.CFrame

    return Result
end

function Solids.Turn(Profile: {{number}}, Sides: number?): PartOperation
    local Low: number, High: number = Profile[1][2], Profile[#Profile][2]
    local Rings: {BasePart} = {
        Solids.Raw(Enum.PartType.Block, Vector3.new(0.01, High - Low, 0.01), CFrame.new(0, (Low + High) / 2, 0))
    }
    for Index = 2, #Profile do
        local From: {number}, To: {number} = Profile[Index - 1], Profile[Index]
        local Wide: number = math.max(From[1], To[1])
        if To[2] > From[2] then
            table.insert(
                Rings,
                Cone(From, To, Sides or Wide < 0.22 and 6 or Wide < 0.7 and 12 or Wide < RoundWidth and 16 or 24)
            )
        end
    end

    return Solids.Combine(Rings)
end

function Solids.Ball(): PartOperation
    local Golden: number = (1 + math.sqrt(5)) / 2
    local Pieces: {BasePart} = {Solids.Raw(Enum.PartType.Block, Vector3.one * 1.1, CFrame.identity)}

    local function Cut(X: number, Y: number, Z: number): ()
        for _, Side: number in {-1, 1} do
            local Turn: CFrame = CFrame.lookAlong(Vector3.zero, Vector3.new(X, Y, Z) * Side, Vector3.new(0.3, 0.8, 0.1))
            table.insert(Pieces, Solids.Raw(Enum.PartType.Block, Vector3.new(2, 2, 1), Turn * CFrame.new(0, 0, -1)))
        end
    end

    for _, Side: number in {-1, 1} do
        for _, v: {number} in {{1, Golden}, {Golden, 1 / Golden}} do
            Cut(0, v[1] * Side, v[2])
            Cut(v[1] * Side, v[2], 0)
            Cut(v[2], 0, v[1] * Side)
        end
        Cut(1, 1, Side)
        Cut(1, -1, Side)
    end

    return Solids.Combine(Pieces, "Subtract")
end

function Solids.Smooth(Root: Instance): ()
    task.wait(0.2)

    for _, v: Instance in Root:GetDescendants() do
        if v:IsA("PartOperation") then
            v.SmoothingAngle = SmoothAngle
        end
    end
end

function Solids.Rounded(Size: Vector3, Radius: number): PartOperation
    local Half: Vector3 = Size / 2 - Vector3.one * Radius
    local Pieces: {BasePart} = {Solids.Raw(Enum.PartType.Block, Size, CFrame.identity)}
    local Axes: {Vector3} = {Vector3.xAxis, Vector3.yAxis, Vector3.zAxis}
    for Index: number, Along: Vector3 in Axes do
        local A: Vector3, B: Vector3 = Axes[Index % 3 + 1], Axes[(Index + 1) % 3 + 1]
        for Corner = 0, 3 do
            local Up: Vector3, Side: Vector3 = A * (Corner % 2 * 2 - 1), B * (Corner // 2 * 2 - 1)
            for _, Angle: number in {math.pi / 6, math.pi / 3} do
                local Out: Vector3 = Up * math.cos(Angle) + Side * math.sin(Angle)
                local Middle: Vector3 = (Up + Side) * Half + Out * Radius * 2
                local Turn: CFrame = CFrame.fromMatrix(Middle, Along, Out)
                table.insert(
                    Pieces,
                    Solids.Raw(Enum.PartType.Block, Vector3.new(Size.Magnitude, Radius * 2, Radius * 4), Turn)
                )
            end
        end
    end

    return Solids.Combine(Pieces, "Subtract")
end

local function FuseSet(Folder: Instance, Set: {PartOperation}): ()
    local First: PartOperation, Rest: {PartOperation} = Set[1], table.move(Set, 2, #Set, 1, {})
    local Success: boolean, Result: any = pcall(GeometryService.UnionAsync, GeometryService, First, Rest, Options)
    if not Success or #Result ~= 1 then
        warn(`{#Set} {First.Material.Name} solids in {Folder.Name} stay apart: {Result}`)
        return
    end

    local Object: PartOperation = Result[1]
    Object.Name = First.Material.Name
    Object.Anchored = true
    Object.CanTouch = false
    Object.UsePartColor = false
    for _, Name: string in Kept do
        (Object :: any)[Name] = (First :: any)[Name]
    end
    for _, v: PartOperation in Set do
        v:Destroy()
    end

    Object.Parent = Folder
end

function Solids.Fuse(Folder: Instance): ()
    local Sets: {[string]: {PartOperation}}, Sizes: {[string]: number} = {}, {}
    for _, v: Instance in Folder:GetDescendants() do
        if not v:IsA("PartOperation") or v:HasTag(Solids.Single) or #v:GetChildren() > 0 then
            continue
        end

        local Key: string = `{v.Material.Name} {v.Reflectance} {v.Transparency} {v.CastShadow}`
        if Sets[Key] and Sizes[Key] + v.TriangleCount > MostTriangles then
            FuseSet(Folder, Sets[Key])
            Sets[Key] = nil
        end

        Sets[Key], Sizes[Key] = Sets[Key] or {}, (Sets[Key] and Sizes[Key] or 0) + v.TriangleCount
        table.insert(Sets[Key], v)
    end

    for _, Set: {PartOperation} in Sets do
        if #Set > 1 then
            FuseSet(Folder, Set)
        end
    end
end

return Solids