local dir = debug.getinfo(1, 'S').source:sub(2):match('^(.*[\\/])')
local geometry = dofile(dir .. 'geometry.lua')
local skillFrame = dofile(dir .. 'skill_frame.lua')
local Ultrawide = {}

local objectTemplateFlags = 0x10 | 0x20 -- RF_ClassDefaultObject | RF_ArchetypeObject
local fillAlignment = 0
local scaleToFill = 5 -- EStretch.ScaleToFill
local clipToBoundsAlways = 3 -- EWidgetClipping.ClipToBoundsAlways
local collapsed, hidden = 1, 2 -- ESlateVisibility
local frameEdgeMargin = 0.078
local frameOpeningLeft = 0.0725
local maintainVerticalFov = 1

local canvasAnchors = { Minimum = { X = 0, Y = 0 }, Maximum = { X = 1, Y = 1 } }
local zeroOffsets = { Left = 0, Top = 0, Right = 0, Bottom = 0 }
local origin = { X = 0, Y = 0 }
local center = { X = 0.5, Y = 0.5 }
local bottomCenter = { X = 0.5, Y = 1 }
local rightCenter = { X = 1, Y = 0.5 }
local drinkAnimationEvent = '/Game/Bacchus/Art/UI/PlayerAnimation/WB_PlayerAnimation.WB_PlayerAnimation_C:ChobiSetTextureArray'
local rightAlignedClips = { T2DArray_Player_WaitCheer = true, T2DArray_Player_Cheer = true }

local layouts
local titleLayout
local roundControlLayouts = {}
local fillState = {}
local roundAnimationScales = {}
local drinkAnimationHookInstalled = false

local function valid(object)
    return object ~= nil and object:IsValid()
end

local function instance(object)
    return valid(object) and not object:HasAnyFlags(objectTemplateFlags)
end

local function name(object)
    return object:GetFName():ToString()
end

local function root(widget)
    local tree = widget.WidgetTree
    if valid(tree) and valid(tree.RootWidget) then return tree.RootWidget end
end

local function children(widget)
    local result = {}
    local panel = root(widget)
    if not valid(panel) then return result end
    for index = 0, panel:GetChildrenCount() - 1 do
        local child = panel:GetChildAt(index)
        if valid(child) then result[name(child)] = child end
    end
    return result
end

local function viewport(widget)
    if not valid(layouts) then
        layouts = StaticFindObject('/Script/UMG.Default__WidgetLayoutLibrary')
    end
    if not valid(layouts) then return end
    local size = layouts:GetViewportSize(widget)
    if size.X > 0 and size.Y > 0 then return size end
end

local function fillSlot(image)
    local slot = image.Slot
    if not valid(slot) then return end
    local slotClass = name(slot:GetClass())
    if slotClass == 'CanvasPanelSlot' then
        slot:SetAutoSize(false)
        slot:SetAnchors(canvasAnchors)
        slot:SetAlignment(origin)
        slot:SetOffsets(zeroOffsets)
    elseif slotClass == 'OverlaySlot' or slotClass == 'ScaleBoxSlot' or slotClass == 'SizeBoxSlot' then
        slot:SetHorizontalAlignment(fillAlignment)
        slot:SetVerticalAlignment(fillAlignment)
    end
end

local function sourceAspect(player)
    if valid(player) then
        local aspect = player:GetVideoTrackAspectRatio(-1, -1)
        if aspect and aspect > 0 then return aspect end
    end
    return geometry.defaultVideoAspect
end

local function cover(key, image, player, size)
    if not size or not valid(image) then return end
    local x, y = geometry.coverScale(size.X, size.Y, sourceAspect(player))
    if not x then return end
    local last = fillState[key]
    local id = image:GetFullName()
    if last and last.id == id and last.x == x and last.y == y then return end
    fillSlot(image)
    image:SetRenderTransformPivot(center)
    image:SetRenderScale({ X = x, Y = y })
    fillState[key] = { id = id, x = x, y = y }
end

