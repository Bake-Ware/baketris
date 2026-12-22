// The Compatibility renderer (the browser's) shows a colour as it is written: only those marked source_color
// come out right, and a colour worked out in linear numbers, as nearly all of these are, too dark and too
// strong. So the last thing a shader does is SHOWN...: to what the screen wants there, nothing elsewhere.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 shown(vec3 c) { return mix(c * 12.92, 1.055 * pow(max(c, vec3(0.0001)), vec3(0.41667)) - 0.055, step(vec3(0.0031308), c)); }
const float LIT = 0.84;               // (and its lights add up brighter)
#else
vec3 shown(vec3 c) { return c; }
const float LIT = 1.0;
#endif
