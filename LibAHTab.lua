local lib = LibStub:NewLibrary("LibAHTab-1-0", 6)

if not lib or lib.internalState then return end

local MIN_TAB_WIDTH = 70
local TAB_PADDING = 20
local OFFSET_X = 3
if WOW_PROJECT_ID ~= WOW_PROJECT_MAINLINE and WOW_PROJECT_ID ~= WOW_PROJECT_CAMELOT then
  OFFSET_X = -14
end

local tabIDErrorMessage = "tabID should be a string"

-- Hide/show the Blizzard display frames directly instead of writing
-- AuctionHouseFrame.displayMode (via SetDisplayMode or assignment). Any write
-- from addon code taints that field, and ContainerFrameItemButton_OnClick reads
-- it (AuctionHouseFrame:IsListingAuctions()) before calling UseContainerItem,
-- so a bag right-click on an item that can't be auctioned gets
-- ADDON_ACTION_FORBIDDEN while the AH is open.
local function SetBlizzardDisplayShown(shown)
  if shown then
    local displayMode = AuctionHouseFrame:GetDisplayMode()
    for _, subFrame in ipairs(displayMode or {}) do
      AuctionHouseFrame[subFrame]:Show()
    end
    PanelTemplates_UpdateTabs(AuctionHouseFrame)
    AuctionHouseFrame:UpdateTitle()
  else
    for _, mode in pairs(AuctionHouseFrameDisplayMode) do
      for _, subFrame in ipairs(mode) do
        AuctionHouseFrame[subFrame]:Hide()
      end
    end
    for _, dialogName in ipairs(AuctionHouseFrameDialogs) do
      AuctionHouseFrame[dialogName]:Hide()
    end
    for _, popup in ipairs(AuctionHouseFramePopups) do
      StaticPopup_Hide(popup)
    end
  end
end

function lib:DoesIDExist(tabID)
  assert(type(tabID) == "string", tabIDErrorMessage)
  return lib.internalState and lib.internalState.usedIDs[tabID] ~= nil
end

function lib:CreateTab(tabID, attachedFrame, displayText, tabHeader)
  assert(AuctionHouseFrame, "Wait for the AH to open before creating your tab")
  assert(type(tabID) == "string", tabIDErrorMessage)
  assert(type(attachedFrame) == "table" and attachedFrame.IsObjectType and attachedFrame:IsObjectType("Frame"), "attachedFrame should be a frame")
  assert(type(displayText) == "string", "displayText should be a string")
  assert(tabHeader == nil or type(tabHeader) == "string", "tabHeader should be a string")

  if not lib.internalState then
    lib.internalState = {
      Tabs = {},
      usedIDs = {},
      selectedTab = nil,
    }
    lib.internalState.rootFrame = CreateFrame("Frame", nil, AuctionHouseFrame)
    lib.internalState.rootFrame:SetSize(10, 10)
    lib.internalState.rootFrame:SetPoint("TOPLEFT", AuctionHouseFrame.Tabs[#AuctionHouseFrame.Tabs], "TOPRIGHT")

    hooksecurefunc(AuctionHouseFrame, "SetDisplayMode", function(self, mode)
      if mode ~= nil and #mode > 0 then
        for _, tab in ipairs(lib.internalState.Tabs) do
          tab.frameRef:Hide()
          PanelTemplates_DeselectTab(tab)
        end
        if lib.internalState.selectedTab then
          lib.internalState.selectedTab = nil
          -- SetDisplayMode returns early when the mode didn't change, leaving
          -- the Blizzard frames hidden by SetSelected
          SetBlizzardDisplayShown(true)
        end
      end
    end)
  end

  if lib:DoesIDExist(tabID) then
    error("The tab id already exists")
  end

  local newTab = CreateFrame("Button", "LibAHFrame-1.0-" .. tabID, lib.internalState.rootFrame, "AuctionHouseFrameDisplayModeTabTemplate")
  table.insert(lib.internalState.Tabs, newTab)

  newTab:SetText(displayText)

  lib.internalState.usedIDs[tabID] = newTab

  PanelTemplates_TabResize(newTab, TAB_PADDING, nil, MIN_TAB_WIDTH)

  if #lib.internalState.Tabs > 1 then
    newTab:SetPoint("TOPLEFT", lib.internalState.Tabs[#lib.internalState.Tabs - 1], "TOPRIGHT", OFFSET_X, 0)
  else
    newTab:SetPoint("TOPLEFT", lib.internalState.rootFrame, "TOPLEFT", OFFSET_X, 0)
  end
  newTab:SetHitRectInsets((math.abs(OFFSET_X) - 3) / 2, (math.abs(OFFSET_X) - 3) / 2, 0, 0)

  PanelTemplates_DeselectTab(newTab)

  newTab.frameRef = attachedFrame
  newTab.tabHeader = tabHeader or displayText

  attachedFrame:Hide()

  newTab:SetScript("OnClick", function()
    lib:SetSelected(tabID)
  end)
end

function lib:GetButton(tabID)
  assert(type(tabID) == "string", tabIDErrorMessage)
  return lib.internalState.usedIDs[tabID]
end

function lib:SetSelected(tabID)
  assert(type(tabID) == "string", tabIDErrorMessage)
  if lib.internalState == nil or not lib:DoesIDExist(tabID) then
    error("Tab doesn't exist")
  end

  SetBlizzardDisplayShown(false)
  lib.internalState.selectedTab = tabID

  for _, tab in ipairs(lib.internalState.Tabs) do
    tab.frameRef:Hide()
    PanelTemplates_DeselectTab(tab)
  end

  for _, tab in ipairs(AuctionHouseFrame.Tabs) do
    PanelTemplates_DeselectTab(tab)
  end

  local selectedTab = lib:GetButton(tabID)
  PanelTemplates_SelectTab(selectedTab)

  AuctionHouseFrame:SetTitle(selectedTab.tabHeader)
  selectedTab.frameRef:Show()
end
