shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
 MODELVIEW_MATRIX[0].xyz*=length(MODEL_MATRIX[0].xyz);
 MODELVIEW_MATRIX[1].xyz*=length(MODEL_MATRIX[1].xyz);
}
void fragment(){
 vec2 p=UV*2.0-1.0;
 float envelope=max(0.0,1.0-dot(p,p));
 ALBEDO=vec3(0.11,0.09,0.12);
 ALPHA=envelope*envelope*(0.11+0.04*sin(TIME+p.y*7.0))*COLOR.a;
}
