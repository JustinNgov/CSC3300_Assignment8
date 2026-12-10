-- our custom check equals since Lua doesn't have one built in
local function checkEquals(expected, actual)
    if expected ~= actual then
        error(string.format("JLJ: Expected %s but got %s", expected, actual))
    end
end

local function checkError(fn)
    local ok, err = pcall(fn)
    if ok or not string.find(err, "JLJ", 1, true) then
        error("JLJ: Expected a JLJ error", 2)
    end
end





--ENVIRONMENT--
local TopEnv = {
    {sym = "false", val = {exprType = "BoolV", val = false}},
    {sym = "true", val = {exprType = "BoolV", val = true}},
    {sym = "+", val = {exprType = "PrimV", op = "+"}},
    {sym = "-", val = {exprType = "PrimV", op = "-"}},
    {sym = "*", val = {exprType = "PrimV", op = "*"}},
    {sym = "/", val = {exprType = "PrimV", op = "/"}},
    {sym = "=", val = {exprType = "PrimV", op = "="}},
    {sym = "<=", val = {exprType = "PrimV", op = "<="}}
}

local function NumC(n) return {exprType = "NumC", n = n} end
local function StrC(s) return {exprType = "StrC", s = s} end
local function IdC(sym) return {exprType = "IdC", sym = sym} end
local function IfC(bool, ifTrue, ifFalse)
    return {exprType = "IfC", bool = bool, ifTrue = ifTrue, ifFalse = ifFalse}
end
local function AppC(func, leftArg, rightArg)
    return {exprType = "AppC", func = func, leftArg = leftArg, rightArg = rightArg}
end
local function LamC(leftSym, rightSym, body)
    return {exprType = "LamC", leftSym = leftSym, rightSym = rightSym, body = body}
end

local function NumV(n) return {exprType = "NumV", n = n} end
local function StrV(s) return {exprType = "StrV", s = s} end
local function BoolV(b) return {exprType = "BoolV", val = b} end


--SYNTAX TYPE EXAMPLES--
local NumCExample = {
    exprType = "NumC",
    n = 327
}

local StrCExample = {
    exprType = "StrC",
    s = "hi"
}

local IdCExample = {
    exprType = "IdC",
    sym = "false"
}

local IfCExample = {
    exprType = "IfC",
    bool = {exprType = "IdC", sym = "false"},
    ifTrue = {exprType = "NumC", n = 1},
    ifFalse = {exprType = "NumC", n = 0}
}

local AppCExample = {
    exprType = "AppC",
    func = {exprType = "IdC", sym = "+"},
    leftArg = {exprType = "NumC", n = 300},
    rightArg = {exprType = "NumC", n = 27}
}

local LamCExample = {
    exprType = "LamC",
    leftSym = "x",
    rightSym = "y",
    body = {
        exprType = "AppC",
        func = {exprType = "IdC", sym = "+"},
        leftArg = {exprType = "IdC", sym = "x"},
        rightArg = {
            exprType = "AppC",
            func = {exprType = "IdC", sym = "+"},
            leftArg = {exprType = "IdC", sym = "y"},
            rightArg = {exprType = "NumC", n = 7}
        }
    }
}

local AppliedLamCExample = {
    exprType = "AppC",
    func = LamCExample,
    leftArg = {exprType = "NumC", n = 300},
    rightArg = {exprType = "NumC", n = 20}
}

--VALUE TYPES--
local NumVExample = {
    exprType = "NumV",
    n = 327
}

local StrVExample = {
    exprType = "StrV",
    s = "hi"
}

local BoolVExample = {
    exprType = "BoolV",
    val = true
}

local PrimVExample = {
    exprType = "PrimV",
    op = "+"
}

local CloVExample = {
    exprType = "CloV",
    leftSym = "x",
    rightSym = "y",
    expr = {
        exprType = "AppC",
        func = {exprType = "IdC", sym = "+"},
        leftArg = {exprType = "IdC", sym = "y"},
        rightArg = {
            exprType = "AppC",
            func = {exprType = "IdC", sym = "+"},
            leftArg = {exprType = "IdC", sym = "y"},
            rightArg = {exprType = "NumC", n = 7}
        }
    },
    env = TopEnv
}


