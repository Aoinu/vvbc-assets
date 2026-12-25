// Artificial turf with mowing stripes and the warning track. Mapped by the world position (home plate at the origin,
// centre field towards -Z), so it can be used on the existing field meshes together with their lightmap.
Shader "VVBC/Stadium/Turf"
{
    Properties
    {
        [NoScaleOffset] _MainTex ("Turf tile", 2D) = "gray" {}
        [NoScaleOffset] [Normal] _BumpMap ("Turf normal", 2D) = "bump" {}
        _Tile ("Tile size (m)", Float) = 0.8
        _ColorA ("Pile towards the viewer", Color) = (0.085, 0.215, 0.075, 1)
        _ColorB ("Pile away from the viewer", Color) = (0.050, 0.150, 0.052, 1)
        _StripeWidth ("Stripe width (m)", Float) = 4
        _StripeStrength ("Stripe contrast", Range(0, 2)) = 1
        _Smoothness ("Smoothness", Range(0, 1)) = 0.18
        _Patches ("Uneven patches", Range(0, 2)) = 1
        _Track ("Warning track and wear from the mask", Range(0, 1)) = 1
        [NoScaleOffset] _Mask ("Field mask (R track distance +-1 m, G wear)", 2D) = "black" {}
        _MaskRect ("Mask area: min x, min y, size x, size y", Vector) = (-85, -25, 170, 150)
        [NoScaleOffset] _TrackTex ("Track tile", 2D) = "gray" {}
        _TrackColor ("Track colour (multiplies x2)", Color) = (0.30, 0.115, 0.065, 1)
        _TrackTile ("Track tile size (m)", Float) = 2
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }
        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows vertex:vert
        #pragma target 3.0
        sampler2D _MainTex, _BumpMap, _Mask, _TrackTex;
        half4 _ColorA, _ColorB, _TrackColor; float _Tile, _StripeWidth, _TrackTile; half _StripeStrength, _Smoothness, _Patches, _Track; float4 _MaskRect;
        struct Input { float3 worldPos; };

        void vert(inout appdata_full v) { v.tangent = float4(1, 0, 0, -1); }

        float Wave(float x) // +1 / -1 square wave with an antialiased edge
        {
            float w = max(fwidth(x), 0.004); float t = abs(frac(x * 0.5) * 2 - 1); // 0..1..0 over two stripes
            return clamp((t - 0.5) * 2 / w, -1, 1) * saturate(1.4 - w);
        }

        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            float2 p = float2(-IN.worldPos.x, -IN.worldPos.z); // x towards first base, y towards centre field
            float3 toEye = _WorldSpaceCameraPos - IN.worldPos; float dist = length(toEye); toEye /= max(dist, 1e-3);
            float2 uv = float2(-p.x, p.y) / _Tile;
            half3 t = tex2D(_MainTex, uv).rgb * 2;
            // soft patches of 0.3 to 2 m from blurred copies of the tile (a high mip level, otherwise giant fibres appear)
            half far_ = tex2Dlod(_MainTex, float4(uv * 0.137 + 0.31, 0, 6)).g * 2, mid = tex2Dlod(_MainTex, float4(uv.yx * 0.043, 0, 5.5)).g * 2;
            t *= max(0, 1 + (far_ + mid - 2) * 1.25 * _Patches);

            // stripes run from home to centre field; foul ground is cut along the foul lines
            float foul = abs(p.x) - p.y; float along = p.x / _StripeWidth + 0.5; float2 pile = float2(0, 1);
            if (foul > 0) { along = foul * 0.70711 / _StripeWidth + 0.02; pile = float2(sign(p.x), 1) * 0.70711; }
            float dir = Wave(along);
            float2 view = -float2(-toEye.x, -toEye.z); // away from the viewer, field axes
            float lean = dir * dot(pile, normalize(view + 1e-5)) * sqrt(saturate(1 - toEye.y * toEye.y));
            half3 c = lerp(_ColorB.rgb, _ColorA.rgb, 0.5 + 0.5 * clamp(lean * 0.7 + dir * 0.3, -1, 1) * _StripeStrength);

            half4 m = tex2D(_Mask, (p - _MaskRect.xy) / _MaskRect.zw); m.r = lerp(0, m.r, _Track); m.g *= _Track;
            c = lerp(c, c * half3(1.10, 0.97, 0.80), m.g * 0.6);
            half3 n = UnpackNormal(tex2D(_BumpMap, uv)); n.xy *= saturate(1.6 - dist * 0.08); // flat far away, no sparkle
            half3 a = c * t; half sm = _Smoothness;

            float d = (m.r - 0.5) * 2; float w = max(fwidth(d), 0.015); half track = saturate(d / w + 0.5);
            half3 k = _TrackColor.rgb * tex2D(_TrackTex, p / _TrackTile).rgb * 2 * (0.85 + 0.3 * tex2D(_TrackTex, p / (_TrackTile * 7.3)).g);
            o.Albedo = lerp(a, k, track);
            o.Normal = normalize(half3(n.xy * (1 - track * 0.6), max(n.z, 0.2)));
            o.Smoothness = lerp(sm, 0.12, track);
            o.Metallic = 0;
        }
        ENDCG
    }
    Fallback "Standard"
}
