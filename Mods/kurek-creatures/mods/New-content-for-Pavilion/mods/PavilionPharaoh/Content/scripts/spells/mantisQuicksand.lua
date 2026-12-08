local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:apply(mechanics, server, target)
    local hero = mechanics:getHeroCaster()
    if hero and mechanics:getSpell():getJsonKey() == "core:quicksand" then
        local extra = hero:getBonuses({type = "NONE"})
            :filter(function(b)
                return b:getStacking() == "mantis.quicksand.extraPatches"
            end):totalValue()
        if extra > 0 then
            local proxy = setmetatable({patchCount = (self.patchCount or 0) + extra}, {__index = self})
            return Base.apply(proxy, mechanics, server, target)
        end
    end
    return Base.apply(self, mechanics, server, target)
end
return Script
