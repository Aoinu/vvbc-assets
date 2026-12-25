// Folding seats. One mesh carries 160 seats; every block of the stand is one renderer with the same mesh and material.
Shader "VVBC/Stadium/Seat"
{
    Properties
    {
        [NoScaleOffset] _MainTex ("Seat atlas (RGB x2, A smoothness)", 2D) = "gray" {}
        [NoScaleOffset] _SlotTex ("Slot data", 2D) = "black" {}
        _ColorLower ("Lower deck", Color) = (0.05, 0.10, 0.36, 1)
        _ColorUpper ("Upper deck", Color) = (0.04, 0.08, 0.30, 1)
        _ColorOutfield ("Outfield", Color) = (0.05, 0.12, 0.42, 1)
        _ColorPremium ("Premium seats", Color) = (0.09, 0.09, 0.11, 1)
        _ColorFrame ("Frame", Color) = (0.36, 0.37, 0.39, 1)
        _Occupancy ("Occupied share (folds the free seats)", Range(0, 1)) = 0.85
        [Toggle] _Standing ("Outfield supporters stand (their seats are folded)", Float) = 1
        _Brightness ("Brightness", Range(0, 3)) = 1
        _Reflection ("Reflection strength", Range(0, 2)) = 1
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" "DisableBatching" = "True" }
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 4.5
            #pragma multi_compile_instancing
            #include "StadiumCommon.cginc"

            sampler2D _MainTex;
            half4 _ColorLower, _ColorUpper, _ColorOutfield, _ColorPremium, _ColorFrame;
            half _Occupancy, _Standing, _Brightness, _Reflection;

            struct appdata
            {
                float4 vertex : POSITION; float3 normal : NORMAL; float2 uv : TEXCOORD0; float2 slot : TEXCOORD1; float2 ao : TEXCOORD2;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct v2f
            {
                float4 pos : SV_POSITION; float2 uv : TEXCOORD0; centroid half3 local : TEXCOORD1; centroid half3 normal : TEXCOORD2; float3 world : TEXCOORD3; half4 tint : TEXCOORD4; centroid half3 light : TEXCOORD5;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                int slot = (int)round(v.slot.x), code = (int)round(v.slot.y);
                int flag = code % 8, mat = code / 8;
                SlotData s;
                if (!LoadSlot(slot, s)) { o.pos = float4(0, 0, -2, 1); return o; }
                float3 p = v.vertex.xyz - SlotTemplate(slot); float3 n = v.normal;
                if (flag == 1 && (s.rank > _Occupancy || _Standing * s.deck > 3.5))
                {
                    // free seat: the pan swings up about the hinge
                    float2 sc; sincos(1.32, sc.x, sc.y);
                    float3 h = float3(0, 0.415, -0.155), q = p - h;
                    p = h + float3(q.x, q.y * sc.y + q.z * sc.x, q.z * sc.y - q.y * sc.x);
                    n = float3(n.x, n.y * sc.y + n.z * sc.x, n.z * sc.y - n.y * sc.x);
                }
                float2 yaw; sincos(s.yaw, yaw.x, yaw.y);
                p = RotateYaw(p, yaw) + s.position; p.y /= s.stretch;
                o.world = mul(unity_ObjectToWorld, float4(p, 1)).xyz;
                o.pos = mul(UNITY_MATRIX_VP, float4(o.world, 1));
                o.local = n;
                float3 wn = RotateYaw(n, yaw); wn.y *= s.stretch; // the inverse transpose undoes the stretch
                o.normal = UnityObjectToWorldNormal(wn);
                o.uv = v.uv;
                if (flag >= 2)
                {
                    int num = (int)s.number; int digit = flag == 2 ? num % 10 : (flag == 3 ? (num / 10) % 10 : num / 100);
                    bool blank = (flag == 4 && num < 100) || (flag == 3 && num < 10);
                    o.uv.x += (blank ? 10 : digit) * 0.05;
                }
                half3 c = s.deck < 0.5 ? _ColorPremium.rgb : (s.deck < 2.5 ? _ColorLower.rgb : (s.deck < 3.5 ? _ColorUpper.rgb : _ColorOutfield.rgb));
                c *= 0.93 + 0.14 * Hash1(s.hue * 91.7 + s.number);
                o.tint = half4(mat == 0 ? c : (mat == 1 ? _ColorFrame.rgb : half3(0.5, 0.5, 0.5)), mat == 2 ? 0.2 : 1);
                o.light = half3(s.eUp, s.eFront, v.ao.x);
                return o;
            }

            half4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                half4 t = tex2D(_MainTex, i.uv);
                half e = SlotLight(normalize(i.local), i.light.x, i.light.y) * i.light.z * _Brightness;
                half3 c = i.tint.rgb * t.rgb * 2 * e;
                half3 n = normalize(i.normal); float3 V = normalize(_WorldSpaceCameraPos - i.world);
                half f = 0.04 + 0.6 * pow(1 - saturate(dot(n, V)), 5);
                c += ProbeSpecular(reflect(-V, n), 1 - t.a) * f * t.a * i.tint.a * i.light.z * saturate(e * 2) * _Reflection;
                return half4(c, 1);
            }
            ENDCG
        }
    }
}
