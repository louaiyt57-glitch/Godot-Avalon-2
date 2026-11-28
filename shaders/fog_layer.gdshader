shader_type spatial;
// Fake volumetric fog: a stack of flat quads sampling one packed texture
// (R = radial falloff, G = grain, B = banding) instead of a volumetric pass.
// Precision is mediump on purpose: this is full-screen-ish transparent geometry
// and half precision is enough for fog.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D packed : source_color, filter_linear, repeat_enable;
uniform vec4 tint : source_color = vec4(0.32, 0.36, 0.5, 1.0);
uniform float density : hint_range(0.0, 1.0) = 0.22;
uniform float drift_speed = 0.015;
uniform float grain_strength : hint_range(0.0, 1.0) = 0.45;

varying mediump vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	mediump vec2 uv = v_uv + vec2(TIME * drift_speed, TIME * drift_speed * 0.35);
	mediump float falloff = texture(packed, uv).r;
	mediump float grain = texture(packed, uv * 3.0).g;
	mediump float band = texture(packed, uv * vec2(1.0, 0.35)).b;
	mediump float a = falloff * density * (1.0 - grain_strength + grain_strength * grain) * (0.7 + 0.3 * band);
	ALBEDO = tint.rgb;
	ALPHA = clamp(a, 0.0, 0.55);
}
