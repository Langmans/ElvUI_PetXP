-- A simulated client for the plugin: the parts of ElvUI it touches (E, the DataBars module with the
-- Pet Experience bar ElvUI makes for a hunter, the options table, LibElvUIPlugin), the pet API in
-- the shape each client has it, the tooltip and the character window. NewClient() resets the
-- globals, loads the .toc's files and logs in: ElvUI builds its bar, then initialises the plugin's
-- module, as ElvUI does with its plugins' modules after its own.

---@class TestPet
---@field name string
---@field level number
---@field xp number
---@field max number
---@field loyalty string|number|nil what the client's loyalty API returns
---@field points number? the training points total

---@class TestClientOptions
---@field client "era"|"tbc"|"forever"|"retail"? default "era"
---@field class string? default "HUNTER"
---@field pet TestPet|false|nil default a level 10 Cat; false: none out
---@field playerLevel number? default 20
---@field secret table<string, boolean>? values the client hides: "name", "level", "loyalty", "points"
---@field invalidEvents string[]? events this client does not know
---@field noOptions boolean? ElvUI_Options not loaded

-- What the client returns for a value it hides (issecretvalue says so).
SECRET = setmetatable({}, {
    __tostring = function()
        return "<secret>"
    end,
})

---A frame, a status bar or a font string: what the code calls on one.
---@param parent table?
---@return table
local function Region(parent)
    local r = { shown = true, scripts = {}, parent = parent }
    function r:Show()
        self.shown = true
    end
    function r:Hide()
        self.shown = false
    end
    function r:SetShown(v)
        self.shown = not not v
    end
    function r:IsShown()
        return self.shown
    end
    function r:IsVisible()
        return self.shown and (not self.parent or self.parent:IsVisible())
    end
    function r:SetScript(name, fn)
        self.scripts[name] = fn
    end
    function r:GetScript(name)
        return self.scripts[name]
    end
    function r:HookScript(name, fn)
        local old = self.scripts[name]
        self.scripts[name] = function(...)
            if old then old(...) end
            fn(...)
        end
    end
    ---Runs a script as the client would: the frame first, then the script's own arguments.
    function r:Run(name, ...)
        local fn = self.scripts[name]
        if fn then fn(self, ...) end
    end
    function r:SetText(text)
        self.text = text
    end
    function r:GetText()
        return self.text
    end
    return r
end

local function copy(t)
    local c = {}
    for k, v in pairs(t) do
        c[k] = type(v) == "table" and copy(v) or v
    end
    return c
end

