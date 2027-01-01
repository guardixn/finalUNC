return function(Outside: any): string
    local Folder: Folder = workspace:WaitForChild("Outside")
    local Parts: number, Hash: number, Kinds: {[string]: boolean} = 0, 0, {}
    for _, v: Instance in Folder:GetDescendants() do
        if not v:IsA("BasePart") then
            continue
        end

        assert(
            v.Anchored and not v.CanTouch and (v:FindFirstAncestor("SecondCabin") or not v.CanCollide and not v.CanQuery),
            `{v:GetFullName()} is not decoration`
        )
        Parts += 1
        Hash = (Hash * 31 + math.floor(v.Position.X * 100 + v.Position.Y * 1000 + v.Position.Z * 10)) % 2 ^ 40
        if v:IsA("MeshPart") then
            Kinds[v.MeshId] = true
        end
    end

    local Highest: number = -math.huge
    for X = -44, 44, 2 do
        for Z = -40, 30, 2 do
            Highest = math.max(Highest, (Outside.GetGround(X, Z)).Y)
        end
    end
    assert(Highest <= 0.5, `terrain under the cabin is too high: {Highest}`)

    local Smoke: Instance? = Folder:FindFirstChild("SmokePoint", true)
    assert(Smoke and Smoke:IsA("Attachment"), "SmokePoint is missing")

    local Meshes: number = 0
    for _ in Kinds do
        Meshes += 1
    end

    local Trees: number = #Folder.Forest.Near:GetChildren()
    assert(Trees >= 400 and Trees <= 900, `{Trees} pines`)

    return `{Parts} parts, {Meshes} meshes, {Trees} pines, ground {Highest}, hash {Hash}, smoke {Smoke.WorldPosition}`
end