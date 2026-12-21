extends RefCounted
## The projection of the 2.5D room, in one place.
##
## Oblique 3/4 view, the way top-down pixel rooms are drawn (Sephiria, Zelda): anything
## vertical faces the camera at HEIGHT screen pixels per centimeter, and the floor is
## squeezed to FLOOR screen pixels per centimeter of depth (1 = seen from straight above,
## lower = a lower, more frontal camera and a deeper room). Geometry is modelled in plain
## meters ("room space": x right, y up, z toward the viewer) and drawn through SHEAR; the
## camera looks straight down, so render-space y is also depth.
##
## Gameplay never changes: a floor point at world pixel (x, y) always lands on screen
## pixel (x, y), so aiming with the mouse stays exact.

const S := 0.01
const FLOOR := 1.0
const HEIGHT := 1.0
## Room meters of depth per screen meter of floor.
const DEPTH := 1.0 / FLOOR
const SHEAR := Basis(Vector3(1, 0, 0), Vector3(0, 1, -HEIGHT), Vector3(0, 0, FLOOR))
## Default framing (override for look-dev with the FB_VIEW environment variable,
## "zoom,follow"). ZOOM is screen pixels per world pixel; FOLLOW 0 keeps the camera on the
## fight floor, 1 centers it between the student and the teacher.
const ZOOM := 1.0
const FOLLOW := 0.5
## One render texel is one sprite pixel (sprites are drawn at 3x), whatever the zoom; the
## finished image is upscaled with sharp-bilinear filtering.
const TEXEL_WORLD := 3.0
const VIEW_CENTER := Vector2(960.0, 540.0)
## World area the floor and hazard layers cover: enough for the widest framing.
const VIEW_WORLD := Vector2(2880.0, 1620.0)
## Where the camera may look: the room inside its walls.
const ROOM_VIEW := Rect2(-430.0, -230.0, 2780.0, 1580.0)
