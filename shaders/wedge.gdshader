shader_type spatial;
render_mode cull_disabled;

uniform vec4 base_color : source_color = vec4(0.8, 0.1, 0.1, 1.0);
uniform float hover_amount : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D albedo_texture : hint_default_white;

void fragment() {
	vec4 tex = texture(albedo_texture, UV);
	vec3 color = base_color.rgb * tex.rgb;
	ALBEDO = mix(color, color + vec3(0.35), hover_amount);
	ROUGHNESS = 0.75;
	METALLIC = 0.05;
	SPECULAR = 0.4;
}
