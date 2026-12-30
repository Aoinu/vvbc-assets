// Protective net on a plain sheet: the twines are drawn from the UV (metres), so no texture shimmers. Close up the squares are
// sharp; far away they fade into the even veil that a net is from a distance.
Shader "VVBC/TutorialRoom/Net"
{
    Properties
    {
        _Color ("Twine", Color) = (0.05, 0.055, 0.06, 1)
        _Mesh ("Mesh (m)", Float) = 0.045
        _Twine ("Twine (m)", Float) = 0.0022
    }
    SubShader
    {
        Tags { "RenderType" = "Transparent" "Queue" = "Transparent-10" "IgnoreProjector" = "True" }
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            Cull Off ZWrite Off
            Blend SrcAlpha OneMinusSrcAlpha, One OneMinusSrcAlpha
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #include "UnityCG.cginc"

            half4 _Color; float _Mesh, _Twine;
            struct appdata { float4 vertex : POSITION; float2 uv : TEXCOORD0; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct v2f { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; UNITY_VERTEX_OUTPUT_STEREO };

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                // through view space: exact depth far from the origin on OpenGL ES (see VVBC/Clubhouse/Lit)
                o.pos = mul(UNITY_MATRIX_P, float4(UnityObjectToViewPos(v.vertex), 1));
                o.uv = v.uv / _Mesh;
                return o;
            }

            half4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                float2 w = max(fwidth(i.uv), 1e-5);
                float t = _Twine / _Mesh;                               // share of the mesh a twine covers
                float2 d = abs(frac(i.uv) - 0.5);                       // distance to the twine in the middle of a cell
                float2 near = saturate((t * 0.5 + w * 0.5 - d) / w) * min(1, t / w + step(w, t));
                float2 cover = lerp(near, t, saturate(w * 2.5 - 0.5));
                half a = 1 - (1 - cover.x) * (1 - cover.y);
                return half4(_Color.rgb, a * _Color.a);
            }
            ENDCG
        }
    }
}
