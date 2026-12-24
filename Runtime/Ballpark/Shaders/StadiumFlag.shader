// Hanging flags and pennants with a slow wave. UV.y = 1 at the fixed upper edge.
Shader "VVBC/Stadium/Flag"
{
    Properties
    {
        _MainTex ("Flag", 2D) = "white" {}
        _Brightness ("Brightness", Range(0, 3)) = 0.8
        _Wave ("Wave (m)", Range(0, 0.5)) = 0.10
        _Speed ("Speed", Range(0, 4)) = 0.8
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" "DisableBatching" = "True" }
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            Cull Off
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma multi_compile_instancing
            #include "StadiumCommon.cginc"
            sampler2D _MainTex; float4 _MainTex_ST; half _Brightness; float _Wave, _Speed;
            struct appdata { float4 vertex : POSITION; float3 normal : NORMAL; float2 uv : TEXCOORD0; float2 hang : TEXCOORD1; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct v2f { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; centroid half shade : TEXCOORD1; UNITY_VERTEX_OUTPUT_STEREO };
            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                // hang.x = distance below the fixed edge (m), hang.y = phase of the flag
                float t = _Time.y * _Speed + v.hang.y * 6.28; float a = v.hang.x * 1.7 - t * 2 + v.uv.x * 2.5;
                float k = _Wave * saturate(v.hang.x * 0.45);
                float3 w = mul(unity_ObjectToWorld, float4(v.vertex.xyz + v.normal * k * sin(a), 1)).xyz;
                o.pos = mul(UNITY_MATRIX_VP, float4(w, 1)); o.uv = TRANSFORM_TEX(v.uv, _MainTex);
                o.shade = 0.86 + 0.14 * cos(a) + 0.05 * sin(v.uv.x * 31 + v.hang.y * 9);
                return o;
            }
            half4 frag(v2f i) : SV_Target
            {
                half4 t = tex2D(_MainTex, i.uv); clip(t.a - 0.5);
                return half4(t.rgb * i.shade * _Brightness, 1);
            }
            ENDCG
        }
    }
}