local function updateCameras()
    for _, camera in ipairs(FindAllOf('BCS_GameplayCamerasPlayerCameraManager') or {}) do
        if instance(camera) then
            if camera.bEnableLetterbox then camera.bEnableLetterbox = false end
            if camera.bDefaultConstrainAspectRatio then camera.bDefaultConstrainAspectRatio = false end
        end
    end
    for _, node in ipairs(FindAllOf('FilmbackCameraNode') or {}) do
        if instance(node) then
            -- The round camera evaluates its filmback after the game camera manager.
            local constrain = node.ConstrainAspectRatio
            if constrain.Value == true then constrain.Value = false end
        end
    end
    for _, component in ipairs(FindAllOf('CameraComponent') or {}) do
        if instance(component) and component.bConstrainAspectRatio then
            component.bConstrainAspectRatio = false
            if component.bOverrideAspectRatioAxisConstraint then
                component.AspectRatioAxisConstraint = maintainVerticalFov
            end
        end
    end
end

local function updateDialogueMattes()
    for _, matte in ipairs(FindAllOf('WB_LetterBox_C') or {}) do
        if instance(matte) then
            local canvas = root(matte)
            if valid(canvas) and canvas:GetVisibility() ~= hidden then
                -- This canvas contains only Belt_Up and Belt_Down. Keep the
                -- parent alive so its scripted transitions can still finish.
                canvas:SetVisibility(hidden)
            end
        end
    end
end

local function updateBoot()
    for _, screen in ipairs(FindAllOf('WB_Boot_C') or {}) do
        if instance(screen) and screen:IsInViewport() then
            cover('opening', screen.AA_logo, screen.MediaPlayer, viewport(screen))
            if valid(screen.Black) then
                local id = screen.Black:GetFullName()
                if fillState.bootFade ~= id then
                    fillSlot(screen.Black)
                    fillState.bootFade = id
                end
            end
        end
    end
end

local titleEdgeWidgets = {
    VerticalBox_1 = 1,
    Box_StreamGuide = 1,
    Version = 1,
    Button_DeleteSaveGame = -1,
    ['©Alliance Arts Inc.'] = -1,
}

local function keepTitleControlsInsideFrame(widgets, size, dpi)
    if not dpi or dpi <= 0 then return end
    local inset = math.max(0, size.X - size.Y * geometry.defaultVideoAspect) * frameEdgeMargin / dpi
    if titleLayout.inset == inset then return end
    titleLayout.inset = inset
    for widgetName, side in pairs(titleEdgeWidgets) do
        local widget = widgets[widgetName]
        if valid(widget) then
            local slot = widget.Slot
            local position = slot:GetPosition()
            local original = titleLayout.original[widgetName]
            if original == nil then
                original = position.X
                titleLayout.original[widgetName] = original
            end
            slot:SetPosition({ X = original + side * inset, Y = position.Y })
        end
    end
end

local function updateTitle()
    for _, title in ipairs(FindAllOf('WB_Title_C') or {}) do
        if instance(title) and title:IsInViewport() then
            local size = viewport(title)
            if size then
                local widgets = children(title)
                local id = title:GetFullName()
                if not titleLayout or titleLayout.id ~= id then
                    titleLayout = { id = id, original = {} }
                    local framed = widgets.WB_Common_Frame
                    local movie = widgets.Movie
                    if valid(framed) and valid(movie) then
                        -- Keep the decorative frame over the movie and below interactive UI.
                        movie.Slot:SetZOrder(-2)
                        framed.Slot:SetZOrder(-1)
                    end
                end
                cover('title', widgets.Movie, title.MediaPlayer, size)
                keepTitleControlsInsideFrame(widgets, size, layouts:GetViewportScale(title))
            end
        end
    end
end

