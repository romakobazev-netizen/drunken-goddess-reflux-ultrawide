local dir = debug.getinfo(1, 'S').source:sub(2):match('^(.*[\\/])')
local geometry = dofile(dir .. 'geometry.lua')
local SkillFrame = {}
local layouts = {}
local zeroOffsets = { Left = 0, Top = 0, Right = 0, Bottom = 0 }
local framedSources = {
    T_PLAYER_BELL_A = true, T_PLAYER_COINTOSS_A_01 = true, T_PLAYER_DOPING_A = true,
    T_PLAYER_HAMMER_A = true, T_PLAYER_ICEPICK_A = true, T_PLAYER_LIGHTER_A = true,
    T_PLAYER_PRAY_A = true, T_PLAYER_PRAY_SOUL_A = true, T_PLAYER_PUKEYKISS_A = true,
    T_PLAYER_RESETSHOT_A = true, T_PLAYER_TWOHAND_A = true,
}

local function valid(object)
    return object ~= nil and object:IsValid()
end

local function setAxisAnchors(slot, horizontal, first, last)
    local minimum, maximum
    if horizontal then
        minimum, maximum = { X = first, Y = 0 }, { X = last, Y = 1 }
    else
        minimum, maximum = { X = 0, Y = first }, { X = 1, Y = last }
    end
    slot:SetAnchors({ Minimum = minimum, Maximum = maximum })
    slot:SetOffsets(zeroOffsets)
end

local function createLayout(movie, image)
    local parent = image:GetParent()
    if not valid(parent) or parent:GetClass():GetFName():ToString() ~= 'Overlay' then return end
    local index = parent:GetChildIndex(image)
    local tree = movie.WidgetTree
    local canvasClass = StaticFindObject('/Script/UMG.CanvasPanel')
    local imageClass = StaticFindObject('/Script/UMG.Image')
    if index < 0 or not valid(tree) or not valid(canvasClass) or not valid(imageClass) then return end

    local canvas = StaticConstructObject(canvasClass, tree)
    if not valid(canvas) then return end
    local strips = {}
    for i = 1, 5 do
        local pane = StaticConstructObject(canvasClass, tree)
        local video = StaticConstructObject(imageClass, tree)
        if not valid(pane) or not valid(video) then return end
        pane:SetClipping(3) -- EWidgetClipping.ClipToBoundsAlways
        strips[i] = { slot = canvas:AddChildToCanvas(pane), videoSlot = pane:AddChildToCanvas(video), video = video }
    end
    canvas:SetVisibility(3) -- ESlateVisibility.HitTestInvisible
    -- Retain the original UImage for the game's video bindings. The replacement
    -- occupies its native slot, underneath the dialogue and skip controls.
    if not parent:ReplaceOverlayChildAt(index, canvas) then return end
    return { canvas = canvas, strips = strips }
end

function SkillFrame.fit(movie, size)
    local image = movie.Image
    if not valid(image) then return end
    local id = movie:GetFullName()
    local layout = layouts[id]
    if not layout then
        local source = movie['Media Source']
        if not valid(source) or not framedSources[source:GetFName():ToString():gsub('_$', '')] then return end
        if size.X * 9 == size.Y * 16 then return end
    end
    local material = image.Brush.ResourceObject
    if not valid(material) or not material:GetFullName():find('MID_BaseM_ChromaKeySimple', 1, true) then return end
    if not layout then
        layout = createLayout(movie, image)
        if not layout then return end
        layouts[id] = layout
    end
    if layout.material ~= material:GetFullName() then
        for _, strip in ipairs(layout.strips) do strip.video:SetBrushFromMaterial(material) end
        layout.material = material:GetFullName()
    end
    local visibility = image:GetVisibility()
    layout.canvas:SetVisibility((visibility == 1 or visibility == 2) and visibility or 3)
    layout.canvas:SetRenderOpacity(image:GetRenderOpacity())
    if layout.width == size.X and layout.height == size.Y then return true end

    local horizontal, source, target = geometry.skillFrameAxis(size.X, size.Y)
    for i, strip in ipairs(layout.strips) do
        local span = source[i + 1] - source[i]
        setAxisAnchors(strip.slot, horizontal, target[i], target[i + 1])
        setAxisAnchors(strip.videoSlot, horizontal, -source[i] / span, (1 - source[i]) / span)
    end
    layout.width, layout.height = size.X, size.Y
    return true
end

function SkillFrame.prune()
    for id, layout in pairs(layouts) do
        if not valid(layout.canvas) then layouts[id] = nil end
    end
end

return SkillFrame
