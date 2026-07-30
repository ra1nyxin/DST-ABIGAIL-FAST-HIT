local _G = GLOBAL

local NORMAL_AURA_RADIUS = 8
local NORMAL_AURA_TICK_PERIOD = 0.5
local NORMAL_ATTACK_RANGE = 6
local NORMAL_ATTACK_PERIOD = 2
local GESTALT_ATTACK_RANGE = 12
local GESTALT_ATTACK_PERIOD = 1.5
local NATURAL_REGEN_BONUS = 1
local NATURAL_REGEN_PERIOD = 1
local SPEED_MULTIPLIER = 2
local VISUAL_SCALE = 0.5

local SPEED_KEY = "dst_abigail_fast_hit_speed"
local REGEN_KEY = "dst_abigail_fast_hit_regen"

local function GetBondLevel(inst)
    local player = inst._playerlink
    local bond = player ~= nil and player.components.ghostlybond or nil
    return bond ~= nil and bond.bondlevel or 1
end

local function RefreshLightRadius(inst)
    if inst.Light == nil then
        return
    end

    local light_values = _G.TUNING.ABIGAIL_LIGHTING[GetBondLevel(inst)] or _G.TUNING.ABIGAIL_LIGHTING[1]
    inst.Light:SetRadius((light_values.r or 0) * 2)
end

local function ApplyAuraStats(inst)
    local aura = inst.components.aura
    if aura ~= nil then
        aura.radius = NORMAL_AURA_RADIUS
        aura.tickperiod = NORMAL_AURA_TICK_PERIOD
    end
end

local function ApplyCombatStats(inst)
    local combat = inst.components.combat
    if combat == nil then
        return
    end

    if inst:HasTag("gestalt") then
        combat:SetAttackPeriod(GESTALT_ATTACK_PERIOD)
        combat.attackrange = GESTALT_ATTACK_RANGE
    else
        combat:SetAttackPeriod(NORMAL_ATTACK_PERIOD)
        combat.attackrange = NORMAL_ATTACK_RANGE
    end
end

local function RefreshStats(inst)
    ApplyAuraStats(inst)
    ApplyCombatStats(inst)
    RefreshLightRadius(inst)
end

local function WrapFormSetters(inst)
    local set_to_gestalt = inst.SetToGestalt
    if set_to_gestalt ~= nil then
        inst.SetToGestalt = function(target)
            set_to_gestalt(target)
            RefreshStats(target)
        end
    end

    local set_to_normal = inst.SetToNormal
    if set_to_normal ~= nil then
        inst.SetToNormal = function(target)
            set_to_normal(target)
            RefreshStats(target)
        end
    end
end

AddPrefabPostInit("abigail", function(inst)
    if not _G.TheWorld.ismastersim then
        return
    end

    WrapFormSetters(inst)
    inst.Transform:SetScale(VISUAL_SCALE, VISUAL_SCALE, VISUAL_SCALE)

    local locomotor = inst.components.locomotor
    if locomotor ~= nil then
        locomotor:SetExternalSpeedMultiplier(inst, SPEED_KEY, SPEED_MULTIPLIER)
    end

    local health = inst.components.health
    if health ~= nil then
        -- Preserve Abigail's vanilla 1 HP/s regeneration and add another 1 HP/s.
        health:AddRegenSource(inst, NATURAL_REGEN_BONUS, NATURAL_REGEN_PERIOD, REGEN_KEY)
    end

    RefreshStats(inst)
    inst:DoTaskInTime(0, RefreshStats)

    -- Bond-level changes and save restoration can reset the base light radius.
    -- This task only reapplies the derived values; it does not alter buffs.
    inst._dafh_refresh_task = inst:DoPeriodicTask(1, RefreshStats, 1)
end)
