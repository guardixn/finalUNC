local Compatibility = require("@finalUNC/Support/Compatibility")
local Types = require("@finalUNC/Types")

local Cases: { any } = {}

for _, v: any in
    {
        {
            What = "web requests",
            Level = "Core",
            Fix = "Register one request function under each name. A script takes the first name that exists and never tries the next one",
        },
        {
            What = "the hidden interface",
            Level = "Core",
            Fix = "Let each name return the container of gethui. A name that returns nil makes the window of the script invisible",
        },
        {
            What = "setting the identity",
            Level = "Core",
            Fix = "Register setthreadidentity under each name. An old name that does nothing leaves the script without the rights that it asked for",
        },
        {
            What = "reading the identity",
            Level = "Strict",
            Fix = "Register getthreadidentity under each name. A script that reads a wrong number restores a wrong identity later",
        },
        {
            What = "the clipboard",
            Level = "Strict",
            Fix = "Register setclipboard under each name, so the text goes to the clipboard of Windows each time",
        },
        {
            What = "the garbage collector list",
            Level = "Strict",
            Fix = "Register getgc under each name, with the same default for the argument that includes tables",
        },
        {
            What = "the constants of a function",
            Level = "Strict",
            Fix = "Put the same closure in the debug library and in the globals. Do not keep an older version for one of them",
        },
        {
            What = "the upvalues of a function",
            Level = "Strict",
            Fix = "Put the same closure in the debug library and in the globals, so both read the upvalues of a Luau function in the same order",
        },
        {
            What = "the check for a Luau function",
            Level = "Strict",
            Fix = "Register islclosure under each name. Check that you did not register iscclosure by mistake, because it gives the opposite result",
        },
        {
            What = "the connections of a signal",
            Level = "Strict",
            Fix = "Register getconnections under each name, so scripts get the same connection objects from each of them",
        },
        {
            What = "custom assets",
            Level = "Strict",
            Fix = "Register getcustomasset also as getsynasset. Both take a path in the workspace and return a content link",
        },
        {
            What = "a second reference to an Instance",
            Level = "Strict",
            Fix = "Register cloneref under each name. Do not return the argument itself, because scripts use the new reference to stay out of the instance cache",
        },
        {
            What = "a copy of a function",
            Level = "Strict",
            Fix = "Register clonefunction under each name. A name that returns the original function gives the script no protection from later hooks",
        },
        {
            What = "Instances without a parent",
            Level = "Strict",
            Fix = "Register getnilinstances under each name, so each call makes a new list of the Instances that exist now",
        },
    }
do
    table.insert(Cases, {
        Name = `each name for {v.What} works`,
        Level = v.Level,
        Expect = `each name that the executor has for {v.What} does the same work as the main name`,
        Fix = v.Fix,
        Run = function(Test: Types.Test)
            Compatibility.CompareNames(Test, v.What)
        end,
    })
end

local Definition: Types.Definition = {
    Name = "Fallback names do the same work",
    Category = "Compatibility",
    Tier = "Extended",
    Virtual = true,
    Lane = "Solo",
    Timeout = 90,
    Purpose = "Makes sure that an old or a second name of a function works as well as the main name",
    Signature = "local Request = http_request or request",
    Cases = Cases,
}

return Definition
