-- What the client tells about the pet: its name, level and loyalty, and whether it is at the
-- hunter's level (it gains no experience then until the hunter levels). Every value goes through
-- Plain first: a client may hide a value (a secret value), which cannot be compared or joined.
--
-- The classic clients give loyalty as one text from their PetLoyalty table, "(Loyalty Level 2)
-- Unruly"; a name in brackets, "Loyalty Level 2 (Unruly)", is read too; WoW: Forever gives the
-- name alone ("Unruly"); a bare number is taken as the rank. Without a number in it the rank comes from the training points, which total
-- pet level * (rank - 1), when they divide evenly. Clients after Burning Crusade have no loyalty.

local _, ns = ... ---@type string, ElvUIPetXPNamespace
local L = LibStub("AceLocale-3.0"):GetLocale("ElvUI_PetXP")

---@class ElvUIPetXPPet
local Pet = {}
ns.Pet = Pet

local MAX_RANK = 6

-- The loyalty colours, from friendly at rank 1 to exalted at 6, as EUI-PetXP has them.
local STOPS = {
    { 0.30, 0.70, 0.25 },
    { 0.25, 0.65, 0.50 },
    { 0.25, 0.50, 0.75 },
    { 0.35, 0.30, 0.80 },
}

---Whether the client hides the value.
---@param value GameValue
---@return boolean
local function Hidden(value)
    return issecretvalue ~= nil and issecretvalue(value)
end

---The value as a number, when it is one and the client shows it.
---@param value GameValue
---@return number?
local function PlainNumber(value)
    if type(value) ~= "number" or Hidden(value) then return nil end
    return value --[[@as number]]
end

---The value as a string, when it is one and the client shows it.
---@param value GameValue
---@return string?
local function PlainString(value)
    if type(value) ~= "string" or Hidden(value) then return nil end
    return value --[[@as string]]
end

---The first return of a client function; nil when the client has no such function.
---@param fn function?
---@return GameValue
local function Ask(fn)
    if type(fn) ~= "function" then return nil end
    return (fn()) --[[@as GameValue]]
end

---The pet's name, or "Pet" while the client hides it.
---@return string
function Pet.Name()
    return PlainString(UnitName("pet")) or L.PET --[[@as string]]
end

---The pet's level; nil while the client hides it.
---@return number?
function Pet.Level()
    return PlainNumber(UnitLevel("pet"))
end

---Whether the pet is at the hunter's level (or above), so gains no experience.
---@return boolean
function Pet.AtPlayerLevel()
    local pet, player = Pet.Level(), PlainNumber(UnitLevel("player"))
    return pet ~= nil and player ~= nil and pet >= player
end

---The rank the training points give: they total level * (rank - 1).
---@return number?
local function RankFromPoints()
    local total = PlainNumber(Ask(C_PetInfo and C_PetInfo.GetPetTrainingPoints or GetPetTrainingPoints))
    local level = Pet.Level()
    if not total or not level or level <= 0 or total % level ~= 0 then return nil end
    local rank = total / level + 1
    if rank > MAX_RANK then return nil end
    return rank
end

---The pet's loyalty rank (1 to 6) and its name as the client words it; either may be nil.
---@return number? rank
---@return string? name
function Pet.Loyalty()
    local value = Ask(C_PetInfo and C_PetInfo.GetPetLoyalty or GetPetLoyalty)
    local rank, text = PlainNumber(value), PlainString(value)
    local name ---@type string?
    if text and text ~= "" then
        rank = tonumber(text:match("%d+"))
        name = text:match("^%(.-%)%s*(.+)$") or text:match("%((.-)%)") or (not rank and text or nil)
    end
    rank = rank or RankFromPoints()
    if rank == nil and name == nil then return end
    return rank, name
end

---The colour of a loyalty rank, spread evenly over the stops.
---@param rank number
---@return number r
---@return number g
---@return number b
function Pet.LoyaltyColor(rank)
    local t = (math.min(math.max(rank, 1), MAX_RANK) - 1) / (MAX_RANK - 1) * (#STOPS - 1)
    local i = math.min(math.floor(t) + 1, #STOPS - 1)
    local f = t - (i - 1)
    local a, b = STOPS[i], STOPS[i + 1]
    return a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f
end

---The loyalty name in its rank's colour; plain without a rank, nil without a name.
---@return string?
function Pet.LoyaltyText()
    local rank, name = Pet.Loyalty()
    if not name then return nil end
    if not rank then return name end
    local r, g, b = Pet.LoyaltyColor(rank)
    return ("|cff%02x%02x%02x%s|r"):format(r * 255, g * 255, b * 255, name)
end
