shader_type canvas_item;

uniform vec4 tint_color : source_color = vec4(0.75, 0.25, 0.95, 1.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.65;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash_modifier : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a > 0.0) {
		float gray = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		vec3 tinted = gray * tint_color.rgb * 1.5;
		vec3 base_col = mix(tex.rgb, tinted, tint_strength);
		COLOR = vec4(mix(base_col, flash_color.rgb, flash_modifier), tex.a);
	} else {
		COLOR = tex;
	}
}
