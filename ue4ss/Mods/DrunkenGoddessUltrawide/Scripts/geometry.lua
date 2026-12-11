local Geometry = {}

Geometry.defaultVideoAspect = 16 / 9

-- The image's canvas slot fills the viewport. Expanding one render axis
-- around its center cancels the slot's distortion and crops the excess.
function Geometry.coverScale(width, height, videoAspect)
    if width <= 0 or height <= 0 or videoAspect <= 0 then return end
    local relativeAspect = (width / height) / videoAspect
    return math.max(1, 1 / relativeAspect), math.max(1, relativeAspect)
end

return Geometry
