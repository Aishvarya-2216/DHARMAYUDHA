shader_type spatial;
render_mode blend_add, depth_draw_opaque, cull_disabled, unshaded;

// Divine aura shell (ult charge / Meghnad vanishing shimmer).
uniform vec4 aura_color : source_color = vec4(0.95, 0.72, 0.28, 1.0);
uniform float pulse_speed : hint_range(0.0, 10.0) = 3.0;
uniform float fresnel_power : hint_range(0.5, 8.0) = 3.0;

void fragment() {
    float fresnel = pow(1.0 - abs(dot(NORMAL, VIEW)), fresnel_power);
    float pulse = 0.75 + 0.25 * sin(TIME * pulse_speed);
    float bands = 0.85 + 0.15 * sin(UV.y * 40.0 - TIME * 4.0);
    float a = fresnel * pulse * bands;
    ALBEDO = aura_color.rgb * 2.2;
    ALPHA = a * 0.85;
    EMISSION = aura_color.rgb * a * 2.0;
}
