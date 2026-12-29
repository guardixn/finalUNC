local Env: {[string]: any} = Import("Core/Env")

local Compile: {[string]: any} = {}

function Compile.Try(Source: string, Name: string?): (any, any)
    local Success: boolean, Chunk: any, Problem: any = pcall(Env.Find("loadstring"), Source, Name)

    if not Success then
        return nil, Chunk
    end

    return type(Chunk) == "function" and Chunk or nil, Problem
end

function Compile.Need(Test: any, Source: string, Name: string?): (...any) -> ...any
    Test:Need("loadstring")

    local Chunk: any, Problem: any = Compile.Try(Source, Name)

    if not Chunk then
        Test:Skip(`loadstring did not compile the code that this check needs: {tostring(Problem)}`)
    end

    return Chunk
end

return Compile