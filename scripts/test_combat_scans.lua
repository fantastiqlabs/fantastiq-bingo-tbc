-- Replay a fixed workload through the TBC handler without a running WoW client.
local addon = {}
SlashCmdList = {}
CreateFrame = function() return { RegisterEvent = function() end, SetScript = function() end } end
UnitInRaid = function() return 1 end
RaidBingoDB = { autoMarkEvents = true }
assert(loadfile("raid_bingo_addon.lua"))("raid_bingo_addon", addon)

local scans, guidCalls, updates = 0, 0, 0
local marks, squares = {}, {}
for i = 1, 25 do squares[i] = { text = "Manual square" } end
squares[1] = { category = "boss", text = "Defeat Illidan" }
squares[2] = { category = "mob", text = "Kill a Scout" }
squares[3] = { text = "Get hit by Scout's Bolt" }
squares[4] = { text = "Flame", autoMark = { spellIds = { 42 } } }
squares[5] = { id = "custom_1_test", text = squares[3].text }
squares[13] = squares[3]
UnitGUID = function() guidCalls = guidCalls + 1; return "me" end
function addon:GetCardData() scans = scans + 1; return { squares = squares } end
function addon:GetPlayerMarks() return marks end
function addon:IsFreeSpace(index) return index == 13 end
function addon:SavePlayerMarks() end
function addon:UpdateCard() updates = updates + 1 end
function addon:CheckForCompletedLines() end

local function emit(event, guid, target, spell)
    CombatLogGetCurrentEventInfo = function()
        return 0, event, nil, nil, "Scout", nil, nil, guid, target, nil, nil, spell, "Bolt"
    end
    addon:OnCombatLogEvent()
end

for i = 1, 1000 do
    emit("SPELL_HEAL", "me", "Player", 42)
    emit("SPELL_DAMAGE", "other", "Ally", 42)
end
assert(next(marks) == nil and updates == 0)
emit("UNIT_DIED", "boss", "Illidan")
emit("PARTY_KILL", "mob", "Scout")
assert(marks[1] and marks[2] and not marks[3] and updates == 2)
emit("SPELL_DAMAGE", "me", "Player", 1)
assert(marks[3] and not marks[4] and updates == 3)
emit("SPELL_PERIODIC_DAMAGE", "me", "Player", 42)
assert(marks[4] and updates == 4)
marks[3] = nil
emit("SPELL_AURA_APPLIED", "me", "Player", 1)
assert(marks[3] and not marks[5] and not marks[13] and updates == 5)
print("2005 events, card scans:", scans, "player GUID lookups:", guidCalls)
assert(scans == 5 and guidCalls == 1003)