local function fillFrameSlot(widget)
    local slot = widget.Slot
    if not valid(slot) then return end
    local kind = name(slot:GetClass())
    if kind == 'CanvasPanelSlot' then
        local anchors = slot:GetAnchors()
        local offsets = slot:GetOffsets()
        if anchors.Minimum.X ~= 0 or anchors.Minimum.Y ~= 0
            or anchors.Maximum.X ~= 1 or anchors.Maximum.Y ~= 1
            or offsets.Left ~= 0 or offsets.Top ~= 0 or offsets.Right ~= 0 or offsets.Bottom ~= 0
            or slot:GetAutoSize() then
            fillSlot(widget)
        end
    elseif kind == 'OverlaySlot' or kind == 'ScaleBoxSlot' or kind == 'SizeBoxSlot' then
        if slot.HorizontalAlignment ~= fillAlignment or slot.VerticalAlignment ~= fillAlignment then
            fillSlot(widget)
        end
    end
end

local function updateCommonFrames()
    for _, frame in ipairs(FindAllOf('WB_Common_Frame_C') or {}) do
        if instance(frame) then
            local image = children(frame).Frame
            if valid(image) then
                -- The pause menu can constrain the whole decoration in an
                -- overlay slot. Other screens constrain only the brush inside it.
                fillFrameSlot(frame)
                fillFrameSlot(image)
            end
        end
    end
end

local function roundFrameSize(screen, frame)
    if not valid(frame) or not screen:IsInViewport() or not screen:IsVisible() then return end
    local visibility = frame:GetVisibility()
    if visibility == collapsed or visibility == hidden or frame:GetRenderOpacity() <= 0 then return end
    local size = viewport(screen)
    local dpi = size and layouts:GetViewportScale(screen)
    if dpi and dpi > 0 then return size, dpi end
end

local function moveRoundFrameControl(widget, shift, previous)
    if not valid(widget) then return end
    local slot = widget.Slot
    if not valid(slot) or name(slot:GetClass()) ~= 'CanvasPanelSlot' then return end
    local position = slot:GetPosition()
    local originalX = position.X
    if previous and math.abs(position.X - previous.appliedX) < 0.01 then
        originalX = previous.originalX
    end
    local x = originalX + shift
    if math.abs(position.X - x) >= 0.01 then
        slot:SetPosition({ X = x, Y = position.Y })
    end
    if shift ~= 0 then return { originalX = originalX, appliedX = x } end
end

local function updateRoundFrameControls()
    local currentLayouts = {}
    for _, className in ipairs({ 'WB_MainGame_BeforeStart_V2_C', 'WB_MainGame_BeforeStart_C' }) do
        for _, screen in ipairs(FindAllOf(className) or {}) do
            if instance(screen) then
                local id = screen:GetFullName()
                local previous = roundControlLayouts[id]
                if screen:IsInViewport() or previous then
                    local widgets = children(screen)
                    local size, dpi = roundFrameSize(screen, widgets.WB_Common_Frame)
                    local statusShift, menuShift = 0, 0
                    if size then
                        statusShift = -size.X * frameEdgeMargin / dpi
                        -- Follow the left edge of the artwork's opening, keeping
                        -- the original 16:9 gap around the whole menu button.
                        menuShift = (size.X - size.Y * geometry.defaultVideoAspect) * frameOpeningLeft / dpi
                    end
                    local status = moveRoundFrameControl(widgets.StatusCheckButton, statusShift, previous and previous.status)
                    local menu = moveRoundFrameControl(widgets.GameMenuOpenButton, menuShift, previous and previous.menu)
                    if status or menu then currentLayouts[id] = { status = status, menu = menu } end
                end
            end
        end
    end
    roundControlLayouts = currentLayouts
end

local function pinToEdge(widget, edge)
    if not valid(widget) then return end
    local slot = widget.Slot
    local anchors = slot:GetAnchors()
    if anchors.Minimum.X == anchors.Maximum.X then return end
    local offsets, alignment = slot:GetOffsets(), slot:GetAlignment()
    local designWidth = 1920
    local width = designWidth - offsets.Left - offsets.Right
    slot:SetAnchors({ Minimum = { X = edge, Y = anchors.Minimum.Y },
                      Maximum = { X = edge, Y = anchors.Maximum.Y } })
    slot:SetOffsets({ Left = offsets.Left - edge * designWidth + width * alignment.X,
                      Top = offsets.Top, Right = width, Bottom = offsets.Bottom })
