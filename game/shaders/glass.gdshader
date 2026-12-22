shader_type spatial;
render_mode cull_front, depth_draw_never, shadows_disabled;
// The far side of the dome, and all of it from indoors. Drawn before glass_near.
#include "dome_glass.gdshaderinc"
