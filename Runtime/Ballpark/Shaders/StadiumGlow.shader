// Soft light sprites in front of the floodlights. The mesh holds one quad per sprite, UV1 = corner offset in metres.
// Drawn before all other see-through things: the menu and the signs write no depth, so sprites drawn after them would shine through them.
Shader "VVBC/Stadium/Glow"
{
    Properties
    {
        _Color ("Colour", Color) = (1, 0.96, 0.90, 1)
        _Strength ("Strength", Range(0, 3)) = 0.35
        _Size ("Size", Range(0, 4)) = 1
    }
    SubShader
    {
        Tags { "RenderType" = "Transparent" "Queue" = "Transparent-40" "IgnoreProjector" = "True" "DisableBatching" = "True" }
        Pass
        {
            Blend One One ZWrite Off Cull Off
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_instancing
            #include "UnityCG.cginc"
            half4 _Color; half _Strength, _Size;
            struct appdata { float4 vertex : POSITION; float3 normal : NORMAL; float2 corner : TEXCOORD1; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct v2f { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; half k : TEXCOORD1; UNITY_VERTEX_OUTPUT_STEREO };
            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                float3 c = mul(unity_ObjectToWorld, float4(v.vertex.xyz, 1)).xyz;
                #if defined(USING_STEREO_MATRICES)
                float3 eye = (unity_StereoWorldSpaceCameraPos[0] + unity_StereoWorldSpaceCameraPos[1]) * 0.5;
                #else
                float3 eye = _WorldSpaceCameraPos;
                #endif
                float3 d = normalize(eye - c), r = normalize(cross(float3(0, 1, 0), d)), u = cross(d, r);
                float dist = length(eye - c);
                o.pos = mul(UNITY_MATRIX_VP, float4(c + d * 0.8 + (r * v.corner.x + u * v.corner.y) * _Size * (0.6 + dist * 0.006), 1));
                o.uv = sign(v.corner); half facing = saturate(dot(UnityObjectToWorldNormal(v.normal), d));
                o.k = _Strength * facing * facing;
                return o;
            }
            half4 frag(v2f i) : SV_Target
            {
                half r = saturate(1 - length(i.uv)); half g = r * r * r * 0.5 + pow(r, 9) * 1.2;
                return half4(_Color.rgb * g * i.k, 0);
            }
            ENDCG
        }
    }
}
