local addonName, ns = ...
local DarkUI = {}
ns:RegisterModule("DarkUI", DarkUI)

local FLAT_TEX = "Interface\\Buttons\\WHITE8X8"

local DARK_TARGETS = {
    "PlayerFrame", "TargetFrame", "FocusFrame", "MinimapCluster",
    "MainMenuBar", "MultiBarBottomLeft", "MultiBarBottomRight",
    "MultiBarRight", "MultiBarLeft", "CharacterFrame", "GameMenuFrame",
    "MerchantFrame", "GossipFrame", "QuestFrame", "MailFrame",
}

local function GetDarkColor()
    local db = ns:GetDB().darkUI
    if db.blackoutMode then
        return 0.08, 0.08, 0.09
    end
    return db.color.r, db.color.g, db.color.b
end

local function DarkenFrame(frame)
    if not frame or not frame.GetRegions then return end
    local r, g, b = GetDarkColor()
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:GetObjectType() == "Texture" then
            local name = region:GetName() or ""
            if string.find(name, "Border") or string.find(name, "Background") or string.find(name, "Trim") or string.find(name, "Texture") then
                region:SetVertexColor(r, g, b, 1)
            end
        end
    end
    if frame.NineSlice then
        for _, region in ipairs({ frame.NineSlice:GetRegions() }) do
            if region.SetVertexColor then
                region:SetVertexColor(r, g, b, 1)
            end
        end
    end
end

function DarkUI:ApplyFlatBars()
    local db = ns:GetDB().darkUI
    if not db.enabled or not db.flatBars then return end
    local bars = {
        PlayerFrameHealthBar, PlayerFrameManaBar,
        TargetFrameHealthBar, TargetFrameManaBar,
        FocusFrameHealthBar, FocusFrameManaBar,
        PlayerCastingBarFrame, TargetFrameSpellBar,
    }
    for _, bar in ipairs(bars) do
        if bar and bar.SetStatusBarTexture then
            bar:SetStatusBarTexture(FLAT_TEX)
        end
    end
end

function DarkUI:ApplyClassPortraits()
    if self.portraitHooked then return end
    self.portraitHooked = true

    if UnitFramePortrait_Update then
        hooksecurefunc("UnitFramePortrait_Update", function(self)
            local db = ns:GetDB().darkUI
            if not db.enabled or not db.classPortraits then return end
            if self.portrait and self.unit and UnitIsPlayer(self.unit) then
                local _, class = UnitClass(self.unit)
                local coords = class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
                if coords then
                    self.portrait:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
                    self.portrait:SetTexCoord(unpack(coords))
                end
            elseif self.portrait then
                self.portrait:SetTexCoord(0, 1, 0, 1)
            end
        end)
    end
end

function DarkUI:ApplyActionBarText()
    local db = ns:GetDB().darkUI
    local prefixes = {
        "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
        "MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button",
    }
    for _, prefix in ipairs(prefixes) do
        for i = 1, 12 do
            local btn = _G[prefix .. i]
            if btn then
                if btn.HotKey then
                    btn.HotKey:SetAlpha((db.enabled and db.hideHotkeys) and 0 or 1)
                end
                if btn.Name then
                    btn.Name:SetAlpha((db.enabled and db.hideMacroText) and 0 or 1)
                end
            end
        end
    end
end

function DarkUI:ApplyAll()
    local db = ns:GetDB().darkUI
    if not db or not db.enabled then return end

    for _, name in ipairs(DARK_TARGETS) do
        if _G[name] then
            DarkenFrame(_G[name])
        end
    end

    self:ApplyFlatBars()
    self:ApplyClassPortraits()
    self:ApplyActionBarText()
end

function DarkUI:OnEnable()
    self:ApplyAll()
end

ns:RegisterEvent("ADDON_LOADED", function()
    local db = ns:GetDB()
    if db and db.darkUI and db.darkUI.enabled then
        DarkUI:ApplyAll()
    end
end)