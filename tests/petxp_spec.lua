-- What the plugin adds to ElvUI's Pet Experience bar, on each client.

local function cat(fields)
    local pet = { name = "Shadow", level = 10, xp = 50, max = 100 }
    for k, v in pairs(fields or {}) do
        pet[k] = v
    end
    return pet
end

describe("the bar's text", function()
    it("puts the pet's name, loyalty and level before ElvUI's own text on Classic Era", function()
        local client = NewClient({ pet = cat({ loyalty = "(Loyalty Level 2) Unruly" }) })
        assert.equal("Shadow, Unruly, 10: 50%", client:BarText())
    end)

    it("reads Burning Crusade's wording, the name in brackets", function()
        local client = NewClient({ client = "tbc", pet = cat({ loyalty = "Loyalty Level 4 (Dependable)" }) })
        assert.equal("Shadow, Dependable, 10: 50%", client:BarText())
    end)

    it("reads WoW: Forever's bare loyalty name", function()
        local client = NewClient({ client = "forever", pet = cat({ loyalty = "Faithful", points = 40 }) })
        assert.equal("Shadow, Faithful, 10: 50%", client:BarText())
    end)

    it("colours the loyalty name by its rank", function()
        local client = NewClient({ pet = cat({ loyalty = "(Loyalty Level 1) Rebellious" }) })
        local r, g, b = client.ns.Pet.LoyaltyColor(1)
        local colour = ("|cff%02x%02x%02x"):format(r * 255, g * 255, b * 255)
        assert.truthy(client.bar.text:GetText():find(colour .. "Rebellious|r", 1, true))
    end)

    it("leaves loyalty out where the client has none", function()
        local client = NewClient({ client = "forever", pet = cat({ loyalty = nil }) })
        assert.equal("Shadow, 10: 50%", client:BarText())
    end)

    it("is the pet info alone when ElvUI shows no text of its own", function()
        local client = NewClient({ pet = cat() })
        client.bar.db.textFormat = "NONE"
        client.DB:PetExperienceBar_Update()
        assert.equal("Shadow, 10", client:BarText())
    end)

    it("is ElvUI's own with the option off", function()
        local client = NewClient({ pet = cat({ loyalty = "(Loyalty Level 2) Unruly" }) })
        client.bar.db.petInfo = false
        client.DB:PetExperienceBar_Update()
        assert.equal("50%", client:BarText())
    end)

    it("leaves out what the client hides", function()
        local client =
            NewClient({ pet = cat({ loyalty = "(Loyalty Level 2) Unruly" }), secret = { name = true, loyalty = true } })
        assert.equal("Pet, 10: 50%", client:BarText())
    end)
end)

describe("the pet's loyalty", function()
    it("takes the rank from the training points when the text has no number", function()
        -- Training points total level * (rank - 1): a level 10 Faithful pet (rank 5) has 40.
        local client = NewClient({ client = "forever", pet = cat({ loyalty = "Faithful", points = 40 }) })
        assert.same({ 5, "Faithful" }, { client.ns.Pet.Loyalty() })
    end)

    it("takes the rank from the text where it has one", function()
        local client = NewClient({ pet = cat({ loyalty = "(Loyalty Level 3) Submissive", points = 7 }) })
        assert.same({ 3, "Submissive" }, { client.ns.Pet.Loyalty() })
    end)

    it("takes a bare number as the rank, without a name", function()
        local client = NewClient({ client = "forever", pet = cat({ loyalty = 6 }) })
        assert.same({ 6 }, { client.ns.Pet.Loyalty() })
    end)

    it("does not guess a rank from points that do not divide evenly", function()
        local client = NewClient({ client = "forever", pet = cat({ loyalty = "Faithful", points = 41 }) })
        assert.same({ nil, "Faithful" }, { client.ns.Pet.Loyalty() })
    end)

    it("is unknown with hidden values", function()
        local client = NewClient({
            client = "forever",
            pet = cat({ loyalty = "Faithful", points = 40 }),
            secret = { loyalty = true, points = true },
        })
        assert.same({}, { client.ns.Pet.Loyalty() })
    end)

    it("runs from the friendly to the exalted colour", function()
        local client = NewClient()
        local Pet = client.ns.Pet
        local function near(expected, ...)
            local got = { ... }
            for i = 1, 3 do
                assert.near(expected[i], got[i], 1e-9)
            end
        end
        near({ 0.30, 0.70, 0.25 }, Pet.LoyaltyColor(1))
        near({ 0.35, 0.30, 0.80 }, Pet.LoyaltyColor(6))
        near({ Pet.LoyaltyColor(6) }, Pet.LoyaltyColor(9))
    end)
end)

