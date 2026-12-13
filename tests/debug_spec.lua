-- The log for _DebugLog (Debug.lua), on a stand-in for that addon's DLAPI.

describe("the debug log", function()
    local lines
    before_each(function()
        lines = {}
        _G.DLAPI = {
            DebugLog = function(tab, format, ...)
                lines[#lines + 1] = tab .. ": " .. format:format(...)
            end,
        }
    end)
    after_each(function()
        _G.DLAPI = nil
    end)

    it("says whether ElvUI has the bar", function()
        NewClient()
        assert.are.equal("ElvUI_PetXP: start~Pet Experience bar", lines[1])
        lines = {}
        NewClient({ class = "MAGE" })
        assert.are.same({ "ElvUI_PetXP: WARN~start~not in ElvUI here: Pet Experience bar" }, lines)
    end)

    it("says when the client has no pet page to open", function()
        local client = NewClient({ client = "retail" })
        _G.PAPERDOLL_SIDEBARS = nil
        _G.PetPaperDollFrame = nil
        client.ns.OpenPetPage(nil, "LeftButton")
        assert.are.equal("ElvUI_PetXP: WARN~click~not on this client: pet page", lines[#lines])
    end)

    it("keeps a | from colouring the line, a ~ from ending a flag, and a % as it is", function()
        local log = NewClient().ns.Log
        lines = {}
        log("skin", "a | b ~8 100%")
        assert.are.same({ "ElvUI_PetXP: skin~a || b ≈8 100%" }, lines)
    end)
end)
