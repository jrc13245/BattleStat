-- BattleStat: Combat Table Statistics Tracker for Turtle WoW

BattleStat = {}
BattleStat.currentWeaponType = "Unknown"
BattleStat.currentWeaponSkill = 0
BattleStat.currentEnemyLevel = 0
BattleStat.isDualWielding = false
BattleStat.mainHandSpeed = 0
BattleStat.offHandSpeed = 0

-- Constants
local STABILITY_THRESHOLD = 0.0005  -- Minimum change in percentage to be considered significant

local frame = nil
local weaponInfoText = nil
local headerTypeText = nil
local headerCountText = nil
local headerPercentText = nil
local headerExpectedText = nil
local resultTypeText = nil
local countText = nil
local percentText = nil
local expectedText = nil
local totalText = nil

-- Initialize the addon
function BattleStat:Initialize()
    -- Create the main frame
    frame = CreateFrame("Frame", "BattleStatFrame", UIParent)
    frame:SetWidth(340)
    frame:SetHeight(270)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    frame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true,
        tileSize = 32,
        edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 }
    })
    frame:SetBackdropColor(0, 0, 0, 1.0)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function() this:StartMoving() end)
    frame:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)

    -- Create title
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", frame, "TOP", 0, -15)
    title:SetText("BattleStat")

    -- Create close button
    local closeButton = CreateFrame("Button", "BattleStatCloseButton", frame, "UIPanelCloseButton")
    closeButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -2)
    closeButton:SetWidth(30)
    closeButton:SetHeight(30)
    closeButton:SetScript("OnClick", function()
        frame:Hide()
        DEFAULT_CHAT_FRAME:AddMessage("BattleStat window closed. Type /battlestat show to reopen.")
    end)

    -- Create weapon info text
    weaponInfoText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    weaponInfoText:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -40)
    weaponInfoText:SetJustifyH("LEFT")

    -- Header Column 1: Type (left-aligned)
    headerTypeText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    headerTypeText:SetPoint("TOPLEFT", weaponInfoText, "BOTTOMLEFT", 0, -5)
    headerTypeText:SetWidth(75)
    headerTypeText:SetJustifyH("LEFT")
    headerTypeText:SetText("Type")

    -- Header Column 2: Count (right-aligned)
    headerCountText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    headerCountText:SetPoint("LEFT", headerTypeText, "RIGHT", 5, 0)
    headerCountText:SetWidth(50)
    headerCountText:SetJustifyH("RIGHT")
    headerCountText:SetText("Count")

    -- Header Column 3: Percentage (right-aligned)
    headerPercentText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    headerPercentText:SetPoint("LEFT", headerCountText, "RIGHT", 5, 0)
    headerPercentText:SetWidth(65)
    headerPercentText:SetJustifyH("RIGHT")
    headerPercentText:SetText("%")

    -- Header Column 4: Expected (right-aligned)
    headerExpectedText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    headerExpectedText:SetPoint("LEFT", headerPercentText, "RIGHT", 5, 0)
    headerExpectedText:SetWidth(95)
    headerExpectedText:SetJustifyH("RIGHT")
    headerExpectedText:SetText("Expected %")

    -- Column 1: Result Type (left-aligned)
    resultTypeText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    resultTypeText:SetPoint("TOPLEFT", headerTypeText, "BOTTOMLEFT", 0, -2)
    resultTypeText:SetWidth(75)
    resultTypeText:SetJustifyH("LEFT")
    resultTypeText:SetJustifyV("TOP")

    -- Column 2: Count (right-aligned)
    countText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    countText:SetPoint("TOPLEFT", resultTypeText, "TOPRIGHT", 5, 0)
    countText:SetWidth(50)
    countText:SetJustifyH("RIGHT")
    countText:SetJustifyV("TOP")

    -- Column 3: Percentage (right-aligned, colored)
    percentText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    percentText:SetPoint("TOPLEFT", countText, "TOPRIGHT", 5, 0)
    percentText:SetWidth(65)
    percentText:SetJustifyH("RIGHT")
    percentText:SetJustifyV("TOP")

    -- Column 4: Expected Percentage (right-aligned)
    expectedText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    expectedText:SetPoint("TOPLEFT", percentText, "TOPRIGHT", 5, 0)
    expectedText:SetWidth(95)
    expectedText:SetJustifyH("RIGHT")
    expectedText:SetJustifyV("TOP")

    -- Create total text
    totalText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    totalText:SetPoint("TOPLEFT", resultTypeText, "BOTTOMLEFT", 0, -5)
    totalText:SetJustifyH("LEFT")

    -- Create reset button
    local resetButton = CreateFrame("Button", "BattleStatResetButton", frame, "UIPanelButtonTemplate")
    resetButton:SetWidth(100)
    resetButton:SetHeight(22)
    resetButton:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 15, 15)
    resetButton:SetText("Reset Current")
    resetButton:SetScript("OnClick", function() BattleStat:Reset() end)

    -- Create behind-target checkbox
    local behindCheckbox = CreateFrame("CheckButton", "BattleStatBehindCheckbox", frame, "UICheckButtonTemplate")
    behindCheckbox:SetWidth(24)
    behindCheckbox:SetHeight(24)
    behindCheckbox:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -15, 15)

    local behindLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    behindLabel:SetPoint("RIGHT", behindCheckbox, "LEFT", -5, 0)
    behindLabel:SetText("Behind Target")

    behindCheckbox:SetScript("OnClick", function()
        BattleStatDB.behindTarget = this:GetChecked() and true or false
        BattleStat:UpdateDisplay()
    end)

    -- Store checkbox reference for later use
    self.behindCheckbox = behindCheckbox

    frame:RegisterEvent("VARIABLES_LOADED")
    frame:SetScript("OnEvent", function()
        BattleStat:OnEvent(event, arg1)
    end)

    -- Handle show/hide to register/unregister events and save state
    frame:SetScript("OnShow", function()
        BattleStat:RegisterEvents()
        BattleStatDB.windowVisible = true
    end)

    frame:Hide()
    frame:SetScript("OnHide", function()
        BattleStat:UnregisterEvents()
        BattleStatDB.windowVisible = false
    end)

    -- Start hidden until VARIABLES_LOADED restores visibility state
    self:UpdateDisplay()
