local Twin: {[string]: any} = {
    Value = 1201
}

function Twin.Double(): number
    return Twin.Value * 2
end

return Twin