// The colours of both teams, handed out by the world when they change (org.vvbc.core, docs/development/team-colors.md).
#ifndef VVBC_STADIUM_TEAM_COLORS
#define VVBC_STADIUM_TEAM_COLORS

#define TEAM_ROLES 16
#define TEAM_SURFACE 0        // a large area in the team's colour
#define TEAM_STRIPE 1         // stripes on it
#define TEAM_ON_SURFACE 2     // letters on it
#define TEAM_PANEL 3          // a dark area behind white letters
#define TEAM_SIDE 4           // a smaller area beside dark ones
#define TEAM_ON_SIDE 5        // letters on it
#define TEAM_ACCENT 6         // letters, numbers and marks on dark
#define TEAM_ROW 7            // a lit row behind white letters
#define TEAM_ROW_QUIET 8      // the same row, not lit
#define TEAM_BAND_DARK 9      // LED bands: the dark end of the glow
#define TEAM_BAND_PEAK 10     // its bright middle
#define TEAM_BAND_WORD 11     // words on the glow
#define TEAM_CLOTH 12         // clothes, caps, towels
#define TEAM_ON_CLOTH 13      // letters, lines and the edge of the brim on them
#define TEAM_DARK_CLOTH 14    // the ground of the dark uniform
#define TEAM_ON_DARK_CLOTH 15 // letters and lines on it

// team * TEAM_ROLES + role; team 0 = away, 1 = home. The colour as it is seen (sRGB), w = 1; w = 0: never written.
float4 _UdonTeamColors[2 * TEAM_ROLES];

// A team's colour for lighting (linear); own = what the material shows while the table was never written.
half3 StadiumTeamColor(int team, int role, half3 own)
{
    float4 c = _UdonTeamColors[team * TEAM_ROLES + role];
#ifndef UNITY_COLORSPACE_GAMMA
    c.rgb = c.rgb * (c.rgb * (c.rgb * 0.305306011 + 0.682171111) + 0.012522878);
#endif
    return c.w > 0.5 ? (half3)c.rgb : own;
}

#endif
