// Surfaces of the clubhouse. The light is baked into a texture on the second UV set, so the room looks the same in every
// scene: it needs no lightmap of the scene and ignores its lights. The vertex colour is a tint (A = smoothness factor).
Shader "VVBC/Clubhouse/Lit"
{
    Properties
    {
        _MainTex ("Albedo (RGB), smoothness (A)", 2D) = "white" {}
        _Color ("Tint", Color) = (1, 1, 1, 1)
        [Normal] _BumpMap ("Normal", 2D) = "bump" {}
        _BumpScale ("Normal strength", Range(0, 2)) = 1
        _Smoothness ("Smoothness factor", Range(0, 2)) = 1
        [Gamma] _Metallic ("Metallic", Range(0, 1)) = 0
        _Reflection ("Reflection strength", Range(0, 2)) = 1
        [NoScaleOffset] _LightTex ("Baked light (second UV set)", 2D) = "white" {}
        _LightRange ("Range of the baked light", Float) = 4
        _Brightness ("Brightness", Range(0, 3)) = 1
        _Offset ("Depth offset (signs: a millimetre in front of what holds them)", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            Offset [_Offset], [_Offset]
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #include "UnityCG.cginc"
            #include "UnityStandardUtils.cginc"

            sampler2D _MainTex, _BumpMap, _LightTex; float4 _MainTex_ST;
            half4 _Color; half _BumpScale, _Smoothness, _Metallic, _Reflection, _LightRange, _Brightness;

            struct appdata
            {
                float4 vertex : POSITION; float3 normal : NORMAL; float4 tangent : TANGENT; float2 uv : TEXCOORD0; float2 uv2 : TEXCOORD1; half4 color : COLOR;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct v2f
            {
                float4 pos : SV_POSITION; float4 uv : TEXCOORD0; float3 world : TEXCOORD1; half3 normal : TEXCOORD2; half4 tangent : TEXCOORD3; half4 color : COLOR;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.world = mul(unity_ObjectToWorld, v.vertex).xyz;
                // Through view space, so that the depth of far-off surfaces stays exact: a scene keeps this room a long way from its
                // origin, and there UnityObjectToClipPos is centimetres off in depth on OpenGL ES (surfaces behind show through).
                o.pos = mul(UNITY_MATRIX_P, float4(UnityWorldToViewPos(o.world), 1));
                o.uv = float4(TRANSFORM_TEX(v.uv, _MainTex), v.uv2);
                o.normal = UnityObjectToWorldNormal(v.normal);
                o.tangent = half4(UnityObjectToWorldDir(v.tangent.xyz), v.tangent.w * unity_WorldTransformParams.w);
                o.color = v.color;
                return o;
            }

            // Reflection probe, corrected for the box of the room.
            half3 Probe(float3 r, float3 world, half roughness)
            {
                if (unity_SpecCube0_ProbePosition.w > 0)
                {
                    float3 t = (r > 0 ? unity_SpecCube0_BoxMax.xyz - world : unity_SpecCube0_BoxMin.xyz - world) / (abs(r) < 1e-4 ? 1e-4 : r);
                    r = world - unity_SpecCube0_ProbePosition.xyz + r * max(min(min(t.x, t.y), t.z), 0);
                }
                half4 e = UNITY_SAMPLE_TEXCUBE_LOD(unity_SpecCube0, r, roughness * (1.7 - 0.7 * roughness) * 6);
                return DecodeHDR(e, unity_SpecCube0_HDR);
            }

            half4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                half4 t = tex2D(_MainTex, i.uv.xy) * i.color * _Color;
                half3 light = tex2D(_LightTex, i.uv.zw).rgb * (_LightRange * _Brightness);
                half3 n = normalize(i.normal);
                half3 b = UnpackScaleNormal(tex2D(_BumpMap, i.uv.xy), _BumpScale);
                half3 nm = normalize(i.tangent.xyz * b.x + cross(n, i.tangent.xyz) * i.tangent.w * b.y + n * b.z);

                // Most light comes from above: that direction shades the normal map.
                half3 L = normalize(n + half3(0.15, 0.75, 0.1));
                half shade = saturate(dot(nm, L)) / max(dot(n, L), 0.3);
                half smooth = saturate(t.a * _Smoothness);
                float3 V = normalize(_WorldSpaceCameraPos - i.world);
                half nv = saturate(dot(nm, V));
                half3 f0 = lerp(half3(0.04, 0.04, 0.04), t.rgb, _Metallic);
                half rough = 1 - smooth;
                // environment BRDF (Karis)
                half4 k = rough * half4(-1, -0.0275, -0.572, 0.022) + half4(1, 0.0425, 1.04, -0.04);
                half a = min(k.x * k.x, exp2(-9.28 * nv)) * k.x + k.y;
                half3 spec = f0 * (a * -1.04 + k.z) + (a * 1.04 + k.w);
                half open = saturate(dot(light, half3(0.9, 1.8, 0.6)));   // no reflections in dark corners
                half3 c = t.rgb * (1 - _Metallic) * light * shade;
                c += Probe(reflect(-V, nm), i.world, rough) * spec * open * _Reflection;
                return half4(c, 1);
            }
            ENDCG
        }
    }
    Fallback "VertexLit"
}
