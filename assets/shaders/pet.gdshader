shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
uniform bool simple = false;
uniform bool pane = false;
varying vec3 local;
void vertex() { local=VERTEX; }

void fragment() {
	float rim=1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0);
	float glint=rim*rim*rim;
	float drops=0.0;
	if (!simple && !pane) {
		vec2 cells=UV*vec2(34.0,27.0);
		float hash=fract(sin(dot(floor(cells),vec2(12.73,78.37)))*4371.9);
		vec2 p=fract(cells)-vec2(.24+.46*hash,.46);
		float d=length(p*vec2(1.0,.73));
		drops=step(.73,hash)*(1.0-smoothstep(.04,.115,d));
	}
	float edge=0.0;
	if (pane) {
		vec2 border=vec2(.58,.22)-abs(local.xy);
		edge=1.0-smoothstep(.001,.006,min(border.x,border.y));
	}
	ALBEDO=vec3(.57,.74,.78);
	ROUGHNESS=simple ? .32 : .17;
	SPECULAR=.54;
	EMISSION=vec3(.35,.52,.56)*(glint+.53*drops+.3*edge);
	ALPHA=pane ? .026+.18*glint+.38*edge : .061+.49*glint+.30*drops;
}
