return function(Cabin: any): string
    local Walls: Folder = Cabin.Start("Walls")
    local Spawns: Folder = Cabin.Start("Spawns")

    local function AddWall(Name: string, Min: Vector3, Max: Vector3): ()
        local Wall: BasePart = Cabin.Box(Walls, "Hidden", Min, Max)
        Wall.Name = Name
        Wall.CanCollide = true
    end

    AddWall("Floor", Vector3.new(-52, -8, -38), Vector3.new(52, 4, 38))
    AddWall("West", Vector3.new(-52, 0, -38), Vector3.new(-40, 54, 38))
    AddWall("East", Vector3.new(40, 0, -38), Vector3.new(52, 54, 38))
    AddWall("Front", Vector3.new(-52, 0, -38), Vector3.new(52, 30, -26))
    AddWall("Back", Vector3.new(-52, 0, 26), Vector3.new(52, 30, 38))
    AddWall("Ridge", Vector3.new(-52, 41.4, -6), Vector3.new(52, 54, 6))

    for _, Side: number in {-1, 1} do
        local Slab: BasePart = Cabin.Part(Walls, "Hidden", Vector3.new(104, 10, 48), Cabin.GetRoof(Side, 0, 24, 5))
        Slab.Name = "Roof"
        Slab.CanCollide = true
    end

    for Index: number = 0, 7 do
        local Spawn: SpawnLocation = Instance.new("SpawnLocation")
        Spawn.Name = `Spawn{Index + 1}`
        Spawn.Anchored = true
        Spawn.CanCollide = false
        Spawn.CanTouch = false
        Spawn.CanQuery = false
        Spawn.CastShadow = false
        Spawn.Transparency = 1
        Spawn.Neutral = true
        Spawn.Duration = 0
        Spawn.Size = Vector3.new(2, 0.2, 2)
        Spawn.CFrame = CFrame.new(12.5 + (Index % 4) * 2.5, 4.1, Index < 4 and -3.5 or 1.5)
            * CFrame.Angles(0, math.pi / 2, 0)
        Spawn.Parent = Spawns
    end

    return `walls {Cabin.Finish(Walls, "Bounds")}, spawns {Cabin.Finish(Spawns, "Bounds")}`
end