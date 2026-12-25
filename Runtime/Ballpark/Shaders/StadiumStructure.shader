// Concrete, paint, steel and pads of the stands. The light is baked into the vertex colours, so no lightmap is needed.
Shader "VVBC/Stadium/Structure"
{
    Properties
    {
        _DetailTex ("Detail (RGB x2, A smoothness)", 2DArray) = "" {}
        _NormalTex ("Normal (RG), occlusion (B)", 2DArray) = "" {}
        _Brightness ("Brightness", Range(0, 3)) = 1
        _DetailStrength ("Detail strength", Range(0, 1)) = 1
        _NormalStrength ("Normal strength", Range(0, 2)) = 1
        _Reflection ("Reflection strength", Range(0, 2)) = 1
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma require 2darray
            #pragma multi_compile_instancing
            #include "StadiumCommon.cginc"

            UNITY_DECLARE_TEX2DARRAY(_DetailTex);
            UNITY_DECLARE_TEX2DARRAY(_NormalTex);
            half _Brightness, _DetailStrength, _NormalStrength, _Reflection;

            // size of one texture tile in metres for every slice (the step slice uses the UV of the mesh)
            static const float kTile[12] = { 2.5, 3.6, 2.0, 2.0, 1.5, 2.4, 2.4, 1.0, 1.1, 2.0, 1.0, 1.0 };

            struct appdata
            {
                float4 vertex : POSITION; float3 normal : NORMAL; float2 uv : TEXCOORD0; float2 slice : TEXCOORD1; half4 color : COLOR;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct v2f
            {
                float4 pos : SV_POSITION; float2 uv : TEXCOORD0; float3 world : TEXCOORD1; half3 normal : TEXCOORD2; centroid half3 light : TEXCOORD3; nointerpolation half slice : TEXCOORD4;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex);
                o.world = mul(unity_ObjectToWorld, v.vertex).xyz;
                o.normal = UnityObjectToWorldNormal(v.normal);
                o.slice = round(v.slice.x);
                o.uv = v.uv / kTile[(int)o.slice];
                o.light = v.color.rgb;
                return o;
            }

            half4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                half4 d = UNITY_SAMPLE_TEX2DARRAY(_DetailTex, float3(i.uv, i.slice));
                half3 t = UNITY_SAMPLE_TEX2DARRAY(_NormalTex, float3(i.uv, i.slice)).rgb;
                half3 n = normalize(i.normal);
                // tangent frame from the screen derivatives of the UV
                float3 dp1 = ddx(i.world), dp2 = ddy(i.world); float2 du1 = ddx(i.uv), du2 = ddy(i.uv);
                float3 p1 = cross(dp2, n), p2 = cross(n, dp1);
                float3 T = p1 * du1.x + p2 * du2.x, B = p1 * du1.y + p2 * du2.y;
                float im = rsqrt(max(max(dot(T, T), dot(B, B)), 1e-20));
                half2 xy = (t.xy * 2 - 1) * _NormalStrength;
                half3 nm = normalize(T * im * xy.x + B * im * xy.y + n);

                half3 light = i.light * i.light * 2 * _Brightness;
                half3 toField = normalize(float3(-i.world.x, 14, -46 - i.world.z));
                half3 L = normalize(n + toField * 0.9 + half3(0, 0.4, 0));
                half shade = saturate(dot(nm, L)) / max(dot(n, L), 0.3);
                half3 c = light * lerp(1, d.rgb * 2, _DetailStrength) * shade * lerp(1, t.z, 0.8);

                float3 V = normalize(_WorldSpaceCameraPos - i.world);
                half f = 0.04 + 0.5 * pow(1 - saturate(dot(nm, V)), 5);
                half rough = 1 - d.a;
                // The probe shows the field and the roof. Ceilings and faces that mirror the back of the stand or a corridor see neither.
                half3 r = reflect(-V, nm);
                half open = saturate(dot(r, toField) * 2 + 0.5) * saturate(n.y * 2 + 1.5);
                c += ProbeSpecular(r, rough) * f * d.a * _Reflection * open * saturate(dot(light, 1));
                return half4(c, 1);
            }
            ENDCG
        }
    }
    Fallback "VertexLit"
}
