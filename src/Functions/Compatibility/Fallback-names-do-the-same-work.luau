local Compatibility = require("@finalUNC/Support/Client/Compatibility")
local Types = require("@finalUNC/Types")

local function NewCase(What: string, Level: Types.Level, Fix: string): Types.Case
    return {
        Name = `each name for {What} works`,
        Level = Level,
        Expect = `each name that the executor has for {What} does the same work as the main name`,
        Fix = Fix,
        Run = function(Test: Types.Test): ()
            Compatibility.CompareNames(Test, What)
        end,
    }
end

local Definition: Types.Definition = {
    Name = "Fallback names do the same work",
    Category = "Compatibility",
    Tier = "Standard",
    Virtual = true,
    Lane = "Solo",
    Timeout = 90,
    Purpose = "Makes sure that an old or a second name of a function works as well as the main name",
    Signature = "local Request = http_request or request",
    Cases = {
        NewCase(
            "web requests",
            "Core",
            "Register one request function under each name. A script takes the first name that exists and never tries the next one"
        ),
        NewCase(
            "the hidden interface",
            "Core",
            "Let each name return the container of gethui. A name that returns nil makes the window of the script invisible"
        ),
        NewCase(
            "setting the identity",
            "Core",
            "Register setthreadidentity under each name. An old name that does nothing leaves the script without the rights that it asked for"
        ),
        NewCase(
            "reading the identity",
            "Strict",
            "Register getthreadidentity under each name. A script that reads a wrong number restores a wrong identity later"
        ),
        NewCase(
            "the clipboard",
            "Strict",
            "Register setclipboard under each name, so the text goes to the clipboard of Windows each time"
        ),
        NewCase(
            "the garbage collector list",
            "Strict",
            "Register getgc under each name, with the same default for the argument that includes tables"
        ),
        NewCase(
            "the constants of a function",
            "Strict",
            "Put the same closure in the debug library and in the globals. Do not keep an older version for one of them"
        ),
        NewCase(
            "the upvalues of a function",
            "Strict",
            "Put the same closure in the debug library and in the globals, so both read the upvalues of a Luau function in the same order"
        ),
        NewCase(
            "the check for a Luau function",
            "Strict",
            "Register islclosure under each name. Check that you did not register iscclosure by mistake, because it gives the opposite result"
        ),
        NewCase(
            "the connections of a signal",
            "Strict",
            "Register getconnections under each name, so scripts get the same connection objects from each of them"
        ),
        NewCase(
            "custom assets",
            "Strict",
            "Register getcustomasset also as getsynasset. Both take a path in the workspace and return a content link"
        ),
        NewCase(
            "a second reference to an Instance",
            "Strict",
            "Register cloneref under each name. Do not return the argument itself, because scripts use the new reference to stay out of the instance cache"
        ),
        NewCase(
            "a copy of a function",
            "Strict",
            "Register clonefunction under each name. A name that returns the original function gives the script no protection from later hooks"
        ),
        NewCase(
            "hooking a function",
            "Strict",
            "Register hookfunction under each name, and return the original function from each of them. A script that saves the result of an old name calls it for each normal call"
        ),
        NewCase(
            "the check for an executor function",
            "Strict",
            "Register isexecutorclosure under each name. Remote spies use an old name to leave out the calls of their own code"
        ),
        NewCase(
            "reading a hidden property",
            "Strict",
            "Register gethiddenproperty under each name, with the value as the first result"
        ),
        NewCase(
            "writing a hidden property",
            "Strict",
            "Register sethiddenproperty under each name. A name that does nothing gives no error, so the script never finds out"
        ),
        NewCase(
            "Instances without a parent",
            "Strict",
            "Register getnilinstances under each name, so each call makes a new list of the Instances that exist now"
        ),
    },
}

return Definition
