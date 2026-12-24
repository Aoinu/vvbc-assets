// Spectators that move. The meshes are skinned with two bones per vertex; the movements come from a texture, so the CPU has nothing to do for them.
Shader "VVBC/Stadium/Crowd Moving"
{
    Properties
    {
        [NoScaleOffset] _MainTex ("Faces, hair and clothes (RGB, A tint code)", 2D) = "white" {}
        [NoScaleOffset] _BoneTex ("Movements", 2D) = "black" {}
        [NoScaleOffset] _SlotTex ("Seats of the people", 2D) = "black" {}
        _Occupancy ("Occupied share (up to 0.9)", Range(0, 0.9)) = 0.82
        _HomeColor ("Home team colour", Color) = (0.955, 0.45, 0.12, 1)
        _HomeColor2 ("Home team second colour", Color) = (0.20, 0.185, 0.215, 1)
        _VisitorColor ("Visitors team colour", Color) = (0.13, 0.31, 0.74, 1)
        _VisitorColor2 ("Visitors second colour", Color) = (0.955, 0.955, 0.97, 1)
        _Brightness ("Brightness", Range(0, 3)) = 1
        _Tempo ("Speed of the movements", Range(0, 2)) = 1
        _Excitement ("Excitement", Range(0, 1)) = 0
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" "DisableBatching" = "True" }
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            Cull Back
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 4.5
            #pragma multi_compile_instancing
            #include "StadiumCrowd.cginc"

            struct appdata
            {
                float4 vertex : POSITION; float3 normal : NORMAL; float2 uv : TEXCOORD0;
                float2 slot : TEXCOORD1;  // person + shadow, kind + 16 * picture
                float2 bones : TEXCOORD2; // first + 32 * second bone, share of the first one
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = float4(0, 0, -2, 1);
                Person q = LoadPerson(v.slot.x); int slot = q.id % 64; SlotData s;
                if (!LoadSlot(slot, s) || s.rank > _Occupancy) return o;
                int clip; float frame, chance; Movement(s, q, clip, frame, chance);
                float3 p = v.vertex.xyz - SlotTemplate(slot), n = v.normal;
                Skin(v.bones, q.figure, clip * CLIP_ROWS + frame, p, n);
                float2 face = Expression(clip, chance);
                if (frac(_Time.y * 0.21 + s.hue * 7) < 0.03 && fmod(face.x, 2) < 0.5) face.x = 1; // blink
                Finish(s, q, v.slot, v.uv, p, n, face, o);
                return o;
            }
            ENDCG
        }
    }
}
