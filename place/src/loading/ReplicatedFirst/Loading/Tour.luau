--!strict
local Players: Players = game:GetService("Players")

type Stop = {
    Eye: Vector3,
    Target: Vector3,
    Frames: number
}

local Stops: {Stop} = {
    {Eye = Vector3.new(4, 11, 9), Target = Vector3.new(4, 13.5, 25), Frames = 16},
    {Eye = Vector3.new(30, 21, 0), Target = Vector3.new(-20, 12, 0), Frames = 2},
    {Eye = Vector3.new(37, 9, 21), Target = Vector3.new(-20, 9, -10), Frames = 2},
    {Eye = Vector3.new(24, 9, 2), Target = Vector3.new(38, 8, 2), Frames = 2},
    {Eye = Vector3.new(10, 9, -10), Target = Vector3.new(10, 8, -180), Frames = 2},
    {Eye = Vector3.new(27, 10, -18), Target = Vector3.new(33, 9.5, -20), Frames = 2},
    {Eye = Vector3.new(-20, 9, 0), Target = Vector3.new(-34, 8, 0), Frames = 2},
    {Eye = Vector3.new(4, 9, 0), Target = Vector3.new(4, 12, -18), Frames = 2}
}

local Behind: CFrame = CFrame.Angles(math.rad(-15), 0, 0) * CFrame.new(0, 0, 12)

local Tour = {}

local function FaceForward(Camera: Camera): ()
    local Character: Model? = Players.LocalPlayer.Character
    local Root: Instance? = Character and Character:FindFirstChild("HumanoidRootPart")
    if Root and Root:IsA("BasePart") then
        Camera.CFrame = Root.CFrame * Behind
    end
end

function Tour.Walk(IsLate: () -> boolean): ()
    local Camera: Camera? = workspace.CurrentCamera
    if not Camera then
        return
    end

    Camera.CameraType = Enum.CameraType.Scriptable
    for _, v: Stop in Stops do
        if IsLate() then
            break
        end

        Camera.CFrame = CFrame.lookAt(v.Eye, v.Target)
        for _ = 1, v.Frames do
            task.wait()
        end
    end

    FaceForward(Camera)
    Camera.CameraType = Enum.CameraType.Custom
end

return Tour