--!strict
local Eye: Vector3 = Vector3.zero
local Look: Vector3 = -Vector3.zAxis
local Field: number, Aspect: number = 0, 0
local Tangent: number, Secant: number = 1, 1

local View = {}

function View.Update(): ()
    local Camera: Camera? = workspace.CurrentCamera
    if not Camera then
        return
    end

    Eye, Look = Camera.CFrame.Position, Camera.CFrame.LookVector

    local Size: Vector2 = Camera.ViewportSize
    if Camera.FieldOfView == Field and Size.X / Size.Y == Aspect then
        return
    end

    Field, Aspect = Camera.FieldOfView, Size.X / Size.Y
    Tangent = math.tan(math.rad(Field / 2)) * math.sqrt(1 + Aspect * Aspect)
    Secant = math.sqrt(1 + Tangent * Tangent)
end

function View.Distance(Position: Vector3): number
    return (Position - Eye).Magnitude
end

function View.Position(): Vector3
    return Eye
end

function View.Direction(): Vector3
    return Look
end

function View.Sees(Position: Vector3, Radius: number): boolean
    local Way: Vector3 = Position - Eye
    local Depth: number = Way:Dot(Look)
    if Depth < -Radius then
        return false
    end

    local Side: number = math.sqrt(math.max(Way:Dot(Way) - Depth * Depth, 0))

    return Side <= math.max(Depth, 0) * Tangent + Radius * Secant
end

function View.Near(Position: Vector3, Radius: number, Reach: number): boolean
    return (Position - Eye).Magnitude - Radius < Reach and View.Sees(Position, Radius)
end

function View.Faces(Position: Vector3, Front: Vector3): boolean
    return (Eye - Position):Dot(Front) > 0
end

return View