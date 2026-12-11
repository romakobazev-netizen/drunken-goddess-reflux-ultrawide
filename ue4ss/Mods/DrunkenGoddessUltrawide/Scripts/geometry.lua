local Geometry = {}

Geometry.defaultVideoAspect = 16 / 9

-- The image's canvas slot fills the viewport. Expanding one render axis
-- around its center cancels the slot's distortion and crops the excess.
function Geometry.coverScale(width, height, videoAspect)
    if width <= 0 or height <= 0 or videoAspect <= 0 then return end
    local relativeAspect = (width / height) / videoAspect
    return math.max(1, 1 / relativeAspect), math.max(1, relativeAspect)
end

-- A transparent animation can fit inside the viewport while the live
-- scene beneath it remains visible across the entire display.
function Geometry.containScale(width, height, sourceAspect)
    if width <= 0 or height <= 0 or sourceAspect <= 0 then return end
    local relativeAspect = (width / height) / sourceAspect
    return math.min(1, 1 / relativeAspect), math.min(1, relativeAspect)
end

function Geometry.skillFrameAxis(width, height)
    local x, y = Geometry.containScale(width, height, Geometry.defaultVideoAspect)
    local horizontal = x <= y
    local scale = horizontal and x or y
    local border = horizontal and 0.082 or 0.145
    local centerStart = horizontal and 0.20 or 0.22
    local targetStart = 0.5 + (centerStart - 0.5) * scale
    -- Keep the decorative border at the viewport edge and the center at the
    -- undistorted video scale. The space in between absorbs the extra span.
    return horizontal, { 0, border, centerStart, 1 - centerStart, 1 - border, 1 },
        { 0, border, targetStart, 1 - targetStart, 1 - border, 1 }
end

return Geometry
