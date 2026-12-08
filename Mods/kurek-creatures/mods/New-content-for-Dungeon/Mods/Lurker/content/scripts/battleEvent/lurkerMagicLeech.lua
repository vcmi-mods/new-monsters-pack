local Base = require("battleEvent/battleEvent")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

-- Legacy SPELL_BEFORE_ATTACK always aims at the defender, even for positive spells.
-- Keep one 15% opportunity per initiating attack action. Prefer a friendly caster;
-- otherwise enchant the Lurker itself. Never enchant an enemy or a dead unit.
function Script:onBeforeAttack(server, battle, unit, other, payload)
    if not unit:isAlive() or not other or not other:isAlive() then return end
    if payload.isCounter or payload.attackIndex ~= 0 then return end
    if unit:hasBonuses({type = "BLOCK_CREATURE_MAGIC"}) then return end
    local spell = LIBRARY:getSpellByName(self.spell)
    if not spell then return end
    -- Public battle-query API exposes spellLikeAttack, not PASSIVE. Check level
    -- limits and receptiveness, and separately enforce Cursed Ground above.
    local mode = ENUM.SpellMode.spellLikeAttack
    local function valid(target)
        return target:isValidTarget(false) and not battle:isHostile(unit, target)
            and battle:canCastAt(unit, spell, mode, {{unit = target, hex = target:getPosition()}}, nil)
            and battle:isReceptive(unit, spell, mode, target)
    end
    local target = nil
    for _, candidate in ipairs(battle:getUnitsIf(function(u)
        return u:isValidTarget(false) and not battle:isHostile(unit, u)
            and (u:hasBonuses({type = "SPELLCASTER"}) or u:hasBonuses({type = "ENCHANTER"}))
    end)) do
        if valid(candidate) then target = candidate; break end
    end
    if not target and valid(unit) then target = unit end
    if not target then return end
    if not server:rollAbility(battle, unit, self.val or 0) then return end
    local duration = unit:getBonusesValue({type = "CREATURE_ENCHANT_POWER"})
    if duration <= 0 then duration = 3 end
    server:applySpellEffects(battle, unit, spell, {target}, 1, duration, false)
end
return Script
