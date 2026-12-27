# Changelog

## [Unreleased]

- Add the Ballpark stadium: model, materials, textures and the batting pitcher animations. Its field lines use `MT_GroundMarks`.
- Add the prefab `BallparkStadium`, a detailed set of stands, spectators, floodlights, roof and advertising for the Ballpark. It has a light tier (`Low`) and a quality tier (`High`), each with moving, still or no spectators (`Crowd_Moving`, `Crowd_Still`, `Crowd_None`); all of them are switched by turning objects on and off. It also has folding seats with numbers, a warning track, LED ribbons, flags, the stadium name and a wide scoreboard screen, with broad dark steps, a lower LED screen and side buildings under it. All companies, teams and names are invented. Some surface textures are made from CC0 material of Poly Haven and ambientCG, and the spectators from CC0 sample characters of VRoid Studio.
- `BallparkStadium`: the LED bands and the clothes of the spectators take the colours of the two teams from the shader global `_UdonTeamColors`, and the bands show the event in `_UdonStadiumEvent`. Without them the usual orange and blue stay. Shirts, caps and towels name no team.
- `BallparkStadium`: sixteen new spectators in the first rows near the field, in all crowd settings.
- Declare the Mochie shaders (`com.mochie.shaders`) as a VPM dependency. Ballpark and Bullpen materials use them.

## [0.0.1]

- Initial package setup.
