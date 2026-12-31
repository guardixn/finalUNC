local Calls = require("@finalUNC/Test/Calls")
local Compare = require("@finalUNC/Test/Compare")
local Lifetime = require("@finalUNC/Test/Lifetime")
local Lookup = require("@finalUNC/Test/Lookup")
local TestFiles = require("@finalUNC/Test/TestFiles")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Verdict = require("@finalUNC/Test/Verdict")

local Check = {}

function Check.New(Definition: Types.Definition, Case: Types.Case, Target: any, Name: string?): Types.Test
    return {
        Target = Target,
        TargetName = Name or Definition.Name,
        Definition = Definition,
        Case = Case,
        Notes = {},
        Undo = {},
        Uses = {},
        Asserts = 0,
        Steps = {},
        Closed = false,

        Describe = Values.Describe,
        IsTemporary = TestFiles.IsTemporary,
        CanRemove = TestFiles.CanRemove,
        Clear = TestFiles.Clear,

        Equal = Compare.Equal,
        Differs = Compare.Differs,
        True = Compare.True,
        False = Compare.False,
        Type = Compare.Type,
        OneOf = Compare.OneOf,
        Near = Compare.Near,
        Same = Compare.Same,
        Contains = Compare.Contains,
        Lacks = Compare.Lacks,
        Rejects = Calls.Rejects,
        Runs = Calls.Runs,
        GivesNone = Calls.GivesNone,
        Try = Calls.Try,
        Fail = Verdict.Fail,

        Need = Lookup.Need,
        Find = Lookup.Find,
        Has = Lookup.Has,
        Skip = Verdict.Skip,
        Unproven = Verdict.Unproven,
        Note = Verdict.Note,

        Defer = Lifetime.Defer,
        Connect = Lifetime.Connect,
        Make = Lifetime.Make,
        Path = Lifetime.Path,
        Random = Lifetime.Random,
        Until = Lifetime.Until,
        Release = Lifetime.Release,
    }
end

return Check