--Takes a string and two tables storing values
--Returns a table storing a value
local function applyPrim(op, leftArg, rightArg)
    if op == "+" then
        if leftArg.exprType ~= "NumV" or rightArg.exprType ~= "NumV" then
            error("JLJ: Addition requires NumV and NumV")
        elseif type(leftArg.n) ~= "number" or type(rightArg.n) ~= "number" then 
            error("JLJ: Invalid NumV")
        end
        return {exprType = "NumV", n = leftArg.n + rightArg.n}

    elseif op == "-" then
        if leftArg.exprType ~= "NumV" or rightArg.exprType ~= "NumV" then
            error("JLJ: Subtraction requires NumV and NumV")
        elseif type(leftArg.n) ~= "number" or type(rightArg.n) ~= "number" then 
            error("JLJ: Invalid NumV")
        end
        return {exprType = "NumV", n = leftArg.n - rightArg.n}

    elseif op == "*" then
        if leftArg.exprType ~= "NumV" or rightArg.exprType ~= "NumV" then
            error("JLJ: Multiplication requires NumV and NumV")
        elseif type(leftArg.n) ~= "number" or type(rightArg.n) ~= "number" then 
            error("JLJ: Invalid NumV")
        end
        return {exprType = "NumV", n = leftArg.n * rightArg.n}
        
    elseif op == "/" then
        if leftArg.exprType ~= "NumV" or rightArg.exprType ~= "NumV" then
            error("JLJ: Division requires NumV and Non-Zero NumV")
        elseif type(leftArg.n) ~= "number" or type(rightArg.n) ~= "number" then 
            error("JLJ: Invalid NumV")
        elseif rightArg.n == 0 then
            error("JLJ: Cannot divide by Zero")
        end
        return {exprType = "NumV", n = leftArg.n / rightArg.n}
        
    elseif op == "=" then --Only works on NumV because lazy
        if leftArg.exprType == "NumV" and rightArg.exprType == "NumV" then
            if type(leftArg.n) ~= "number" or type(rightArg.n) ~= "number" then
                error("JLJ: Invalid NumV")
            end
            return {exprType = "BoolV", val = leftArg.n == rightArg.n}

        elseif leftArg.exprType == "StrV" and rightArg.exprType == "StrV" then
            if type(leftArg.s) ~= "string" or type(rightArg.s) ~= "string" then
                error("JLJ: Invalid StrV")
            end
            return {exprType = "BoolV", val = leftArg.s == rightArg.s}
            
        elseif leftArg.exprType == "BoolV" and rightArg.exprType == "BoolV" then
            if type(leftArg.val) ~= "boolean" or type(rightArg.val) ~= "boolean" then
                error("JLJ: Invalid BoolV")
            end
            return {exprType = "BoolV", val = leftArg.val == rightArg.val}

        else
            return {exprType = "BoolV", val = false}
        end

    elseif op == "<=" then --Only works on NumV because lazy
        if leftArg.exprType ~= "NumV" or rightArg.exprType ~= "NumV" then
            error("JLJ: Equalities requires NumV and NumV")
        elseif type(leftArg.n) ~= "number" or type(rightArg.n) ~= "number" then 
            error("JLJ: Invalid NumV")
        end
        return {exprType = "BoolV", val = leftArg.n <= rightArg.n}
    end
end

checkEquals(7, applyPrim("+", NumV(3), NumV(4)).n)
checkEquals(-1, applyPrim("-", NumV(3), NumV(4)).n)
checkEquals(12, applyPrim("*", NumV(3), NumV(4)).n)
checkEquals(4, applyPrim("/", NumV(8), NumV(2)).n)
checkEquals(true, applyPrim("<=", NumV(3), NumV(3)).val)
checkEquals(true, applyPrim("=", NumV(3), NumV(3)).val)

