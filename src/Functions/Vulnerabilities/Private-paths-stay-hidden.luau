local Assets = require("@finalUNC/Support/Assets")
local Proof = require("@finalUNC/Support/Proof")
local Types = require("@finalUNC/Types")
local Vulnerabilities = require("@finalUNC/Support/Vulnerabilities")

local Fix: string =
    "Put only the path that the script gave into the error text. what() of std::filesystem::filesystem_error has the full path in it, so use code().message() and the path of the script"

local function Check(Test: Types.Test, What: string, ...: any): ()
    Test:False(Vulnerabilities.ShowsPath(...), `the presence of a folder of the PC in {What}`)
end

local Cases: { any } = {
    {
        Name = "the paths from listfiles show no private path",
        Level = "Core",
        Expect = "the paths that listfiles returns start at the workspace and do not contain a folder of the PC",
        Fix = "Push entry.path().lexically_relative(Workspace). An absolute path has a folder of the PC in it, and often the Windows account name",
        Run = function(Test: Types.Test)
            local List, Folder: string = Test:Need("listfiles"), Vulnerabilities.Folder(Test)

            Vulnerabilities.Write(Test, `{Folder}/{Folder}-note.txt`, Vulnerabilities.Content)

            local Success: boolean, Entries: any = pcall(List, Folder)

            if not Success or type(Entries) ~= "table" or #Entries == 0 then
                Test:Skip("listfiles does not list a folder of the workspace, so this check proves nothing")
            end

            Check(Test, "the paths from listfiles", table.unpack(Entries))
        end,
    },
}

for _, v: any in
    {
        {
            Name = "readfile",
            What = "a file that does not exist",
            Run = function(Test: Types.Test, Action: any): ...any
                return pcall(Action, Test:Path(".txt"))
            end,
        },
        {
            Name = "loadfile",
            What = "a file that does not exist",
            Run = function(Test: Types.Test, Action: any): ...any
                return pcall(Action, Test:Path(".lua"))
            end,
        },
        {
            Name = "listfiles",
            What = "a folder that does not exist",
            Run = function(Test: Types.Test, Action: any): ...any
                return pcall(Action, Test:Path())
            end,
        },
        {
            Name = "getcustomasset",
            What = "a file that does not exist",
            Run = function(Test: Types.Test, Action: any): ...any
                return pcall(Action, Test:Path(".png"))
            end,
        },
        {
            Name = "writefile",
            What = "a path that is a folder",
            Run = function(Test: Types.Test, Action: any): ...any
                return pcall(Action, Vulnerabilities.Folder(Test), Vulnerabilities.Content)
            end,
        },
    }
do
    table.insert(Cases, {
        Name = `the error of {v.Name} shows no private path`,
        Level = "Strict",
        Expect = `{Vulnerabilities.Own}the error of {v.Name} for {v.What} does not contain a folder of the PC`,
        Fix = `{Fix}. The full path often has the Windows account name in it, and the error of {v.Name} goes to the script`,
        Run = function(Test: Types.Test)
            Check(Test, `the error of {v.Name}`, v.Run(Test, Test:Need(v.Name)))
        end,
    })
end

table.insert(Cases, {
    Name = "a loaded file shows no private path",
    Level = "Strict",
    Expect = `{Vulnerabilities.Own}the chunk name of a loaded file, and its error text, do not contain a folder of the PC`,
    Fix = "Give the path of the script, or only the file name, to luau_load as the chunk name. Each error and each debug.info call in the file shows the chunk name",
    Run = function(Test: Types.Test)
        local Load = Test:Need("loadfile")
        local Success: boolean, Chunk: any =
            pcall(Load, Vulnerabilities.Write(Test, Test:Path(".lua"), 'error("finalUNC test error")'))

        if not Success or type(Chunk) ~= "function" then
            Test:Skip("loadfile does not load a file with normal source code, so this check proves nothing")
        end

        local _, Problem: any = pcall(Chunk)

        Check(Test, "the chunk name or the error of a loaded file", debug.info(Chunk, "s"), Problem)
    end,
})
table.insert(Cases, {
    Name = "a syntax error shows no private path",
    Level = "Strict",
    Expect = `{Vulnerabilities.Own}the message of loadfile for a file with a syntax error does not contain a folder of the PC`,
    Fix = "Give the path of the script, or only the file name, to luau_load as the chunk name. The compiler puts the chunk name in front of each message",
    Run = function(Test: Types.Test)
        local Load = Test:Need("loadfile")

        Check(
            Test,
            "the message for a syntax error",
            pcall(Load, Vulnerabilities.Write(Test, Test:Path(".lua"), "local = 1"))
        )
    end,
})

local Definition: Types.Definition = {
    Name = "Private paths stay hidden",
    Category = "Vulnerabilities",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Stops scripts from reading the Windows account name out of paths in errors and names",
    Signature = "the paths in error texts and chunk names",
    Cases = Proof.AfterEach(Assets.NeedDisk, Cases),
}

return Definition
