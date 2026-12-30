local Assets = require("@finalUNC/Support/Files/Assets")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

local Fix: string =
    "Put only the path that the script gave into the error text. what() of std::filesystem::filesystem_error has the full path in it, so use code().message() and the path of the script"

local function Check(Test: Types.Test, What: string, ...: unknown): ()
    Test:False(Vulnerabilities.ShowsPath(...), `the presence of a folder of the PC in {What}`)
end

local function ErrorCase(
    Name: "readfile" | "loadfile" | "listfiles" | "getcustomasset" | "writefile",
    What: string,
    GetArguments: (Test: Types.Test) -> ...string
): Types.Case
    return {
        Name = `the error of {Name} shows no private path`,
        Level = "Strict",
        Expect = `{Vulnerabilities.Own}the error of {Name} for {What} does not contain a folder of the PC`,
        Fix = `{Fix}. The full path often has the Windows account name in it, and the error of {Name} goes to the script`,
        Run = function(Test: Types.Test): ()
            local Action: ExecutorTypes.Function = Test:Need(Name)

            Check(Test, `the error of {Name}`, pcall(Action, GetArguments(Test)))
        end,
    }
end

local Definition: Types.Definition = {
    Name = "Private paths stay hidden",
    Category = "Vulnerabilities",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Stops scripts from reading the Windows account name out of paths in errors and names",
    Signature = "the paths in error texts and chunk names",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "the paths from listfiles show no private path",
            Level = "Core",
            Expect = "the paths that listfiles returns start at the workspace and do not contain a folder of the PC",
            Fix = "Push entry.path().lexically_relative(Workspace). An absolute path has a folder of the PC in it, and often the Windows account name",
            Run = function(Test: Types.Test)
                local List, Folder: string = Test:Need("listfiles"), Vulnerabilities.Folder(Test)

                Vulnerabilities.Write(Test, `{Folder}/{Folder}-note.txt`, Vulnerabilities.Content)

                local Success: boolean, Entries: { string } = pcall(List, Folder)

                if not Success or type(Entries) ~= "table" or #Entries == 0 then
                    Test:Skip("listfiles does not list a folder of the workspace, so this check proves nothing")
                end

                Check(Test, "the paths from listfiles", table.unpack(Entries))
            end,
        },
        ErrorCase("readfile", "a file that does not exist", function(Test: Types.Test): ...string
            return Test:Path(".txt")
        end),
        ErrorCase("loadfile", "a file that does not exist", function(Test: Types.Test): ...string
            return Test:Path(".lua")
        end),
        ErrorCase("listfiles", "a folder that does not exist", function(Test: Types.Test): ...string
            return Test:Path()
        end),
        ErrorCase("getcustomasset", "a file that does not exist", function(Test: Types.Test): ...string
            return Test:Path(".png")
        end),
        ErrorCase("writefile", "a path that is a folder", function(Test: Types.Test): ...string
            return Vulnerabilities.Folder(Test), Vulnerabilities.Content
        end),
        {
            Name = "a loaded file shows no private path",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}the chunk name of a loaded file, and its error text, do not contain a folder of the PC`,
            Fix = "Give the path of the script, or only the file name, to luau_load as the chunk name. Each error and each debug.info call in the file shows the chunk name",
            Run = function(Test: Types.Test)
                local Chunk: ExecutorTypes.Function = Vulnerabilities.LoadFile(Test, 'error("finalUNC test error")')
                local _, Problem: unknown = pcall(Chunk)

                Check(Test, "the chunk name or the error of a loaded file", debug.info(Chunk, "s"), Problem)
            end,
        },
        {
            Name = "a syntax error shows no private path",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}the message of loadfile for a file with a syntax error does not contain a folder of the PC`,
            Fix = "Give the path of the script, or only the file name, to luau_load as the chunk name. The compiler puts the chunk name in front of each message",
            Run = function(Test: Types.Test)
                local Load: ExecutorTypes.Function = Test:Need("loadfile")
                local Path: string = Vulnerabilities.Write(Test, Test:Path(".lua"), "local = 1")

                Check(Test, "the message for a syntax error", pcall(Load, Path))
            end,
        },
    }),
}

return Definition