describe("hiding the bar", function()
    it("hides it while the pet is at the hunter's level", function()
        local client = NewClient({ pet = cat({ level = 20 }), playerLevel = 20 })
        assert.is_false(client.bar:IsShown())
    end)

    it("keeps it with the option off", function()
        local client = NewClient({ pet = cat({ level = 20 }), playerLevel = 20 })
        client.bar.db.hideAtPlayerLevel = false
        client.DB:PetExperienceBar_Update()
        assert.is_true(client.bar:IsShown())
    end)

    it("shows it again when the hunter levels", function()
        local client = NewClient({ pet = cat({ level = 20 }), playerLevel = 20 })
        client.playerLevel = 21
        client:Fire("UNIT_LEVEL", "player")
        assert.is_true(client.bar:IsShown())
    end)

    it("still follows ElvUI's own rule", function()
        local client = NewClient({ pet = false })
        assert.is_false(client.bar:IsShown())
    end)
end)

describe("updating the text", function()
    it("follows a rename, a loyalty rise and the pet's level", function()
        local client = NewClient({ pet = cat({ loyalty = "(Loyalty Level 2) Unruly" }) })
        client.pet.name, client.pet.loyalty, client.pet.level = "Claw", "(Loyalty Level 3) Submissive", 11
        client:Fire("UNIT_NAME_UPDATE", "pet")
        assert.equal("Claw, Submissive, 11: 50%", client:BarText())
        client.pet.loyalty = "(Loyalty Level 4) Dependable"
        client:Fire("UNIT_PET_TRAINING_POINTS", "player")
        assert.equal("Claw, Dependable, 11: 50%", client:BarText())
    end)

    it("ignores another unit's events", function()
        local client = NewClient({ pet = cat() })
        client.pet.name = "Claw"
        client:Fire("UNIT_NAME_UPDATE", "target")
        client:Fire("UNIT_LEVEL", "target")
        assert.equal("Shadow, 10: 50%", client:BarText())
    end)

    it("registers only the events the client knows", function()
        local client = NewClient({ client = "forever", invalidEvents = { "UNIT_PET_TRAINING_POINTS" } })
        local events = {}
        for _, call in ipairs(client:called("RegisterEvent")) do
            events[call[1]] = true
        end
        assert.same({ UNIT_LEVEL = true, UNIT_NAME_UPDATE = true }, events)
    end)
end)

