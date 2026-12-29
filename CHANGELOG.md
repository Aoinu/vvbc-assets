# Changelog

## [Unreleased]

- Add the Ballpark stadium: model, materials, textures and the batting pitcher animations. Its field lines use `MT_GroundMarks`.
- Add the prefab `BallparkStadium`, a detailed set of stands, spectators, floodlights, roof and advertising for the Ballpark. It has a light tier (`Low`) and a quality tier (`High`), each with moving, still or no spectators (`Crowd_Moving`, `Crowd_Still`, `Crowd_None`); all of them are switched by turning objects on and off. It also has folding seats with numbers, a warning track, LED ribbons, flags, the stadium name and a wide scoreboard screen, with broad dark steps, a lower LED screen and side buildings under it. All companies, teams and names are invented. Some surface textures are made from CC0 material of Poly Haven and ambientCG, and the spectators from CC0 sample characters of VRoid Studio.
- Declare the Mochie shaders (`com.mochie.shaders`) as a VPM dependency. Ballpark and Bullpen materials use them.
- Crowd, organ and umpire call sounds are loaded with the scene (`Preload Audio Data` on), so their first playback no longer stops the main thread (Aoinu/vvbc#126).

## [0.0.1]

- Initial package setup.
