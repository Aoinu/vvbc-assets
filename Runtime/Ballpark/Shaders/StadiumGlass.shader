// Window glass: a dark tint and the reflection of the stadium.
Shader "VVBC/Stadium/Glass"
{
    Properties
    {
        _Color ("Tint (A = opacity)", Color) = (0.03, 0.045, 0.055, 0.30)
        _Reflection ("Reflection", Range(0, 3)) = 1
    }
    SubShader
    {
        Tags { "RenderType" = "Transparent" "Queue" = "Transparent-50" }
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            Blend One OneMinusSrcAlpha ZWrite Off
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma multi_compile_instancing
            #include "StadiumCommon.cginc"
            half4 _Color; half _Reflection;
            struct appdata { float4 vertex : POSITION; float3 normal : NORMAL; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct v2f { float4 pos : SV_POSITION; float3 world : TEXCOORD0; half3 normal : TEXCOORD1; UNITY_VERTEX_OUTPUT_STEREO };
            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.world = mul(unity_ObjectToWorld, v.vertex).xyz; o.pos = mul(UNITY_MATRIX_P, float4(UnityWorldToViewPos(o.world), 1)); /* exact depth far from the origin (clubhouse) */ o.normal = UnityObjectToWorldNormal(v.normal);
                return o;
            }
            half4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                half3 n = normalize(i.normal); float3 V = normalize(_WorldSpaceCameraPos - i.world);
                half f = 0.05 + 0.95 * pow(1 - saturate(abs(dot(n, V))), 5);
                half3 r = ProbeSpecular(reflect(-V, n), 0.08) * f * _Reflection;
                return half4(_Color.rgb * _Color.a + r, saturate(_Color.a + f));
            }
            ENDCG
        }
    }
}