describe("the tooltip", function()
    it("adds the pet's name, level and loyalty to ElvUI's", function()
        local client = NewClient({ pet = cat({ loyalty = "(Loyalty Level 2) Unruly" }) })
        client.bar.holder:Run("OnEnter")
        assert.equal("Pet Experience", client.tooltip[1])
        local text = table.concat(client.tooltip, "\n"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        assert.truthy(text:find("Shadow Level 10", 1, true))
        assert.truthy(text:find("Loyalty Unruly", 1, true))
        assert.equal(2, #client:called("TooltipShow"))
    end)

    it("adds no loyalty line without one", function()
        local client = NewClient({ client = "forever", pet = cat() })
        client.bar.holder:Run("OnEnter")
        assert.is_nil(table.concat(client.tooltip, "\n"):find("Loyalty", 1, true))
    end)

    it("adds nothing without a pet", function()
        local client = NewClient({ pet = false })
        client.bar.holder:Run("OnEnter")
        assert.same({ "Pet Experience" }, client.tooltip)
    end)
end)

describe("a click on the bar", function()
    it("opens the pet tab on the classic clients", function()
        local client = NewClient()
        client.bar.holder:Run("OnMouseDown", "LeftButton")
        assert.same({ { "PetPaperDollFrame" } }, client:called("ToggleCharacter"))
    end)

    it("opens the paper doll on its pet pane on WoW: Forever", function()
        local client = NewClient({ client = "forever" })
        client.bar.holder:Run("OnMouseDown", "LeftButton")
        assert.same({ { "PaperDollFrame", true } }, client:called("ToggleCharacter"))
        assert.same({ { 4 } }, client:called("SetSidebar"))
    end)

    it("closes the window when the pet pane is showing", function()
        local client = NewClient({ client = "forever" })
        CharacterFrame:Show()
        client.panes[4]:Show()
        client.bar.holder:Run("OnMouseDown", "LeftButton")
        assert.same({ { CharacterFrame } }, client:called("HideUIPanel"))
        assert.same({}, client:called("ToggleCharacter"))
    end)

    it("does nothing with another button, with the option off, or without a pet tab", function()
        local client = NewClient()
        client.bar.holder:Run("OnMouseDown", "RightButton")
        client.bar.db.clickOpensPet = false
        client.bar.holder:Run("OnMouseDown", "LeftButton")
        assert.same({}, client:called("ToggleCharacter"))

        client = NewClient({ client = "forever" })
        -- A spec's own globals stay in its environment; the addon reads _G.
        _G.PAPERDOLL_SIDEBARS = {}
        client.bar.holder:Run("OnMouseDown", "LeftButton")
        assert.same({}, client:called("ToggleCharacter"))
    end)
end)

describe("the options", function()
    it("are a page of their own in ElvUI's options, with three switches", function()
        local client = NewClient()
        client:LoadOptions()
        local page = ElvUI[1].Options.args.ElvUI_PetXP
        assert.equal("group", page.type)
        assert.is_nil(page.inline)
        assert.truthy(page.name:find("Pet XP", 1, true))
        assert.is_string(page.args.desc.name)
        for _, key in ipairs({ "petInfo", "hideAtPlayerLevel", "clickOpensPet" }) do
            assert.equal("toggle", page.args[key].type)
            assert.is_string(page.args[key].name)
        end
        assert.is_nil(ElvUI[1].Options.args.databars.args.petExperience.args.petXP, "no box on ElvUI's page too")
    end)

    it("set the bar's settings and update the bar", function()
        local client = NewClient({ pet = { name = "Shadow", level = 10, xp = 50, max = 100 } })
        client:LoadOptions()
        local page = ElvUI[1].Options.args.ElvUI_PetXP
        local info = { "ElvUI_PetXP", "petInfo" }
        assert.is_true(page.get(info))
        page.set(info, false)
        assert.is_false(client.bar.db.petInfo)
        assert.equal("50%", client:BarText())
        assert.equal(1, #client:called("UpdateAll"))
    end)

    it("are on by default", function()
        local client = NewClient()
        assert.is_true(client.bar.db.petInfo)
        assert.is_true(client.bar.db.hideAtPlayerLevel)
        assert.is_true(client.bar.db.clickOpensPet)
    end)
end)

describe("a client or class without the bar", function()
    it("loads and does nothing on retail", function()
        local client = NewClient({ client = "retail" })
        assert.is_nil(client.bar)
        assert.same({}, client:called("RegisterEvent"))
        assert.same({ { "ElvUI_PetXP" } }, client:called("RegisterPlugin"))
    end)

    it("loads and does nothing for another class", function()
        local client = NewClient({ class = "MAGE" })
        assert.is_nil(client.bar)
        assert.same({}, client:called("RegisterEvent"))
    end)
end)
