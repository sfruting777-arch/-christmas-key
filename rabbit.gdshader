shader_type spatial;
uniform sampler2D fur : source_color, filter_linear_mipmap;
uniform float lift = 0.0;
uniform float offset = 0.0;
void vertex(){
    // Snowdrop is centered at the origin and faces +Z.
    float ear = max(VERTEX.y-0.225,0.0);
    float twitch = sin(TIME*3.1+offset+sign(VERTEX.x));
    VERTEX.x += ear*0.11*twitch;
    VERTEX.z -= ear*0.65*lift;
    VERTEX.y -= ear*0.23*lift;
    float paw = 1.0-smoothstep(-0.41,-0.25,VERTEX.y);
    VERTEX.z += mix(-0.115,0.055,smoothstep(0.03,0.19,VERTEX.z))*paw*lift;
}
void fragment(){
    ALBEDO = texture(fur,UV).rgb;
    ROUGHNESS = 0.89;
    SPECULAR = 0.23;
    RIM = 0.27;
    RIM_TINT = 0.8;
}
