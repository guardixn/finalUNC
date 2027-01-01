local AssetService: AssetService = game:GetService("AssetService")
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local Area = require(ReplicatedStorage.Shared.Area)

type Eye = Vector3
type Eyes = {List: {Eye}, Last: number}

local Cell: number = 16
local Size: number = 704
local Bottom: number = -16
local Top: number = 400
local Margin: number = 1
local WalkStep: number = 26
local Core: Vector3 = Vector3.new(0.75, 0.92, 0.75)
local Shell: {string} = {"Walls", "Roof", "Floor", "Loft", "Fireplace"}

local function AddGrid(Eyes: {Eye}, Xs: {number}, Ys: {number}, Zs: {number}): ()
    for _, X: number in Xs do
        for _, Y: number in Ys do
            for _, Z: number in Zs do
                table.insert(Eyes, Vector3.new(X, Y, Z))
            end
        end
    end
end

local function GetEyes(): {Eye}
    local Eyes: {Eye} = {}
    AddGrid(Eyes, {-13, -9, -5, -1, 3, 7, 11, 15, 19, 23, 27, 31, 33}, {7, 10, 14, 18, 20.5}, {-25.6})
    AddGrid(Eyes, {-29, -26, -23}, {14, 15.6}, {-25.6})
    AddGrid(Eyes, {-32.5, -30, -27.5, 29.5, 32, 34.5}, {8.5, 11, 13.5}, {25.6})
    AddGrid(Eyes, {-36, -24, -12, 0, 12, 24, 36}, {9, 14}, {-22, -8, 8, 22})
    AddGrid(Eyes, {25, 32, 39}, {20, 23, 27, 32}, {-20, -12, -6, 0, 6, 12, 20})

    return Eyes
end

-- Where the camera can be outside: at the head of a player, and up in the air when the player zooms out
local function GetWalkEyes(Outside: any): {Eye}
    local Eyes: {Eye} = {}
    for X = -90, 104, WalkStep do
        for Z = -320, -34, WalkStep do
            if Area.GetGap(X, Z) < 0 then
                local Ground: Vector3 = Outside.GetGround(X, Z)
                table.insert(Eyes, Vector3.new(X, math.max(Ground.Y, -1) + 6, Z))
                table.insert(Eyes, Vector3.new(X, math.max(Ground.Y, -1) + 24, Z))
            end
        end
    end

    return Eyes
end

return function(Outside: any): string
    local Terrain: Terrain = Outside.Terrain
    local Inside: Eyes, Walk: Eyes = {List = GetEyes(), Last = 1}, {List = GetWalkEyes(Outside), Last = 1}
    local Params: RaycastParams = RaycastParams.new()
    Params.FilterType = Enum.RaycastFilterType.Include
    Params:AddToFilter(Terrain)
    for _, Name: string in Shell do
        Params:AddToFilter(workspace.Cabin:WaitForChild(Name))
    end

    local function IsSeen(Eyes: Eyes, Points: {Vector3}, Own: Instance?): boolean
        local List: {Eye} = Eyes.List
        for Index = 0, #List - 1 do
            local Slot: number = (Eyes.Last + Index - 1) % #List + 1
            for _, v: Vector3 in Points do
                local Hit: RaycastResult? = workspace:Raycast(List[Slot], v - List[Slot], Params)
                if not Hit or Hit.Instance == Own then
                    Eyes.Last = Slot
                    return true
                end
            end
        end

        return false
    end

    local Clock: number = os.clock()
    local function Rest(): ()
        if os.clock() - Clock > 0.2 then
            task.wait()
            Clock = os.clock()
        end
    end

    local function AddCores(Parts: {MeshPart}): Folder
        local Cores: Folder, Sources: {[string]: MeshPart} = Instance.new("Folder"), {}
        for _, v: MeshPart in Parts do
            Sources[v.MeshId] = Sources[v.MeshId]
                or AssetService:CreateMeshPartAsync(v.MeshContent, {
                    CollisionFidelity = Enum.CollisionFidelity.Hull
                })
            local Object: MeshPart = Sources[v.MeshId]:Clone()
            Object.Anchored = true
            Object.Size = v.Size * Core
            Object.CFrame = v.CFrame * CFrame.new(0, v.Size.Y * (Core.Y - 1) / 2, 0)
            Object.Parent = Cores
        end
        Cores.Parent = workspace
        Params:AddToFilter(Cores)

        return Cores
    end

    local function HideParts(Parts: {BasePart}, Cores: {Instance}?): number
        local Hidden: number = 0
        for Index: number, v: BasePart in Parts do
            local Points: {Vector3} = {v.CFrame * Vector3.new(0, v.Size.Y * 0.49, 0)}
            for _, Side: Vector3 in {Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis} do
                table.insert(Points, v.CFrame * (v.Size * (Side * 0.25 + Vector3.new(0, 0.25, 0))))
                table.insert(Points, v.CFrame * (v.Size * (Side * 0.45 - Vector3.new(0, 0.2, 0))))
            end

            local Own: Instance? = Cores and Cores[Index]
            if not IsSeen(Inside, Points, Own) and not IsSeen(Walk, Points, Own) then
                v:Destroy()
                Hidden += 1
            end
            Rest()
        end

        return Hidden
    end

    local function HideGround(): number
        local Seen: {[string]: boolean} = {}
        for X = -Size, Size - Cell, Cell do
            for Z = -Size, Size - Cell, Cell do
                local Points: {Vector3} = {}
                for _, Offset: Vector3 in
                    {Vector3.new(4, 0, 4), Vector3.new(12, 0, 4), Vector3.new(4, 0, 12), Vector3.new(12, 0, 12)}
                do
                    local Ground: Vector3 = Outside.GetGround(X + Offset.X, Z + Offset.Z)
                    table.insert(Points, Ground + Vector3.new(0, 1.5, 0))
                end

                if IsSeen(Inside, Points) or IsSeen(Walk, Points) then
                    for StepX = -Margin, Margin do
                        for StepZ = -Margin, Margin do
                            Seen[`{X + StepX * Cell} {Z + StepZ * Cell}`] = true
                        end
                    end
                end
                Rest()
            end
        end

        local Hidden: number = 0
        for X = -Size, Size - Cell, Cell do
            for Z = -Size, Size - Cell, Cell do
                if not Seen[`{X} {Z}`] then
                    local Center: CFrame = CFrame.new(X + Cell / 2, (Bottom + Top) / 2, Z + Cell / 2)
                    Terrain:FillBlock(Center, Vector3.new(Cell, Top - Bottom, Cell), Enum.Material.Air)
                    Hidden += 1
                end
            end
        end

        return Hidden
    end

    local Trees: {MeshPart} = workspace.Outside.Forest.Near:GetChildren()
    table.move(
        workspace.Outside.Forest.Far:GetChildren(),
        1,
        #workspace.Outside.Forest.Far:GetChildren(),
        #Trees + 1,
        Trees
    )
    table.sort(Trees, function(a: MeshPart, b: MeshPart)
        return a.Position.Magnitude > b.Position.Magnitude
    end)

    local Cores: Folder = AddCores(Trees)
    local Hidden: number = HideParts(Trees, Cores:GetChildren())
    local Bushes: number = HideParts(workspace.Outside.Details.Wild:GetChildren())
    Cores:Destroy()

    return `{#Inside.List} eyes inside, {#Walk.List} outside, hidden: {Hidden} of {#Trees} trees, {Bushes} rocks and bushes, {HideGround()} of {(Size * 2 / Cell) ^ 2} cells of the ground`
end