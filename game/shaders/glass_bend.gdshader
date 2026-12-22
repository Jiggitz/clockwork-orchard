shader_type spatial;
render_mode cull_front, depth_draw_never, shadows_disabled;
// The far side of the dome, and all of it from indoors, bending the view behind it.
// Used in place of glass.gdshader when the glass is at its finest.
#define REFRACT
#include "dome_glass.gdshaderinc"
