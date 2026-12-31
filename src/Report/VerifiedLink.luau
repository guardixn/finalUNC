local Lobby = require("@finalUNC/Support/Proof/Lobby")

local VerifiedLink = {
    Site = "https://finalunc.sevenv1.workers.dev/",
}

local LongestReason: number = 300

-- The lobby server adds what it saw and saves the result, see place/src/server/Results.luau. Only the id comes back
function VerifiedLink.Save(Link: string): (string?, string?)
    local Remote: RemoteFunction? = Lobby.Find("Shared", "Remotes.Judge")

    if not Remote then
        return nil, "Only the finalUNC lobby can verify a result. Join it, run finalUNC there, then press this again"
    end

    local Packed: string? = string.match(Link, "#(.+)$")
    local Success: boolean, Id: unknown, Reason: unknown = pcall(function(): (unknown, unknown)
        return Remote:InvokeServer("Save", Packed)
    end)

    if Success and type(Id) == "string" and string.match(Id, "^%w%w%w%w%w%w%w$") then
        return VerifiedLink.Site .. Id, nil
    end

    local Text: unknown = Success and Reason or Id

    return nil, type(Text) == "string" and string.sub(Text, 1, LongestReason) or "The lobby gave no answer"
end

return VerifiedLink