checkError(function() applyPrim("/", NumV(1), NumV(0)) end)
checkError(function() applyPrim("+", BoolV(true), NumV(1)) end)
checkError(function() applyPrim("-", StrV("a"), NumV(1)) end)
checkError(function() applyPrim("*", NumV(1), BoolV(false)) end)
checkError(function() applyPrim("<=", StrV("a"), NumV(1)) end)


--Takes a table storing a value
--Returns a string representing that value same as racket
local function serialize(val)
    if val.exprType == "NumV" then
        if val.n == math.floor(val.n) then
            return string.format("%d", val.n)
        end
        return tostring(val.n)

    elseif val.exprType == "StrV" then
        return string.format("%q", val.s)

    elseif val.exprType == "BoolV" then
        return tostring(val.val)

    elseif val.exprType == "CloV" then
        return "#<procedure>"

    elseif val.exprType == "PrimV" then
        return "#<primop>"
    end

    error("JLJ: invalid format to serialize ")
end

checkEquals("327", serialize(NumV(327)))
checkEquals("4", serialize(NumV(4.0)))
checkEquals("2.5", serialize(NumV(2.5)))

checkEquals('"hi"', serialize(StrV("hi")))
checkEquals("true", serialize(BoolV(true)))
checkEquals("false", serialize(BoolV(false)))

checkEquals("#<primop>", serialize({exprType = "PrimV", op = "+"}))
checkEquals("#<procedure>", serialize(CloVExample))
checkError(function() serialize({exprType = "blobglob"}) end)


local interp --Defined interp early so you can use it in the sub-interps

--Takes a table storing a NumC and a list of tables storing bindings
--Returns a table storing a NumV
local function interpNumC(expr, env)
    if type(expr.n) == "number" then --checks if expr contains a 'n', and if it is a number
        return {exprType = "NumV", n = expr.n}
    end

    error("JLJ: Invalid NumC")

end

-- Takes a table storing a StrC and a list of tables storing bindings
-- Returns a table storing a StrV
local function interpStrC(expr, env)
    if type(expr.s) == "string" then
        return {exprType = "StrV", s = expr.s}
    end

    error("JLJ: Invalid StrC")
end


--Takes a table storing an IdC and a list of tables storing bindings
--Returns a table storing a value
local function interpIdC(expr, env)
    if expr.sym == nil then --if there is no expr.sym, it will return nil and error
        error("JLJ: IdC did not contain sym")
    end

    for i, bind in ipairs(env) do
        if bind.sym == expr.sym then
            if type(bind.val) == nil then --checks if this bind contains a 'val'
                error("JLJ: Invalid Environment")
            else
                return bind.val
            end
        end
    end

    error("JLJ: Undefined Binding")

end

--Takes a table storing an IfC and a list of tables storing bindings
--Returns a table storing a value
local function interpIfC(expr, env)
    if expr.bool == nil then
        error("JLJ: IfC did not contain bool")
    elseif expr.ifTrue == nil then
        error("JLJ: IfC did not contain ifTrue")
    elseif expr.ifFalse == nil then
        error("JLJ: IfC did not contain ifElse")
    end

    local bool = interp(expr.bool, env)
    if type(bool.val) ~= "boolean" then --not equal is ~= for some reason
        error("JLJ: Invalid IfC Boolean")
    elseif bool.val then
        return interp(expr.ifTrue, env)
    elseif not bool.val then
        return interp(expr.ifFalse, env)
    end

    error("JLJ: Invalid IfC bool")

end

