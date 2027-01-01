local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer: StarterPlayer = game:GetService("StarterPlayer")

local Area = require(ReplicatedStorage.Shared.Area)

local LongestZoom: number = 32
local Thick: number = 2
local FrontWall: number = -28

return function(Cabin: any): string
    local Walls: Folder = Cabin.Start("Walls")
    local Border: Folder = Cabin.Start("Border")
    local Spawns: Folder = Cabin.Start("Spawns")

    local function AddWall(Name: string, Min: Vector3, Max: Vector3): ()
        local Wall: BasePart = Cabin.Box(Walls, "Hidden", Min, Max)
        Wall.Name = Name
        Wall.CanCollide = true
    end

    AddWall("Floor", Vector3.new(-52, -8, -27.6), Vector3.new(52, 4, 38))
    AddWall("West", Vector3.new(-52, 0, -27.6), Vector3.new(-40, 54, 38))
    AddWall("East", Vector3.new(40, 0, -27.6), Vector3.new(52, 54, 38))
    AddWall("FrontLeft", Vector3.new(-52, 0, -27.6), Vector3.new(-30, 30, -26))
    AddWall("FrontRight", Vector3.new(-22, 0, -27.6), Vector3.new(52, 30, -26))
    AddWall("FrontTop", Vector3.new(-30, 13.2, -27.6), Vector3.new(-22, 30, -26))
    AddWall("Back", Vector3.new(-52, 0, 26), Vector3.new(52, 30, 38))
    AddWall("Ridge", Vector3.new(-52, 41.4, -6), Vector3.new(52, 54, 6))

    for _, Side: number in {-1, 1} do
        local Slab: BasePart = Cabin.Part(Walls, "Hidden", Vector3.new(104, 10, 48), Cabin.GetRoof(Side, 0, 24, 5))
        Slab.Name = "Roof"
        Slab.CanCollide = true
    end

    -- The line around the yard, the lake and the second cabin
    local Last: Vector2 = Area.Border[#Area.Border]
    for _, v: Vector2 in Area.Border do
        local Line: Vector2, Middle: Vector2 = v - Last, (v + Last) / 2
        if Middle.Y > FrontWall then
            -- The cabin itself closes this side, and its door is in the middle
            Last = v
            continue
        end

        local Out: Vector2 = Vector2.new(-Line.Y, Line.X).Unit
        if Area.GetGap(Middle.X + Out.X, Middle.Y + Out.Y) < 0 then
            Out = -Out
        end

        local Place: Vector2, Height: number = Middle + Out * Thick / 2, Area.Top - Area.Bottom
        local Center: Vector3 = Vector3.new(Place.X, Area.Bottom + Height / 2, Place.Y)
        local Wall: BasePart = Cabin.Part(
            Border,
            "Hidden",
            Vector3.new(Thick, Height, Line.Magnitude + Thick * 1.5),
            CFrame.lookAt(Center, Center + Vector3.new(Line.X, 0, Line.Y))
        )
        Wall.Name = "Border"
        Wall.CanCollide = true
        Last = v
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

    StarterPlayer.CameraMaxZoomDistance = LongestZoom

    return `walls {Cabin.Finish(Walls, "Bounds")}, border {Cabin.Finish(Border, "Bounds")}, spawns {Cabin.Finish(Spawns, "Bounds")}`
end
