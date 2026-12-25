// Low tier: one picture strip for every row of seats. Picture: R share of the seat colour, G share of the frame colour, B neutral parts.
Shader "VVBC/Stadium/Seat Strip"
{
    Properties
    {
        [NoScaleOffset] _MainTex ("Seat picture (R seat, G frame, B neutral; upper half from behind)", 2D) = "red" {}
        _ColorLower ("Lower deck", Color) = (0.15, 0.26, 0.56, 1)
        _ColorUpper ("Upper deck", Color) = (0.13, 0.22, 0.48, 1)
        _ColorOutfield ("Outfield", Color) = (0.14, 0.30, 0.60, 1)
        _ColorPremium ("Premium seats", Color) = (0.24, 0.25, 0.30, 1)
        _ColorFrame ("Frame", Color) = (0.55, 0.56, 0.58, 1)
        _Brightness ("Brightness", Range(0, 3)) = 1
        _Neutral ("Floor between the seats", Range(0, 1)) = 0.5
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            Cull Off
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma multi_compile_instancing
            #include "UnityCG.cginc"
            sampler2D _MainTex; half4 _ColorLower, _ColorUpper, _ColorOutfield, _ColorPremium, _ColorFrame; half _Brightness, _Neutral;
            struct appdata { float4 vertex : POSITION; float2 uv : TEXCOORD0; float2 kind : TEXCOORD1; half4 color : COLOR; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct v2f { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; centroid half3 light : TEXCOORD1; half3 seat : TEXCOORD2; UNITY_VERTEX_OUTPUT_STEREO };
            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex); o.uv = v.uv; o.light = v.color.rgb * v.color.rgb * 2.5 * _Brightness; // the picture was taken at light 0.8
                o.seat = v.kind.x < 0.5 ? _ColorPremium.rgb : (v.kind.x < 1.5 ? _ColorLower.rgb : (v.kind.x < 2.5 ? _ColorUpper.rgb : _ColorOutfield.rgb));
                return o;
            }
            half4 frag(v2f i, half face : VFACE) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                half3 t = tex2D(_MainTex, face < 0 ? float2(-i.uv.x, i.uv.y + 0.5) : i.uv).rgb;
                return half4((saturate(t.r - t.b) * i.seat + saturate(t.g - t.b) * _ColorFrame.rgb + t.b * _Neutral) * i.light, 1);
            }
            ENDCG
        }
    }
}
