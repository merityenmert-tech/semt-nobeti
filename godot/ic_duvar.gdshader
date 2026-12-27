shader_type spatial;
render_mode cull_disabled;
#include "res://kes.gdshaderinc"
uniform vec4 renk:source_color; uniform float isik;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	if(kesik(wp))discard;
	ALBEDO=renk.rgb*COLOR.rgb; EMISSION=ALBEDO*isik; ROUGHNESS=.9;
}
