--!strict
type Lamp = {
    Light: Light,
    Brightness: number
}
type Bulb = {
    Part: BasePart,
    Color: Color3
}
type Hanger = {
    Hook: CFrame,
    Parts: {BasePart},
    Offsets: {CFrame},
    Places: {CFrame}
}

local Unlit: Color3 = Color3.fromRGB(70, 40, 24)

local Lamps = {}

local Lights: {Lamp}, Bulbs: {Bulb}, Hangers: {Hanger} = {}, {}, {}
local Pane: Light?, PaneColor: Color3, PaneBrightness: number = nil, Color3.new(), 0
local Shown: number = 1

local function AddHanger(Model: Model): ()
    local Box: CFrame, Size: Vector3 = Model:GetBoundingBox()
    local Hook: CFrame = CFrame.new(Box.Position + Vector3.new(0, Size.Y / 2, 0))
    local Hanger: Hanger = {Hook = Hook, Parts = {}, Offsets = {}, Places = {}}
    for _, v: Instance in Model:GetDescendants() do
        if v:IsA("Light") then
            table.insert(Lights, {Light = v, Brightness = v.Brightness})
        elseif v:IsA("BasePart") then
            table.insert(Hanger.Parts, v)
            table.insert(Hanger.Offsets, Hook:Inverse() * v.CFrame)
            if v.Name == "Bulb" then
                table.insert(Bulbs, {Part = v, Color = v.Color})
            end
        end
    end

    table.insert(Hangers, Hanger)
end

function Lamps.Load(): ()
    if #Hangers > 0 then
        return
    end

    local Folder: Instance = workspace:WaitForChild("Effects"):WaitForChild("Lamps")
    for _, v: Instance in Folder:GetChildren() do
        if v:IsA("Model") then
            AddHanger(v)
        end
    end

    local Light: Instance? = Folder:WaitForChild("Moonlight"):FindFirstChildOfClass("SurfaceLight")
    if Light and Light:IsA("Light") then
        Pane, PaneColor, PaneBrightness = Light, Light.Color, Light.Brightness
    end
end

function Lamps.Dim(Share: number): ()
    local Step: number = math.round(Share * 60) / 60
    if Shown == Step then
        return
    end

    Shown = Step
    for _, v: Lamp in Lights do
        v.Light.Brightness = v.Brightness * Step
    end

    for _, v: Bulb in Bulbs do
        v.Part.Color = Unlit:Lerp(v.Color, math.min(Step, 1))
    end
end

function Lamps.Swing(TurnX: number, TurnZ: number, Phase: number): ()
    for Index: number, v: Hanger in Hangers do
        local Turn: CFrame = v.Hook
            * CFrame.Angles(math.sin(Phase * 1.7 + Index * 2) * TurnX, 0, math.sin(Phase * 1.3 + Index) * TurnZ)
        for Number: number, Offset: CFrame in v.Offsets do
            v.Places[Number] = Turn * Offset
        end

        workspace:BulkMoveTo(v.Parts, v.Places, Enum.BulkMoveMode.FireCFrameChanged)
    end
end

function Lamps.Shine(Color: Color3, Share: number, Brightness: number): ()
    if Pane then
        Pane.Color = PaneColor:Lerp(Color, Share)
        Pane.Brightness = PaneBrightness + (Brightness - PaneBrightness) * Share
    end
end

function Lamps.Restore(): ()
    Lamps.Dim(1)
    Lamps.Swing(0, 0, 0)
    Lamps.Shine(PaneColor, 0, PaneBrightness)
end

return Lamps