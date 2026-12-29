local Size: number = 704
local Bottom: number = -16
local Chunk: number = 44
local MeshOffset: number = 2
local Peaks: {{number}} = {
    {-480, -440, 180, 230},
    {-330, -570, 165, 240},
    {-110, -560, 270, 290},
    {60, -500, 110, 170},
    {180, -590, 215, 230},
    {350, -540, 310, 310},
    {540, -400, 235, 260},
    {480, -150, 120, 190},
    {600, -110, 290, 290},
    {580, 180, 225, 270},
    {500, 400, 270, 290},
    {230, 580, 235, 290},
    {-90, 600, 290, 300},
    {-370, 510, 215, 270},
    {-560, 300, 280, 290},
    {-490, 110, 135, 200},
    {-610, 20, 320, 300},
    {-590, -220, 225, 260}
}

local function Smooth(Low: number, High: number, Value: number): number
    local Alpha: number = math.clamp((Value - Low) / (High - Low), 0, 1)

    return Alpha * Alpha * (3 - 2 * Alpha)
end

local function Ridge(X: number, Z: number): number
    local Total: number, Weight: number = 0, 0.5
    for Octave = 1, 4 do
        local Scale: number = 2 ^ Octave / 420
        Total += (1 - math.abs(math.noise(X * Scale, Z * Scale, Octave * 7.3)) * 2) * Weight
        Weight *= 0.5
    end

    return Total
end

local function GetMountain(X: number, Z: number): number
    local WarpX: number = X + math.noise(X / 110, Z / 110, 4.4) * 90 + math.noise(X / 40, Z / 40, 6.1) * 22
    local WarpZ: number = Z + math.noise(X / 110, Z / 110, 9.9) * 90 + math.noise(X / 40, Z / 40, 2.6) * 22
    local Best: number = 0
    for _, v: {number} in Peaks do
        local Distance: number = math.sqrt((WarpX - v[1]) ^ 2 + (WarpZ - v[2]) ^ 2) / v[4]
        Best = math.max(Best, v[3] * math.max(1 - Distance, 0) ^ 0.9)
    end

    return Best
end

return function(Outside: any): ()
    local Terrain: Terrain = Outside.Terrain

    local function GetHeight(X: number, Z: number): number
        local Radius: number = math.sqrt(X * X + Z * Z)
        local Edge: number = math.max(math.abs(X) - 46, -Z - 46, Z - 34, 0)
        local View: number = Smooth(90, 30, math.abs(X - 8 + Z * 0.05)) * Smooth(-10, -50, Z) * Smooth(-330, -280, Z)
        local Roll: number = math.noise(X / 95, Z / 95, 3.1) * 7 + math.noise(X / 33, Z / 33, 8.7) * 2
        local Drift: number = math.max(1 - math.abs(math.noise(X / 52 + Z / 90, Z / 24, 5.5)) * 3, 0) ^ 2 * 1.8
        local Height: number = Roll * (1 - View * 0.8) + Drift + Smooth(70, 240, Radius) * 9 * (1 - View)

        Height *= Smooth(0, 40, Edge)
        Height += Smooth(250, 440, Radius) * (30 + 34 * (math.noise(X / 130, Z / 130, 1.7) + 0.5))

        local Mountain: number = GetMountain(X, Z)
        if Mountain > 0 then
            Height += Mountain * (0.5 + 0.7 * Ridge(X, Z)) * Smooth(300, 480, Radius)
        end

        Height += (Outside.House.Y - Height) * Smooth(60, 16, Outside.GetHouseDistance(X, Z))

        local Shore: number = Outside.GetShore(X, Z)
        if Shore < 34 then
            local Bank: number = -1.4 + Smooth(-2, 12, Shore) * 2.6
            Height = Bank + (Height - Bank) * Smooth(6, 34, Shore)
        end
        if Shore < 0 then
            local Patch: number = math.noise(X / 26, Z / 15, 9.4) + Smooth(-26, 0, Shore) * 0.35
            Height = -6 + Smooth(0.18, 0.42, Patch) * 5.35
        end

        local Path: number = Outside.GetPathDistance(X, Z)
        Height -= Smooth(5.5, 2.5, Path) * 0.7 - Smooth(9, 6, Path) * Smooth(3, 6, Path) * 0.5

        return Height - MeshOffset
    end

    local function GetMaterial(Height: number, Slope: number, X: number, Z: number): Enum.Material
        if Outside.GetPathDistance(X, Z) < 5 then
            return Enum.Material.Sand
        end

        local Rock: number = Slope
            + math.noise(X / 14, Height / 10, Z / 14) * 0.35
            + math.noise(X / 60, Z / 60, 6.6) * 0.2
        if Height > 55 and Rock > 1.15 then
            return Enum.Material.Rock
        end
        if Height > 130 and Rock > 0.95 then
            return Enum.Material.Glacier
        end

        return Enum.Material.Snow
    end

    Terrain:Clear()
    Terrain:SetMaterialColor(Enum.Material.Snow, Color3.fromRGB(214, 224, 243))
    Terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(180, 193, 219))
    Terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(78, 86, 104))
    Terrain:SetMaterialColor(Enum.Material.Glacier, Color3.fromRGB(196, 214, 240))

    for StartX = -Size, Size - 4, Chunk * 4 do
        for StartZ = -Size, Size - 4, Chunk * 4 do
            local Heights: {{number}}, Top: number = {}, 4
            for Column = 0, Chunk + 1 do
                Heights[Column] = {}
                for Row = 0, Chunk + 1 do
                    Heights[Column][Row] = GetHeight(StartX + Column * 4 - 2, StartZ + Row * 4 - 2)
                    Top = math.max(Top, Heights[Column][Row])
                end
            end

            local Layers: number = math.ceil((Top - Bottom) / 4) + 1
            local Materials: {{{Enum.Material}}}, Occupancies: {{{number}}} =
                table.create(Chunk), table.create(Chunk)
            for Column = 1, Chunk do
                Materials[Column], Occupancies[Column] = table.create(Layers), table.create(Layers)
                for Layer = 1, Layers do
                    Materials[Column][Layer] = table.create(Chunk, Enum.Material.Air)
                    Occupancies[Column][Layer] = table.create(Chunk, 0)
                end
                for Row = 1, Chunk do
                    local Height: number = Heights[Column][Row]
                    local SlopeX: number = (Heights[Column + 1][Row] - Heights[Column - 1][Row]) / 8
                    local SlopeZ: number = (Heights[Column][Row + 1] - Heights[Column][Row - 1]) / 8
                    local Slope: number = math.sqrt(SlopeX * SlopeX + SlopeZ * SlopeZ)
                    local X: number, Z: number = StartX + Column * 4 - 2, StartZ + Row * 4 - 2
                    local Material: Enum.Material = GetMaterial(Height, Slope, X, Z)

                    for Layer = 1, math.min(math.ceil((Height - Bottom) / 4), Layers) do
                        Materials[Column][Layer][Row] = Material
                        Occupancies[Column][Layer][Row] = math.clamp((Height - Bottom) / 4 - Layer + 1, 0, 1)
                    end
                end
            end

            local Low: Vector3 = Vector3.new(StartX, Bottom, StartZ)
            local High: Vector3 = Vector3.new(StartX + Chunk * 4, Bottom + Layers * 4, StartZ + Chunk * 4)
            Terrain:WriteVoxels(Region3.new(Low, High), 4, Materials, Occupancies)
            task.wait()
        end
    end
end