shader_type spatial;

uniform vec4 color_dark : source_color = vec4(0.1, 0.3, 0.08, 1.0);  // Темные пятна
uniform vec4 color_light : source_color = vec4(0.25, 0.55, 0.15, 1.0); // Светлые пятна

uniform sampler2D noise_texture : source_color, filter_linear_mipmap, repeat_enable;
// Важно: для мировых координат масштаб нужен МАЛЕНЬКИЙ (например, от 0.01 до 0.1)
uniform float noise_scale : hint_range(0.001, 0.5) = 0.03; 

varying vec3 world_pos;

void vertex() {
	// Запоминаем реальное положение этой точки в 3D-мире
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Используем реальные координаты X и Z мира вместо стандартного UV
	vec2 world_uv = world_pos.xz * noise_scale;
	
	float noise_val = texture(noise_texture, world_uv).r;
	
	vec3 final_color = mix(color_dark.rgb, color_light.rgb, noise_val);

	ALBEDO = final_color;
	ROUGHNESS = 0.9;
	SPECULAR = 0.0;
}