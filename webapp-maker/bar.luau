--!nonstrict
-- Webapp Maker bar widget: a single button that toggles the maker panel.
-- The panel is attached to the clicked widget, so no compositor keybind or
-- CLI command is needed to reach it.

local PANEL_ID = "illozz/webapp-maker:panel"

local function render()
    barWidget.setGlyph("world-plus")
    barWidget.setTooltip(noctalia.tr("bar_tooltip"))
end

function onClick()
    noctalia.togglePanel(PANEL_ID)
end

render()
