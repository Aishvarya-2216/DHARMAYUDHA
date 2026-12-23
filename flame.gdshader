shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
void vertex(){
 MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
 MODELVIEW_MATRIX[0].xyz *= length(MODEL_MATRIX[0].xyz);
 MODELVIEW_MATRIX[1].xyz *= length(MODEL_MATRIX[1].xyz);
}
void fragment(){
 vec2 p=UV*2.0-1.0;
 float shape=max(0.0,1.0-dot(p,p));
 float ripple=0.75+0.25*sin(p.y*14.0+TIME*7.0+p.x*4.0);
 ALBEDO=mix(vec3(1.0,0.17,0.015),vec3(1.0,0.75,0.23),shape);
 ALPHA=shape*shape*ripple*0.45;
}