end

-- Get or create stats for current weapon/skill/enemy combination
function BattleStat:GetCurrentStats()
    -- Initialize BattleStatDB if it doesn't exist
    if not BattleStatDB then
        BattleStatDB = {}
    end

    local wt = self.currentWeaponType
    local ws = self.currentWeaponSkill
    local el = self.currentEnemyLevel
    local dw = self.isDualWielding and "DW" or "1H"

    if not BattleStatDB[wt] then
        BattleStatDB[wt] = {}
    end
    if not BattleStatDB[wt][ws] then
        BattleStatDB[wt][ws] = {}
    end
    if not BattleStatDB[wt][ws][el] then
        BattleStatDB[wt][ws][el] = {}
    end
    if not BattleStatDB[wt][ws][el][dw] then
        BattleStatDB[wt][ws][el][dw] = {
            results = {
                ["HIT"] = 0,
                ["CRIT"] = 0,
                ["MISS"] = 0,
                ["DODGE"] = 0,
                ["PARRY"] = 0,
                ["BLOCK"] = 0,
                ["GLANCING"] = 0
            },
            previousPercentages = {
                ["HIT"] = 0,
                ["CRIT"] = 0,
                ["MISS"] = 0,
                ["DODGE"] = 0,
                ["PARRY"] = 0,
                ["BLOCK"] = 0,
                ["GLANCING"] = 0
            }
        }
    end
    return BattleStatDB[wt][ws][el][dw]
end

-- Check if player has Dual Wield Specialization talent (Warrior)
function BattleStat:GetDualWieldSpecialization()
    local _, playerClass = UnitClass("player")
    if playerClass ~= "WARRIOR" then
        return 0
    end

    local tooltip = BattleStatTooltip or CreateFrame("GameTooltip", "BattleStatTooltip", nil, "GameTooltipTemplate")
    BattleStatTooltip = tooltip
    tooltip:SetOwner(UIParent, "ANCHOR_NONE")

    -- Scan talents for Dual Wield Specialization
    for tab = 1, GetNumTalentTabs() do
        for talent = 1, GetNumTalents(tab) do
            local name, _, _, _, rank = GetTalentInfo(tab, talent)
            -- Dual Wield Specialization is in the Fury tree
            if name and string.find(string.lower(name), "dual wield specialization") then
                if rank > 0 then
                    -- Returns the offhand hit bonus based on rank (2% per rank, up to 10% at rank 5)
                    tooltip:Hide()
                    return rank * 2
                end
            end
        end
    end

    tooltip:Hide()
    return 0
end

