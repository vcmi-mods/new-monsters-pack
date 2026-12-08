local Base = require("battleEvent/battleEvent")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

-- Use core:clone rather than constructing a summoned unit. The engine's clone
-- expiration logic specifically recognizes the core Clone spell's marker.
function Script:onBeforeAttack(server, battle, unit, other, payload)
    if not unit:isAlive() or not other or not other:isAlive() then return end
    if payload.isCounter or payload.attackIndex ~= 0 then return end
    if unit:isClone() or unit:hasClone() or not unit:isValidTarget(false) then return end
    if unit:hasBonuses({type = "BLOCK_CREATURE_MAGIC"}) then return end
    -- Preserve spell-level restrictions where inherited on the unit. Clone is level 4.
    if unit:hasBonuses({type = "BLOCK_MAGIC_ABOVE"}) and unit:getBonusesValue({type = "BLOCK_MAGIC_ABOVE"}) < 4 then return end
    if unit:hasBonuses({type = "BLOCK_MAGIC_BELOW"}) and unit:getBonusesValue({type = "BLOCK_MAGIC_BELOW"}) > 4 then return end
    local chance = self.val or 0
    if chance <= 0 then return end
    local spell = LIBRARY:getSpellByName("core:clone")
    if not spell then return end
    if not server:rollAbility(battle, unit, math.min(chance, 100)) then return end
    local duration = unit:getBonusesValue({type = "CREATURE_ENCHANT_POWER"})
    if duration <= 0 then duration = 3 end
    -- Explicit expert mastery permits tier 8. Native filterTarget checks validity
    -- and immunity; native clone.lua handles free hex, clone link and expiration.
    server:applySpellEffects(battle, unit, spell, {unit}, 3, duration, false)
end
return Script
