--[[
    core/Maid
    Tracks connections, instances, callbacks and destroyable objects so a
    component can release everything it created with a single :Clean().
]]

local Maid = {}
Maid.__index = Maid

function Maid.new()
    return setmetatable({ _Tasks = {} }, Maid)
end

function Maid:Give(Task: any): any
    table.insert(self._Tasks, Task)
    return Task
end

function Maid:Connect(Signal: RBXScriptSignal, Callback: (...any) -> ()): RBXScriptConnection
    return self:Give(Signal:Connect(Callback))
end

function Maid:Clean()
    local Tasks = self._Tasks
    for Index = #Tasks, 1, -1 do
        local Task = Tasks[Index]
        Tasks[Index] = nil

        local Kind = typeof(Task)
        if Kind == "RBXScriptConnection" then
            Task:Disconnect()
        elseif Kind == "Instance" then
            Task:Destroy()
        elseif Kind == "function" then
            task.spawn(Task)
        elseif Kind == "thread" then
            pcall(task.cancel, Task)
        elseif Kind == "table" and typeof(Task.Destroy) == "function" then
            Task:Destroy()
        end
    end
end

Maid.Destroy = Maid.Clean

return Maid
