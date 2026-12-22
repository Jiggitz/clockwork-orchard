shader_type spatial;
render_mode cull_back, depth_draw_never, shadows_disabled;
// The near side of the dome seen from outside. Drawn after the far side.
#include "dome_glass.gdshaderinc"
