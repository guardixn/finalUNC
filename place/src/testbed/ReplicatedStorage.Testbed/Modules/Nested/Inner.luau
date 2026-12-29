local Inner: {[string]: any} = {
    Name = "Inner"
}

function Inner.GetScript(): ModuleScript
    return script
end

return Inner