-- Get player's +hit% from gear, talents, and auras
function BattleStat:GetHitBonus()
    local tooltip = BattleStatTooltip or CreateFrame("GameTooltip", "BattleStatTooltip", nil, "GameTooltipTemplate")
    BattleStatTooltip = tooltip
    tooltip:SetOwner(UIParent, "ANCHOR_NONE")

    local hitBonus = 0
    local hitSetBonus = {}

    -- Scan gear for +hit
    for slot = 1, 19 do
        if tooltip:SetInventoryItem("player", slot) then
            local _, _, itemLink = string.find(GetInventoryItemLink("player", slot), "(item:%d+:%d+:%d+:%d+)")
            if itemLink then
                tooltip:ClearLines()
                tooltip:SetHyperlink(itemLink)
            end

            local setName = nil
            for line = 1, tooltip:NumLines() do
                local text = getglobal("BattleStatTooltipTextLeft" .. line)
                if text and text:GetText() then
                    -- "Equip: Improves your chance to hit by X%."
                    local _, _, value = string.find(text:GetText(), "Equip: Improves your chance to hit by (%d+)%%")
                    if value then
                        hitBonus = hitBonus + tonumber(value)
                    end

                    -- "/Hit +X" format
                    _, _, value = string.find(text:GetText(), "/Hit %+(%d+)")
                    if value then
                        hitBonus = hitBonus + tonumber(value)
                    end

                    -- Track set name
                    _, _, value = string.find(text:GetText(), "(.+) %(%d/%d%)")
                    if value then
                        setName = value
                    end

                    -- Set bonus hit
                    _, _, value = string.find(text:GetText(), "^Set: Improves your chance to hit by (%d+)%%")
                    if value and setName then
                        local alreadyCounted = false
                        for _, name in ipairs(hitSetBonus) do
                            if name == setName then
                                alreadyCounted = true
                                break
                            end
                        end
                        if not alreadyCounted then
                            table.insert(hitSetBonus, setName)
                            hitBonus = hitBonus + tonumber(value)
                        end
                        break
                    end
                end
            end
        end
    end

    -- Scan talents for +hit
    for tab = 1, GetNumTalentTabs() do
        for talent = 1, GetNumTalents(tab) do
            tooltip:SetTalent(tab, talent)
            for line = 1, tooltip:NumLines() do
                local text = getglobal("BattleStatTooltipTextLeft" .. line)
                if text and text:GetText() then
                    local _, _, _, _, rank = GetTalentInfo(tab, talent)
                    if rank > 0 then
                        local _, _, value = string.find(text:GetText(), "Increases your chance to hit with melee weapons by (%d+)%%")
                        if value then
                            hitBonus = hitBonus + tonumber(value)
                            break
                        end

                        _, _, value = string.find(text:GetText(), "Increases hit chance by (%d+)%% and increases the chance movement impairing effects")
                        if value then
                            hitBonus = hitBonus + tonumber(value)
                            break
                        end

                        _, _, value = string.find(text:GetText(), "Also increases chance to hit with melee attacks and spells by (%d+)%%")
                        if value then
                            hitBonus = hitBonus + tonumber(value)
                            break
                        end

                        _, _, value = string.find(text:GetText(), "Increases your chance to hit with melee attacks and spells by (%d+)%%")
                        if value then
                            hitBonus = hitBonus + tonumber(value)
                            break
                        end

                        _, _, value = string.find(text:GetText(), "Increases your chance to hit with spells and melee attacks by (%d+)%%")
                        if value then
                            hitBonus = hitBonus + tonumber(value)
                            break
                        end
                    end
                end
            end
        end
    end

    -- Scan auras for +hit
    local hitFromAura = 0
    local hitDebuff = 0

    for i = 1, 32 do
        local buffIndex = GetPlayerBuff(i, "HELPFUL")
        if buffIndex >= 0 then
            tooltip:ClearLines()
            tooltip:SetPlayerBuff(buffIndex)
            for line = 1, tooltip:NumLines() do
                local text = getglobal("BattleStatTooltipTextLeft" .. line)
                if text and text:GetText() then
                    local _, _, value = string.find(text:GetText(), "Chance to hit increased by (%d+)%%")
                    if value then
                        hitFromAura = hitFromAura + tonumber(value)
                    end

                    _, _, value = string.find(text:GetText(), "Improves your chance to hit by (%d+)%%")
                    if value then
                        hitFromAura = hitFromAura + tonumber(value)
                    end

                    _, _, value = string.find(text:GetText(), "Increases attack power by %d+ and chance to hit by (%d+)%%")
                    if value then
                        hitFromAura = hitFromAura + tonumber(value)
                    end
                end
            end
        end
    end

    -- Check for hit debuffs
    for i = 1, 32 do
        local buffIndex = GetPlayerBuff(i, "HARMFUL")
        if buffIndex >= 0 then
            tooltip:ClearLines()
            tooltip:SetPlayerBuff(buffIndex)
            for line = 1, tooltip:NumLines() do
                local text = getglobal("BattleStatTooltipTextLeft" .. line)
                if text and text:GetText() then
                    local _, _, value = string.find(text:GetText(), "Chance to hit reduced by (%d+)%%")
                    if value then
                        hitDebuff = hitDebuff + tonumber(value)
                    end

                    _, _, value = string.find(text:GetText(), "Chance to hit decreased by (%d+)%%")
                    if value then
                        hitDebuff = hitDebuff + tonumber(value)
                    end

                    if string.find(text:GetText(), "Lowered chance to hit") then
                        hitDebuff = hitDebuff + 25
                    end
                end
            end
        end
    end

    tooltip:Hide()

    local totalHit = hitBonus + hitFromAura - hitDebuff
    if totalHit < 0 then totalHit = 0 end

    return totalHit
