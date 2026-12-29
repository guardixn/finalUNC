local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local Testbed: any = ReplicatedStorage:WaitForChild("Testbed")
local Hub: any = require(Testbed:WaitForChild("Modules"):WaitForChild("Hub"))

type Listener = {
    Count: number,
    Values: any,
    Connection: RBXScriptConnection
}

local Listeners: {[string]: Listener} = {}

local Actions: {[string]: (...any) -> ...any} = {
    Call = function(Function: (...any) -> ...any, ...): ...any
        return Function(...)
    end,
    Index = function(Object: any, Key: string)
        return Object[Key]
    end,
    NewIndex = function(Object: any, Key: string, Value: any)
        Object[Key] = Value
    end,
    Namecall = function(Object: any, Name: string)
        return Object:GetAttribute(Name)
    end,
    Script = function()
        return script
    end,
    Seen = function()
        return Hub.Seen.Name, Hub.Seen.Text
    end,
    Listen = function(Signal: RBXScriptSignal, Name: string)
        local Listener: any = {
            Count = 0,
            Values = table.pack()
        }

        Listener.Connection = Signal:Connect(function(...)
            Listener.Count += 1
            Listener.Values = table.pack(...)
        end)
        Listeners[Name] = Listener
    end,
    Heard = function(Name: string)
        return Listeners[Name].Count, table.unpack(Listeners[Name].Values, 1, Listeners[Name].Values.n)
    end,
    Forget = function(Name: string)
        Listeners[Name].Connection:Disconnect()
        Listeners[Name] = nil
    end
}

local function Invoke(Name: string, ...: any): ...any
    return Actions[Name](...)
end

local function Answer(...: any): ...any
    return "answer", ...
end

Testbed:WaitForChild("Objects"):WaitForChild("Caller").OnInvoke = Invoke
Testbed:WaitForChild("Remotes"):WaitForChild("Ask").OnClientInvoke = Answer
script:SetAttribute("Ran", true)

while true do
    task.wait(1)
end