local Env = require("@finalUNC/Core/Env")
local Types = require("@finalUNC/Types")

local Compile = {}

function Compile.Try(Source: string, Name: string?): (any, any)
    local Success: boolean, Chunk: any, Problem: any = pcall(Env.Find("loadstring"), Source, Name)

    if not Success then
        return nil, Chunk
    end

    return type(Chunk) == "function" and Chunk or nil, Problem
end

function Compile.Need(Test: Types.Test, Source: string, Name: string?): (...any) -> ...any
    Test:Need("loadstring")

    local Chunk, Problem = Compile.Try(Source, Name)

    if not Chunk then
        Test:Skip(`loadstring did not compile the code that this check needs: {tostring(Problem)}`)
    end

    return Chunk
end

return Compile