---@param opts TestClientOptions?
function NewClient(opts)
    opts = opts or {}
    local kind = opts.client or "era"
    local secret = opts.secret or {}
    local client = { calls = {}, events = {}, modules = {}, ns = {}, tooltip = {} }
    client.pet = opts.pet == nil and { name = "Shadow", level = 10, xp = 50, max = 100, loyalty = nil } or opts.pet
    client.playerLevel = opts.playerLevel or 20

    local function record(name, ...)
        client.calls[#client.calls + 1] = { name, ... }
    end
    function client:called(name)
        local found = {}
        for _, call in ipairs(self.calls) do
            if call[1] == name then found[#found + 1] = { unpack(call, 2) } end
        end
        return found
    end
    local function hide(key, value)
        if secret[key] then return SECRET end
        return value
    end

    -- The pet API. GetPetExperience is on every client; retail answers 0 / 0 for every pet.
    function issecretvalue(v)
        return v == SECRET
    end
    function HasPetUI()
        return client.pet and true or false
    end
    function GetPetExperience()
        if not client.pet or kind == "retail" then return 0, 0 end
        return client.pet.xp, client.pet.max
    end
    function UnitLevel(unit)
        if unit == "player" then return client.playerLevel end
        if unit == "pet" and client.pet then return hide("level", client.pet.level) end
        return 0
    end
    function UnitName(unit)
        if unit == "pet" and client.pet then return hide("name", client.pet.name) end
        return nil
    end
    local function loyalty()
        if not client.pet then return nil end
        return hide("loyalty", client.pet.loyalty)
    end
    local function points()
        if not client.pet then return 0, 0 end
        return hide("points", client.pet.points or 0), 0
    end
    GetPetLoyalty, GetPetTrainingPoints, C_PetInfo = nil, nil, nil
    if kind == "era" or kind == "tbc" then
        GetPetLoyalty, GetPetTrainingPoints = loyalty, points
    elseif kind == "forever" then
        C_PetInfo = { GetPetLoyalty = loyalty, GetPetTrainingPoints = points }
    end
    local invalid = {}
    for _, event in ipairs(opts.invalidEvents or {}) do
        invalid[event] = true
    end
    C_EventUtils = {
        IsEventValid = function(event)
            return not invalid[event]
        end,
    }

    -- The tooltip: its lines in order, cleared by ClearLines.
    GameTooltip = {
        ClearLines = function()
            client.tooltip = {}
        end,
        AddLine = function(_, text)
            client.tooltip[#client.tooltip + 1] = text
        end,
        AddDoubleLine = function(_, left, right)
            client.tooltip[#client.tooltip + 1] = left .. " " .. right
        end,
        Show = function()
            record("TooltipShow")
        end,
    }

    -- The character window: a pet tab on the classic clients, a pet side pane on WoW: Forever's
    -- retail-style paper doll.
    CharacterFrame = Region()
    CharacterFrame:Hide()
    PetPaperDollFrame, PaperDollFrame, PAPERDOLL_SIDEBARS, PAPERDOLL_SIDEBARTAB_PET = nil, nil, nil, nil
    GetPaperDollSideBarFrame, PaperDollFrame_SetSidebar = nil, nil
    if kind == "forever" or kind == "retail" then
        PaperDollFrame = Region(CharacterFrame)
        PAPERDOLL_SIDEBARTAB_PET = { name = "Pet" }
        PAPERDOLL_SIDEBARS =
            { { name = "Stats" }, { name = "Equipment" }, { name = "Titles" }, PAPERDOLL_SIDEBARTAB_PET }
        client.panes = {}
        for i = 1, #PAPERDOLL_SIDEBARS do
            client.panes[i] = Region(PaperDollFrame)
            client.panes[i]:Hide()
        end
        function GetPaperDollSideBarFrame(index)
            return client.panes[index]
        end
        function PaperDollFrame_SetSidebar(_, index)
            record("SetSidebar", index)
        end
    else
        PetPaperDollFrame = Region(CharacterFrame)
    end
    function ToggleCharacter(tab, onlyShow)
        record("ToggleCharacter", tab, onlyShow)
    end
    function HideUIPanel(frame)
        record("HideUIPanel", frame)
    end

    -- LibStub with the libraries the plugin asks for: AceLocale (enough of it) and LibElvUIPlugin.
    local locales = {}
    local libs = {
        ["AceLocale-3.0"] = {
            NewLocale = function(_, app, _, isDefault)
                if not isDefault then return nil end
                locales[app] = setmetatable({}, {
                    __newindex = function(t, k, v)
                        rawset(t, k, v == true and k or v)
                    end,
                })
                return locales[app]
            end,
            GetLocale = function(_, app)
                return locales[app]
            end,
        },
        ["LibElvUIPlugin-1.0"] = {
            RegisterPlugin = function(_, name, callback)
                record("RegisterPlugin", name)
                client.optionsCallback = callback
            end,
        },
    }
    function LibStub(name)
        return assert(libs[name], "no library " .. name)
    end

    -- ElvUI: E with its modules, the profile defaults (P) the plugin adds to, the DataBars module.
    local E, P = {}, { databars = { petExperience = { enable = true, textFormat = "PERCENT", hideAtMaxLevel = true } } }
    E.myclass = opts.class or "HUNTER"
    E.Options = not opts.noOptions and { args = { databars = { args = { petExperience = { args = {} } } } } } or nil
    local DB = { StatusBars = {} }
    client.DB = DB

    function E:GetModule(name)
        if name == "DataBars" then return DB end
        return client.modules[name]
    end
    function E:NewModule(name)
        local module = { name = name }
        function module:GetName()
            return self.name
        end
        function module:RegisterEvent(event, handler)
            record("RegisterEvent", event)
            client.events[event] = { module = self, handler = handler or event }
        end
        ---As AceHook's SecureHook: the handler runs after the original, with its arguments.
        function module:SecureHook(object, method, handler)
            local original = object[method]
            object[method] = function(...)
                local results = { original(...) }
                self[handler](self, ...)
                return unpack(results)
            end
        end
        client.modules[name] = module
        return module
    end
    function E:RegisterModule(name)
        record("RegisterModule", name)
    end

    ---ElvUI's visibility rule for a data bar (DataBars.lua, SetVisibility), less what the tests
    ---do not need: shown when enabled and its ShouldHide says no.
    function DB:SetVisibility(bar)
        local show = bar.db.enable and not (bar.ShouldHide and bar:ShouldHide())
        bar:SetShown(show)
        bar.holder:SetShown(show)
    end
    ---ElvUI's PetExperienceBar_Update with the PERCENT text format.
    function DB:PetExperienceBar_Update()
        local bar = DB.StatusBars.PetExperience
        DB:SetVisibility(bar)
        if not bar:IsShown() then return end
        local cur, max = GetPetExperience()
        if max <= 0 then max = 1 end
        bar.text:SetText(bar.db.textFormat == "PERCENT" and ("%d%%"):format(cur / max * 100) or "")
    end
    function DB.PetExperienceBar_OnEnter()
        GameTooltip:ClearLines()
        GameTooltip:AddLine("Pet Experience")
        GameTooltip:Show()
    end
    function DB.PetExperienceBar_OnClick() end
    function DB:UpdateAll()
        record("UpdateAll")
    end

    ElvUI = { E, {}, {}, P, {} }

    for _, file in ipairs(TOC_FILES) do
        assert(loadfile(file))("ElvUI_PetXP", client.ns)
    end

    -- Login: ElvUI reads the profile (defaults included), makes the Pet Experience bar where it
    -- has one (a hunter, not on retail), then initialises the plugin's module.
    DB.db = { petExperience = copy(P.databars.petExperience) }
    if E.myclass == "HUNTER" and kind ~= "retail" then
        local holder = Region()
        holder:SetScript("OnEnter", DB.PetExperienceBar_OnEnter)
        holder:SetScript("OnMouseDown", DB.PetExperienceBar_OnClick)
        local bar = Region(holder)
        bar.text = Region(bar)
        bar.holder, bar.db = holder, DB.db.petExperience
        bar.ShouldHide = function()
            return not HasPetUI() or (bar.db.hideAtMaxLevel and UnitLevel("pet") >= 60)
        end
        DB.StatusBars.PetExperience = bar
        client.bar = bar
    end
    for _, module in pairs(client.modules) do
        module:Initialize()
    end
    if client.bar then DB:PetExperienceBar_Update() end

    ---Fires an event at the module that registered it, as AceEvent does.
    function client:Fire(event, ...)
        local entry = self.events[event]
        if not entry then return end
        if type(entry.handler) == "string" then
            entry.module[entry.handler](entry.module, event, ...)
        else
            entry.handler(event, ...)
        end
    end
    ---Loads ElvUI_Options: LibElvUIPlugin runs the plugin's callback.
    function client:LoadOptions()
        if self.optionsCallback then self.optionsCallback() end
    end
    ---The bar's text, without colour codes.
    function client:BarText()
        local text = self.bar.text:GetText()
        return text and (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    end

    return client
end