end

local function updateRoundChoices()
    for _, choice in ipairs(FindAllOf('WB_Choise_C') or {}) do
        if instance(choice) and choice:IsInViewport() then
            local widgets = children(choice)
            -- The original stretched anchors widen the right button until it
            -- covers the central bonus, and stretch the hands horizontally.
            pinToEdge(widgets.Root_Hand_Right, 1)
            pinToEdge(widgets.Hand_R, 1)
            pinToEdge(widgets.Hand_L, 0)
        end
    end
end

local function drinkPivot(texture, verticalScale)
    if not valid(texture) then return center end
    local clip = name(texture)
    if rightAlignedClips[clip] then return rightCenter end
    -- Narrow viewports shrink the clip vertically. Keep the sip at the
    -- bottom so its cropped hand and glass still enter from off-screen.
    if clip == 'T2DArray_Player_Drink' and verticalScale < 1 then return bottomCenter end
    return center
end

local function fitRoundAnimation(animation, texture)
    local image = animation.Image
    if not valid(image) then return end
    local size = viewport(animation)
    if not size then return end
    local x, y = geometry.containScale(size.X, size.Y, geometry.defaultVideoAspect)
    local pivot = drinkPivot(texture, y)
    local id = image:GetFullName()
    local previous = roundAnimationScales[id]
    if not previous or previous.X ~= x or previous.Y ~= y or previous.pivot ~= pivot then
        image:SetRenderTransformPivot(pivot)
        image:SetRenderScale({ X = x, Y = y })
        previous = { X = x, Y = y, pivot = pivot }
    end
    return id, previous
end

local function installDrinkAnimationHook()
    if drinkAnimationHookInstalled or not valid(StaticFindObject(drinkAnimationEvent)) then return end
    RegisterHook(drinkAnimationEvent, function(context, texture)
        local animation = context:get()
        if instance(animation) and (animation:IsInViewport() or not valid(animation.Slot)) then
            -- The event supplies the new clip before the first frame is painted.
            -- Use its argument because the widget may still hold the previous clip.
            local id, layout = fitRoundAnimation(animation, texture:get())
            if id then roundAnimationScales[id] = layout end
        end
    end)
    drinkAnimationHookInstalled = true
end

local function updateRoundAnimations()
    installDrinkAnimationHook()
    skillFrame.prune()
    local currentScales = {}
    for _, className in ipairs({ 'WB_MainGame_RunSkill_C', 'WB_PlayerAnimation_C' }) do
        for _, animation in ipairs(FindAllOf(className) or {}) do
            -- Embedded hand widgets have their own sized slots. Only the
            -- standalone skill and drink overlays fill the entire viewport.
            if instance(animation) and animation:IsInViewport() then
                local size = className == 'WB_MainGame_RunSkill_C' and viewport(animation)
                if not size or not skillFrame.fit(animation, size) then
                    local texture = className == 'WB_PlayerAnimation_C' and animation.Texture2DArray or nil
                    local id, layout = fitRoundAnimation(animation, texture)
                    if id then currentScales[id] = layout end
                end
            end
        end
    end
    roundAnimationScales = currentScales
end

local function updateFullscreenMovies()
    for _, movie in ipairs(FindAllOf('BCS_FullscreenMovieWidget') or {}) do
        if instance(movie) then
            local scale = children(movie).MovieScale
            if valid(scale) and scale.Stretch ~= scaleToFill then
                -- Leave the native MovieFrame's source dimensions in place.
                -- ScaleBox applies the same scale on both axes to that frame.
                scale:SetStretch(scaleToFill)
                root(movie):SetClipping(clipToBoundsAlways)
            end
        end
    end
end

function Ultrawide.update()
    updateCameras()
    updateDialogueMattes()
    updateBoot()
    updateTitle()
    updateCommonFrames()
    updateRoundFrameControls()
    updateRoundChoices()
    updateRoundAnimations()
    updateFullscreenMovies()
end

return Ultrawide
