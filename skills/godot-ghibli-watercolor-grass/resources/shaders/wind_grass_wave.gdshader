shader_type spatial;
render_mode blend_mix,depth_draw_opaque,cull_disabled;
// Godot 4.x Mobile Ghibli Watercolor Grass & Reeds/Flowers (<=4KB, zero depth/screen reads or noise loops).
uniform sampler2D card_texture:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D meadow_flow_texture:source_color,filter_linear_mipmap,repeat_enable;
uniform bool inherit_meadow_flow=true;
uniform vec2 atlas_grid=vec2(2.0,2.0);
uniform float alpha_scissor=0.44;
uniform vec2 flow_uv_scale=vec2(0.052,0.036);
uniform vec2 flow_wind_dir=vec2(0.86,0.51);
uniform float flow_scroll_speed=0.32;
uniform float brush_contrast=0.22;
uniform float tip_sun_lift=0.12;
uniform vec3 shadow_tint:source_color=vec3(0.24,0.56,0.48);
uniform float shadow_strength=0.78;
uniform float lit_intensity=0.96;
uniform float cel_threshold=0.12;
uniform float cel_smoothness=0.34;
uniform float wrap_diffuse=0.16;
uniform float bounce_strength=0.14;
uniform float wind_base_lean=0.11;
uniform float wind_gust_strength=0.20;
uniform float wind_speed=1.45;
uniform float wind_wavelength=9.5;
uniform vec3 player_pos=vec3(0.0,-99.0,0.0);
uniform float trample_radius=0.65;
uniform float trample_strength=0.55;
uniform float fade_start=32.0;
uniform float fade_end=48.0;
varying vec2 v_uv;varying vec3 v_wp;varying vec3 v_tn;varying vec3 v_wn;varying float v_h;
void vertex(){
float h=clamp(1.-UV.y,0.,1.),h2=h*h;
float d=length(MODEL_MATRIX[3].xz-INV_VIEW_MATRIX[3].xz),ds=1.-smoothstep(fade_start,fade_end,d);
VERTEX*=ds;
float tot=max(atlas_grid.x*atlas_grid.y,1.),ix=clamp(floor(COLOR.r*tot),0.,tot-1.);
vec2 loc=vec2(COLOR.b>.5?(1.-UV.x):UV.x,UV.y);
v_uv=(vec2(mod(ix,atlas_grid.x),floor(ix/atlas_grid.x))+mix(vec2(.012),vec2(.988),loc))/atlas_grid;
vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
vec2 wd=normalize(flow_wind_dir+vec2(1e-4,0.)),w2=vec2(-wd.y,wd.x);
float k=6.283185/max(wind_wavelength,2.),ts=TIME*wind_speed,ph=COLOR.g*6.283185;
float s1=sin(dot(wp.xz,wd)*k-ts),s2=sin(dot(wp.xz,wd*.82+w2*.56)*k*1.32-ts*1.22+ph*.35),s3=sin(ts*1.65+ph);
float wv=clamp((s1*.55+s2*.30+s3*.15)*.5+.5,0.,1.);wv=wv*(.45+.55*wv);
float g=(wind_base_lean+wv*wind_gust_strength)*ds,dy=-.28*g*g*h2;
vec2 pxz=wd*(g*h2),tb=wp.xz-player_pos.xz;
float pd=length(tb),tr=smoothstep(trample_radius,.06,pd)*trample_strength*h*smoothstep(1.6,.6,abs(wp.y-player_pos.y))*ds;
VERTEX+=inverse(mat3(MODEL_MATRIX))*vec3(pxz.x+(tb.x/max(pd,.001))*tr,dy-tr*.5*h,pxz.y+(tb.y/max(pd,.001))*tr);
v_wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
vec3 tn=dot(INSTANCE_CUSTOM.rgb,INSTANCE_CUSTOM.rgb)>.01?normalize(INSTANCE_CUSTOM.rgb*2.-1.):vec3(0.,1.,0.);
v_wn=tn;v_tn=normalize((VIEW_MATRIX*vec4(tn,0.)).xyz);v_h=h;
}
void fragment(){
vec4 card=texture(card_texture,v_uv);
ALPHA=card.a;ALPHA_SCISSOR_THRESHOLD=alpha_scissor;
vec2 fuv=v_wp.xz*flow_uv_scale-normalize(flow_wind_dir+vec2(1e-4,0.))*(TIME*flow_scroll_speed*.045);
vec3 meadow=texture(meadow_flow_texture,fuv).rgb;
if(inherit_meadow_flow){
ALBEDO=meadow*mix(1.-brush_contrast,1.+brush_contrast*.35,card.r)*mix(.97,1.+tip_sun_lift,smoothstep(.18,1.,v_h));
}else{
ALBEDO=mix(meadow*.98,card.rgb,smoothstep(.04,.24,v_h));
}
NORMAL=normalize(v_tn);ROUGHNESS=.96;METALLIC=0.;SPECULAR=0.;
}
void light(){
float nd=dot(NORMAL,LIGHT);vec3 irr=LIGHT_COLOR/PI;
if(LIGHT_IS_DIRECTIONAL){
float sw=max(cel_smoothness,.001),cel=smoothstep(cel_threshold-sw,cel_threshold+sw,nd);
float fm=mix(1.-wrap_diffuse,1.,clamp(nd*.5+.5,0.,1.)),lit=cel*ATTENUATION;
float lu=clamp(dot(irr,vec3(.299,.587,.114)),0.,1.4);
vec3 hm=mix(vec3(.54,.64,.24),vec3(.3,.54,.94),v_wn.y*.5+.5);
vec3 sh=mix(shadow_tint,shadow_tint*.54+hm*.72,bounce_strength*2.2)*(shadow_strength*lu);
DIFFUSE_LIGHT+=mix(sh,irr*(lit_intensity*fm),lit)+irr*(smoothstep(.55,1.,v_h)*.12*ATTENUATION);
}else{DIFFUSE_LIGHT+=irr*(clamp(nd,0.,1.)*ATTENUATION*lit_intensity);}
}