end

-- Get player's melee crit chance from Attack spell tooltip
function BattleStat:GetMeleeCritChance()
    -- Attack spell is always in tab 1
    local _, _, offset, numSpells = GetSpellTabInfo(1)
    for spell = 1, numSpells do
        local spellName = GetSpellName(spell + offset, BOOKTYPE_SPELL)
        if spellName == "Attack" then
            -- Create tooltip to scan for crit text
            BattleStatTooltip = BattleStatTooltip or CreateFrame("GameTooltip", "BattleStatTooltip", nil, "GameTooltipTemplate")
            BattleStatTooltip:SetOwner(UIParent, "ANCHOR_NONE")
            BattleStatTooltip:SetSpell(spell + offset, BOOKTYPE_SPELL)

            for line = 1, BattleStatTooltip:NumLines() do
                local text = getglobal("BattleStatTooltipTextLeft" .. line)
                if text and text:GetText() then
                    local _, _, value = string.find(text:GetText(), "([%d.]+)%% chance to crit")
                    if value then
                        BattleStatTooltip:Hide()
                        return tonumber(value)
                    end
                end
            end
            BattleStatTooltip:Hide()
            break
        end
    end
    return 5 -- Fallback to 5% if not found
end

-- Calculate expected combat table percentages based on formulas with attack table cap
function BattleStat:CalculateExpectedPercentages(weaponSkill, enemyLevel)
    local defenseSkill = enemyLevel * 5
    local playerLevel = UnitLevel("player") or 60
    local baseWeaponSkill = playerLevel * 5

    -- Skill difference for dodge/parry/block reduction (vs enemy defense)
    local skillDiffVsEnemy = weaponSkill - defenseSkill

    -- Skill difference for hit bonus (vs player's base skill)
    local skillDiffVsBase = weaponSkill - baseWeaponSkill

    local expected = {}

    -- Get +hit% from gear, talents, and auras
    local hitBonus = self:GetHitBonus()

    -- Add hit bonus from weapon skill over base (0.2% per point over base)
    local hitFromSkill = skillDiffVsBase * 0.2
    local totalHitBonus = hitBonus + hitFromSkill

    -- Check for dual wield specialization
    local dwSpecBonus = 0
    if self.isDualWielding then
        dwSpecBonus = self:GetDualWieldSpecialization()
    end

    -- Calculate weapon speed weight for dual wielding
    local mhWeight = 1.0  -- mainhand weight
    local ohWeight = 0.0  -- offhand weight

    if self.isDualWielding and self.mainHandSpeed > 0 and self.offHandSpeed > 0 then
        -- In dual wielding, attacks alternate between MH and OH
        -- The ratio of attacks is inversely proportional to weapon speeds
        -- Total attacks over time T: T/MHspeed + T/OHspeed
        -- Mainhand proportion: (T/MHspeed) / (T/MHspeed + T/OHspeed) = OHspeed / (MHspeed + OHspeed)
        -- Offhand proportion: (T/OHspeed) / (T/MHspeed + T/OHspeed) = MHspeed / (MHspeed + OHspeed)
        local totalSpeed = self.mainHandSpeed + self.offHandSpeed
        mhWeight = self.offHandSpeed / totalSpeed
        ohWeight = self.mainHandSpeed / totalSpeed
    end

    -- Miss Chance with weapon speed weighting for dual wield
    -- Base miss chance calculation:
    -- Same level: 5%
    -- +1 level: 5.5%
    -- +2 level: 6.5%
    -- +3 level (boss): 8%

    local levelDiff = math.max(0, enemyLevel - playerLevel)
    local baseMissVsLevel
    if levelDiff >= 3 then
        baseMissVsLevel = 8  -- Boss level miss
    elseif levelDiff == 2 then
        baseMissVsLevel = 6.5
    elseif levelDiff == 1 then
        baseMissVsLevel = 5.5
    else
        baseMissVsLevel = 5
    end

    local missChanceMH = baseMissVsLevel
    local missChanceOH = baseMissVsLevel

    if self.isDualWielding then
        -- Both hands get the base DW penalty of 19%
        missChanceMH = baseMissVsLevel + 19
        missChanceOH = baseMissVsLevel + 19

        -- Apply hit bonus (includes both gear and weapon skill) to both hands
        missChanceMH = missChanceMH - totalHitBonus
        missChanceOH = missChanceOH - totalHitBonus

        -- DW Specialization only affects offhand
        missChanceOH = missChanceOH - dwSpecBonus

        -- Cap at 0%
        missChanceMH = math.max(0, missChanceMH)
        missChanceOH = math.max(0, missChanceOH)

        -- Weight by attack frequency
        expected["MISS"] = (missChanceMH * mhWeight) + (missChanceOH * ohWeight)

        -- Store individual hand miss chances for display
        expected["MISS_MH"] = missChanceMH
        expected["MISS_OH"] = missChanceOH
        expected["MISS_MH_WEIGHT"] = mhWeight * 100
        expected["MISS_OH_WEIGHT"] = ohWeight * 100
    else
        -- Single weapon - simple calculation
        expected["MISS"] = math.max(0, baseMissVsLevel - totalHitBonus)
        expected["MISS_MH"] = nil
        expected["MISS_OH"] = nil
    end

    -- Dodge Chance
    -- Base: 5% for mobs, Skill penalty: 0.1% per skill diff (vs enemy defense)
    -- Dodge works from all angles
    local baseDodge = 5
    local dodgeModifier = skillDiffVsEnemy * 0.1
    expected["DODGE"] = math.max(5, baseDodge - dodgeModifier)

    -- Parry Chance
    -- Set to 0 if attacking from behind
    if BattleStatDB and BattleStatDB.behindTarget then
        expected["PARRY"] = 0
    else
        expected["PARRY"] = 5 + math.max(0, enemyLevel - 60) * 3
    end

    -- Block Chance
    -- Base: 5% for mobs, Skill penalty: 0.1% per skill diff (vs enemy defense)
    -- Set to 0 if attacking from behind
    local baseBlock = 5
    local blockModifier = skillDiffVsEnemy * 0.1
    if BattleStatDB and BattleStatDB.behindTarget then
        expected["BLOCK"] = 0
    else
        expected["BLOCK"] = baseBlock - blockModifier
    end

    -- Glancing Blow Chance (level-based, weapon skill doesn't affect it)
    local levelBasedSkill = playerLevel * 5
    local glancingChance = 10 + (defenseSkill - levelBasedSkill) * 2
    expected["GLANCING"] = math.min(40, math.max(0, glancingChance))

    -- Crit Chance
    -- Base: Player's actual crit chance, Skill modifier (vs enemy defense): +0.04% per point
    local baseCrit = self:GetMeleeCritChance()
    local critModifier = skillDiffVsEnemy * 0.04
    local boss = (enemyLevel - playerLevel) >= 3
    expected["CRIT"] = baseCrit + critModifier - (boss and 3 or 0)

    -- ATTACK TABLE CAP IMPLEMENTATION
    -- The attack table has a strict priority order:
    -- 1. Miss (highest priority)
    -- 2. Dodge
    -- 3. Parry
    -- 4. Glancing
    -- 5. Block
    -- 6. Crit
    -- 7. Hit (fills remaining space)

    -- Calculate running total to implement the 100% cap
    local runningTotal = 0
    local cappedTable = {}

    -- Process in priority order
    local priority = {"MISS", "DODGE", "PARRY", "GLANCING", "BLOCK", "CRIT"}

    for _, key in ipairs(priority) do
        local remaining = 100 - runningTotal
        if expected[key] > 0 and remaining > 0 then
            cappedTable[key] = math.min(expected[key], remaining)
            runningTotal = runningTotal + cappedTable[key]
        else
            cappedTable[key] = 0
        end
    end

    -- Hit fills whatever remains (if anything)
    cappedTable["HIT"] = math.max(0, 100 - runningTotal)

    -- Copy MH/OH miss values if they exist
    if expected["MISS_MH"] then
        cappedTable["MISS_MH"] = expected["MISS_MH"]
        cappedTable["MISS_OH"] = expected["MISS_OH"]
        cappedTable["MISS_MH_WEIGHT"] = expected["MISS_MH_WEIGHT"]
        cappedTable["MISS_OH_WEIGHT"] = expected["MISS_OH_WEIGHT"]
    end

    return cappedTable
end

-- Update enemy level from target
function BattleStat:UpdateEnemyLevel()
    if UnitExists("target") and UnitCanAttack("player", "target") then
        local level = UnitLevel("target")
        if level > 0 then
            self.currentEnemyLevel = level
        elseif level == -1 then
            self.currentEnemyLevel = 63 -- Boss level (skull)
        end
    elseif UnitExists("target") then
        -- Friendly or neutral target - use their level anyway for display
        local level = UnitLevel("target")
        if level > 0 then
            self.currentEnemyLevel = level
        end
    end
    -- If no target at all, keep the previous level
end

-- Event handler
function BattleStat:OnEvent(event, arg1)
    if event == "VARIABLES_LOADED" then
        -- Initialize BattleStatDB if it doesn't exist
        if not BattleStatDB then
            BattleStatDB = {}
        end

        -- Set default window visibility if not set
        if BattleStatDB.windowVisible == nil then
            BattleStatDB.windowVisible = true
        end

        -- Set default behind target mode
        if BattleStatDB.behindTarget == nil then
            BattleStatDB.behindTarget = false
        end

        -- Restore checkbox state
        if self.behindCheckbox then
            self.behindCheckbox:SetChecked(BattleStatDB.behindTarget)
        end

        -- Restore window visibility state
        if BattleStatDB.windowVisible then
            frame:Show()
        else
            frame:Hide()
        end
    elseif event == "PLAYER_LOGIN" then
        self:UpdateWeaponInfo()
        self:UpdateDisplay()
    elseif event == "UNIT_INVENTORY_CHANGED" and arg1 == "player" then
        self:UpdateWeaponInfo()
        self:UpdateDisplay()
    elseif event == "CHAT_MSG_COMBAT_SELF_HITS" then
        self:UpdateEnemyLevel()
        self:ParseCombatHit(arg1)
    elseif event == "CHAT_MSG_COMBAT_SELF_MISSES" then
        self:UpdateEnemyLevel()
        self:ParseCombatMiss(arg1)
    elseif event == "PLAYER_TARGET_CHANGED" then
        self:UpdateEnemyLevel()
        self:UpdateDisplay()
    end
end

function BattleStat:IsDualWielding()
    local _, _, offmin = UnitAttackBothHands("player")
    if offmin and offmin > 0 then
        return true
    else
        return false
    end
end

-- Update weapon information and weapon speeds
function BattleStat:UpdateWeaponInfo()
    local hasMainHandEnchant, mainHandExpiration, mainHandCharges, hasOffHandEnchant, offHandExpiration, offHandCharges = GetWeaponEnchantInfo()

    local link = GetInventoryItemLink("player", 16)
    if link then
        local itemString = string.match(link, "item:%d+")
        local name, _, _, _, _, itemType = GetItemInfo(itemString)
        self.currentWeaponType = itemType or "Unknown"
    else
        self.currentWeaponType = "Unarmed"
    end

    local wasDualWielding = self.isDualWielding

    self.isDualWielding = self:IsDualWielding()

    local skill, modifier = UnitAttackBothHands("player")
    if skill then
        self.currentWeaponSkill = skill + modifier
    end

    -- Get weapon speeds
    local mainSpeed, offSpeed = UnitAttackSpeed("player")
    self.mainHandSpeed = mainSpeed or 0
    self.offHandSpeed = offSpeed or 0

    self:UpdateEnemyLevel()

    if self.isDualWielding ~= wasDualWielding or not self.wasInitialized then
        self.wasInitialized = true
        self:UpdateDisplay()
    end
end

-- Parse combat hit messages
function BattleStat:ParseCombatHit(msg)
    local stats = self:GetCurrentStats()

    if string.find(msg, "crit") or string.find(msg, "critical") then
        stats.results["CRIT"] = stats.results["CRIT"] + 1
    elseif string.find(msg, "glancing") then
        stats.results["GLANCING"] = stats.results["GLANCING"] + 1
    elseif string.find(msg, "blocked") or string.find(msg, "block") then
        stats.results["BLOCK"] = stats.results["BLOCK"] + 1
    else
        -- Normal hit
        stats.results["HIT"] = stats.results["HIT"] + 1
    end
    self:UpdateDisplay()
end

-- Parse combat miss messages
function BattleStat:ParseCombatMiss(msg)
    local stats = self:GetCurrentStats()

    if string.find(msg, "miss") then
        stats.results["MISS"] = stats.results["MISS"] + 1
    elseif string.find(msg, "dodge") then
        stats.results["DODGE"] = stats.results["DODGE"] + 1
    elseif string.find(msg, "parry") or string.find(msg, "parries") then
        stats.results["PARRY"] = stats.results["PARRY"] + 1
    elseif string.find(msg, "block") then
        stats.results["BLOCK"] = stats.results["BLOCK"] + 1
    end
    self:UpdateDisplay()
end

-- Format number with comma separators
function BattleStat:FormatNumber(num)
    local formatted = tostring(num)
    local k
    while true do
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", '%1,%2')
        if k == 0 then break end
    end
    return formatted
end

-- Update the display
function BattleStat:UpdateDisplay()
    if not resultTypeText then return end

    local stats = self:GetCurrentStats()

    -- Calculate total
    local total = 0
    for _, count in pairs(stats.results) do
        total = total + count
    end

    -- Set weapon info with dual wield indicator
    local weaponStr = self.currentWeaponType
    if self.isDualWielding then
        weaponStr = weaponStr .. " (DW)"

        -- Show weapon speeds
        if self.mainHandSpeed > 0 and self.offHandSpeed > 0 then
            weaponStr = weaponStr .. string.format(" [%.2f/%.2f]", self.mainHandSpeed, self.offHandSpeed)
        end

        -- Check for DW Spec talent and show if present
        local dwSpec = self:GetDualWieldSpecialization()
        if dwSpec > 0 then
            weaponStr = weaponStr .. " [+" .. dwSpec .. "% OH]"
        end
    end

    weaponInfoText:SetText(string.format("%s: %d skill vs Lv%d",
        weaponStr, self.currentWeaponSkill, self.currentEnemyLevel))

    -- Fixed order matching combat roll table sequence
    local sortedResults = {
        {"Miss", "MISS"},
        {"Dodge", "DODGE"},
        {"Parry", "PARRY"},
        {"Glancing", "GLANCING"},
        {"Blocked", "BLOCK"},
        {"Crit", "CRIT"},
        {"Normal Hit", "HIT"}
    }

    if self.isDualWielding ~= self:IsDualWielding() then
        self.isDualWielding = self:IsDualWielding()
    end

    -- Get expected percentages
    local expectedPercentages = self:CalculateExpectedPercentages(self.currentWeaponSkill, self.currentEnemyLevel)

    -- Build column data with color coding
    local resultTypes = ""
    local counts = ""
    local percentages = ""
    local expectedColumn = ""
    local largestChange = 0

    for _, result in ipairs(sortedResults) do
        local name = result[1]
        local key = result[2]
        local count = stats.results[key]
        local percentage = 0

        if total > 0 then
            percentage = (count / total) * 100
        end

        -- Always show all hit types, even with 0 count
        resultTypes = resultTypes .. name .. "\n"
        counts = counts .. self:FormatNumber(count) .. "\n"

        -- Get previous percentage and expected percentage
        local prevPercent = stats.previousPercentages[key] or 0
        local change = percentage - prevPercent
        local expected = expectedPercentages[key] or 0
        local delta = percentage - expected

        -- Track largest change
        if math.abs(change) > math.abs(largestChange) then
            largestChange = change
        end

        -- Color code based on change from previous
        local colorCode = "|cffffffff"  -- White (default)
        if math.abs(change) > STABILITY_THRESHOLD then
            if change > 0 then
                colorCode = "|cff00ff00"  -- Green (increase)
            else
                colorCode = "|cffff0000"  -- Red (decrease)
            end
        end

        percentages = percentages .. colorCode .. string.format("%.2f%%|r\n", percentage)

        -- Display expected percentage with delta
        local deltaStr = ""
        if math.abs(delta) > 0.01 then
            deltaStr = string.format(" (%+.2f)", delta)
        end
        expectedColumn = expectedColumn .. string.format("%.2f%%%s\n", expected, deltaStr)

        -- Store current percentage for next update
        stats.previousPercentages[key] = percentage

        -- Add sub-entries for MH/OH miss breakdown if dual wielding
        if key == "MISS" and self.isDualWielding then
            if expectedPercentages["MISS_MH"] and expectedPercentages["MISS_OH"] then
                -- Mainhand miss
                resultTypes = resultTypes .. "|cffaaaaaa  MH|r\n"
                counts = counts .. "|cffaaaaaa--|r\n"
                percentages = percentages .. "|cffaaaaaa--|r\n"
                expectedColumn = expectedColumn .. string.format("|cffaaaaaa%.2f%% (%.1f%% atk)|r\n",
                    expectedPercentages["MISS_MH"], expectedPercentages["MISS_MH_WEIGHT"])

                -- Offhand miss
                resultTypes = resultTypes .. "|cffaaaaaa  OH|r\n"
                counts = counts .. "|cffaaaaaa--|r\n"
                percentages = percentages .. "|cffaaaaaa--|r\n"
                expectedColumn = expectedColumn .. string.format("|cffaaaaaa%.2f%% (%.1f%% atk)|r\n",
                    expectedPercentages["MISS_OH"], expectedPercentages["MISS_OH_WEIGHT"])
            end
        end
    end

    -- Add largest change indicator at the bottom of % column
    if math.abs(largestChange) < STABILITY_THRESHOLD then
        percentages = percentages .. "|cff888888[Results Stable]|r"
    elseif math.abs(largestChange) > STABILITY_THRESHOLD then
        local changeColor = "|cffffffff"
        if largestChange > 0 then
            changeColor = "|cff00ff00"
        elseif largestChange < 0 then
            changeColor = "|cffff0000"
        end
        percentages = percentages .. changeColor .. string.format("%+.4f%%Δ|r", largestChange)
    end

    -- Set column texts
    resultTypeText:SetText(resultTypes)
    countText:SetText(counts)
    percentText:SetText(percentages)
    expectedText:SetText(expectedColumn)

    -- Set total
    totalText:SetText(string.format("Total attacks: %s", self:FormatNumber(total)))
end

-- Reset statistics for current weapon/skill/enemy level combination
function BattleStat:Reset()
    local wt = self.currentWeaponType
    local ws = self.currentWeaponSkill
    local el = self.currentEnemyLevel
    local dw = self.isDualWielding and "DW" or "1H"

    if BattleStatDB and BattleStatDB[wt] and BattleStatDB[wt][ws] and BattleStatDB[wt][ws][el] and BattleStatDB[wt][ws][el][dw] then
        BattleStatDB[wt][ws][el][dw] = nil
    end
    self:UpdateDisplay()
end

-- Register/unregister events
function BattleStat:RegisterEvents()
    if frame then
        frame:RegisterEvent("CHAT_MSG_COMBAT_SELF_HITS")
        frame:RegisterEvent("CHAT_MSG_COMBAT_SELF_MISSES")
        frame:RegisterEvent("PLAYER_LOGIN")
        frame:RegisterEvent("UNIT_INVENTORY_CHANGED")
        frame:RegisterEvent("PLAYER_TARGET_CHANGED")
    end
end

function BattleStat:UnregisterEvents()
    if frame then
        frame:UnregisterEvent("CHAT_MSG_COMBAT_SELF_HITS")
        frame:UnregisterEvent("CHAT_MSG_COMBAT_SELF_MISSES")
        frame:UnregisterEvent("PLAYER_LOGIN")
        frame:UnregisterEvent("UNIT_INVENTORY_CHANGED")
        frame:UnregisterEvent("PLAYER_TARGET_CHANGED")
    end
end

-- Slash command
SLASH_BATTLESTAT1 = "/battlestat"
SlashCmdList["BATTLESTAT"] = function(msg)
    msg = string.lower(msg or "")

    if msg == "reset" then
        -- Reset window position to center
        if frame then
            frame:ClearAllPoints()
            frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
            DEFAULT_CHAT_FRAME:AddMessage("BattleStat: Window position reset.")
        end
    elseif msg == "show" then
        if frame then
            frame:Show()
        end
    elseif msg == "hide" then
        if frame then
            frame:Hide()
        end
    else
        -- Show help
        DEFAULT_CHAT_FRAME:AddMessage("BattleStat Commands:")
        DEFAULT_CHAT_FRAME:AddMessage("  /battlestat show - Show window")
        DEFAULT_CHAT_FRAME:AddMessage("  /battlestat hide - Hide window")
        DEFAULT_CHAT_FRAME:AddMessage("  /battlestat reset - Reset window position")
    end
end

-- Initialize on load
BattleStat:Initialize()
