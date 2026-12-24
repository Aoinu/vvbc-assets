// Low tier of the stands: baked light in the vertex colours and one detail texture. Made for Quest and slow computers.
Shader "VVBC/Stadium/Structure Low"
{
    Properties
    {
        _DetailTex ("Detail (RGB x2)", 2DArray) = "" {}
        _Brightness ("Brightness", Range(0, 3)) = 1
        _DetailStrength ("Detail strength", Range(0, 1)) = 1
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
            #include "UnityCG.cginc"
            UNITY_DECLARE_TEX2DARRAY(_DetailTex);
            half _Brightness, _DetailStrength;
            static const float kTile[12] = { 2.5, 3.6, 2.0, 2.0, 1.5, 2.4, 2.4, 1.0, 1.1, 2.0, 1.0, 1.0 }; // metres per tile, as in StadiumStructure
            struct appdata { float4 vertex : POSITION; float2 uv : TEXCOORD0; float2 slice : TEXCOORD1; half4 color : COLOR; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct v2f { float4 pos : SV_POSITION; float3 uv : TEXCOORD0; centroid half3 light : TEXCOORD1; UNITY_VERTEX_OUTPUT_STEREO };
            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex); int s = (int)round(v.slice.x);
                o.uv = float3(v.uv / kTile[s], s); o.light = v.color.rgb * v.color.rgb * 2 * _Brightness; return o;
            }
            half4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                return half4(i.light * lerp(1, UNITY_SAMPLE_TEX2DARRAY(_DetailTex, i.uv).rgb * 2, _DetailStrength), 1);
            }
            ENDCG
        }
    }
    Fallback "VertexLit"
}
