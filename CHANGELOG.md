# Changelog

## [Unreleased]

- Add the Ballpark stadium: model, materials, textures and the batting pitcher animations. Its field lines use `MT_GroundMarks`.
- Add the prefab `BallparkStadium`, a detailed set of stands, spectators, floodlights, roof and advertising for the Ballpark. It has a light tier (`Low`) and a quality tier (`High`), each with moving, still or no spectators (`Crowd_Moving`, `Crowd_Still`, `Crowd_None`); all of them are switched by turning objects on and off. It also has folding seats with numbers, a warning track, LED ribbons, flags, the stadium name and a wide scoreboard screen, with broad dark steps, a lower LED screen and side buildings under it. All companies, teams and names are invented, except Model Context Protocol, the open protocol named on one fence sign, and the names on three large signs of the outfield wall: Chrono Chronicle and the Dragongirl Avatar Meeting, whose pictures were given by the community, and MILLTINA, an avatar. The flag to the right under the roof shows the logo of VRChat, a trademark of VRChat Inc.; the stadium is not affiliated with VRChat. Some surface textures are made from CC0 material of Poly Haven and ambientCG, and the spectators from CC0 sample characters of VRoid Studio.
- Add the prefab `Clubhouse`, a locker room to stand in before entering the Ballpark, with 42 empty lockers with blank name plates, two sofas, a double door to the field and a door to the tutorial. The emergency exit light, the fire extinguisher sign, the doors, the air conditioners and other fittings follow Japanese rules and the drawings of real products. It is modelled after public plans, dimensions and photos of NPB and MLB clubhouses; its teams and names are invented. Its light is baked into textures, so it looks the same in every scene. It can stand far from the scene's origin: its shader, `VVBC/Stadium/Display` and `VVBC/Stadium/Glass` keep an exact depth there on OpenGL ES too. Some surface textures are made from CC0 material of Poly Haven and ambientCG.
- `BallparkStadium`: the LED bands and the clothes of the spectators take the colours of the two teams from the shader global `_UdonTeamColors`, and the bands show the event in `_UdonStadiumEvent`. Without them the usual orange and blue stay. Shirts, caps and towels name no team.
- `BallparkStadium`: the ten signs of the outfield fence have their own pictures (`MT_OutfieldAd_L1` to `R5`), homages to the signs of a Japanese dome; the two outside the foul poles are twice as high. The six signs of the foul fence (`MT_FoulAd_L1` to `R3`) and the bands on the dugout roofs (`MT_DugoutAd`) have their own pictures too. The distances and the foul lines on the fence take the cream of the signs' letters.
- `BallparkStadium`: new signs on the outfield wall. The six columns beside the scoreboard are one large sign each (`Stadium_BigAds`, `TX_BigAd_*`); the outer ones keep two signs (`TX_WallAd_*`). The unused `MT_Ad_01`–`16` and `TX_Ad_01`–`16` are removed.
- `BallparkStadium`: the LED band on the outfield fence shows eight advertisers in turn, eight seconds each over its whole length (`TX_LedFence`, `_Rows` and `_Hold` of `VVBC/Stadium/Led Band`). The band behind home plate has its own still picture (`TX_LedBackstop`).
- `BallparkStadium`: new flags under the roof: twelve invented clubs in two leagues of six, and beside the flag of the dome those of Virtual League Baseball and VRChat.
- `BallparkStadium`: the sign to the left of the centre screen is Subaru Ginko's (`TX_CenterAd_02`), in the colours of its neighbour.
- `BallparkStadium`: the band under the balcony is one pale strip (`Stadium_BandWall`) with the names of the advertisers in navy blue (`TX_BandAd_01` to `08`).
- `BallparkStadium`: sixteen new spectators in the first rows near the field, in all crowd settings.
- Declare the Mochie shaders (`com.mochie.shaders`) as a VPM dependency. Ballpark and Bullpen materials use them.
- Crowd, organ and umpire call sounds are loaded with the scene (`Preload Audio Data` on), so their first playback no longer stops the main thread (Aoinu/vvbc#126).

## [0.0.1]

- Initial package setup.
