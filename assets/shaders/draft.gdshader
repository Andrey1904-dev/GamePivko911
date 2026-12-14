shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform vec3 tint : source_color = vec3(.87,.41,.035);
uniform bool foam = false;
uniform bool simple = false;
uniform float height_m = 0.1;
uniform float slope_limit = 0.0;
varying float up;
varying float relative;
void vertex() {
	// Top ring follows world up at small tilts. The slope is bounded by the
	// available column and headroom so the meniscus stays inside the PET.
	float xz=dot(vec2(MODEL_MATRIX[0].y,MODEL_MATRIX[2].y),VERTEX.xz);
	float shift=clamp(-xz/max(.3,MODEL_MATRIX[1].y/height_m),-slope_limit,slope_limit);
	relative=VERTEX.y+.5;
	up=NORMAL.y;
	VERTEX.y+=shift*(foam ? 1.0 : relative)/height_m;
}
void fragment(){
	float edge=1.0-max(0.0,dot(NORMAL,VIEW));
	float micro=0.;
	if(!simple){
		vec2 cells=vec2(UV.x*56.,UV.y*height_m*270.+(foam ? 0. : TIME*1.1));
		float seed=fract(sin(dot(floor(cells),vec2(3.13,75.6)))*5541.2);
		micro=(1.-smoothstep(.025,.16,length(fract(cells)-vec2(.32+.28*seed,.45))))*step(foam ? .28 : .95,seed);
	}
	vec3 beer=tint*(.48+.65*relative+edge*.24);
	ALBEDO=foam ? vec3(.95,.816,.55)*(1.0-.14*micro) : beer+vec3(.2,.095,.006)*micro;
	ROUGHNESS=foam ? .57 : .27;
	SPECULAR=foam ? .18 : .46;
	EMISSION=foam ? vec3(.016,.01,.004) : tint*(.18+.32*relative+.16*max(up,0.));
}