--Takes a table storing an AppC and a list of tables storing bindings
--Returns a table storing a value
local function interpAppC(expr, env)
    if expr.func == nil then
        error("JLJ: AppC did not contain func")
    elseif expr.leftArg == nil then
        error("JLJ: AppC did not contain leftArg")
    elseif expr.rightArg == nil then
        error("JLJ: AppC did not contain rightArg")
    end

    local funcVal = interp(expr.func, env)
    if funcVal.exprType == nil then
        error("JLJ: Interpreted AppC func did not contain exprType")

    elseif funcVal.exprType == "CloV" then
        if funcVal.expr == nil then
            error("JLJ: CloV did not contain expr")
        elseif funcVal.leftSym == nil then
            error("JLJ: CloV did not contain leftSym")
        elseif funcVal.rightSym == nil then
            error("JLJ: CloV did not contain rightSym")
        end

        -- This is fix for the mutated environments that builds on closures env
        local leftVal = interp(expr.leftArg, env)
        local rightVal = interp(expr.rightArg, env)

        local newEnv = {
            {sym = funcVal.leftSym, val = leftVal},
            {sym = funcVal.rightSym, val = rightVal}
        }

        for _, binding in ipairs(funcVal.env) do
            table.insert(newEnv, binding)
        end

        return interp(funcVal.expr, newEnv)



    elseif funcVal.exprType == "PrimV" then
        if funcVal.op == nil then
            error("JLJ: PrimV did not contain op")
        end

        return applyPrim(funcVal.op, interp(expr.leftArg, env), interp(expr.rightArg, env))
    end

    error("JLJ: Invalid AppC func")


end

--Takes a table storing a LamC and a list of tables storing bindings
--Returns a table storing a CloV
local function interpLamC(expr, env)
    if expr.body == nil then
        error("JLJ: LamC did not contain body")
    elseif expr.leftSym == nil then
        error("JLJ: LamC did not contain leftSym")
    elseif expr.rightSym == nil then
        error("JLJ: LamC did not contain rightSym")
    end

    return {
        exprType = "CloV",
        leftSym = expr.leftSym,
        rightSym = expr.rightSym,
        expr = expr.body,
        env = env}

end

--Stores the different interps in a table
local interps = {
    NumC = interpNumC,
    StrC = interpStrC,
    IdC = interpIdC,
    IfC = interpIfC,
    AppC = interpAppC,
    LamC = interpLamC,
}

--Takes a table storing an expression and a list of tables storing bindings
--Returns a table storing a value
interp = function(expr, env)
    if expr.exprType == nil then
        error("JLJ: expr to interp did not contain exprType")
    end

    local currInterp = interps[expr.exprType] --Gets the interp from corresponding interp from interps

    if currInterp ~= nil then
        return currInterp(expr, env)
    end

    error("JLJ: expr to interp did not contain exprType")

end


--Interprets expression in top env and serializes the result
local function topInterp(expr)
    return serialize(interp(expr, TopEnv))
end

-- originals with examples
print("NumCExample: ", topInterp(NumCExample))
print("StrCExample: ", topInterp(StrCExample))
print("IdCExample: ", topInterp(IdCExample))
print("IfCExample: ", topInterp(IfCExample))
print("AppCExample: ", topInterp(AppCExample))
print("LamCExample: ", topInterp(LamCExample))
print("AppliedLamCExample: ", topInterp(AppliedLamCExample))

--interpNumC
checkEquals("327", topInterp(NumCExample))
checkEquals('"hi"', topInterp(StrCExample))
checkError(function() topInterp({exprType = "NumC", n = "oops"}) end)

--interpIdC
checkEquals("#<primop>", topInterp(IdC("+")))
checkError(function() topInterp(IdC("notAVariable")) end)

--interpIfC
checkEquals("1", topInterp(IfC(IdC("true"), NumC(1), NumC(2))))
checkEquals("10", topInterp(IfC(AppC(IdC("<="), NumC(1), NumC(2)), NumC(10), NumC(20))))
checkError(function() topInterp(IfC(NumC(327), NumC(1), NumC(2))) end)

--interpAppC 
checkEquals("22", topInterp(AppC(IdC("+"), NumC(4), AppC(IdC("*"), NumC(9), NumC(2)))))
checkEquals("327", topInterp(AppliedLamCExample))
checkError(function() topInterp(AppC(NumC(5), NumC(1), NumC(2))) end)

--interpLamC
checkEquals("#<procedure>", topInterp(LamCExample))
checkError(function() topInterp({exprType = "LamC", leftSym = "x", rightSym = "y"}) end)