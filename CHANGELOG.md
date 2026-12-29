# Changelog

## [Unreleased]

- Add the Ballpark stadium: model, materials, textures and the batting pitcher animations. Its field lines use `MT_GroundMarks`.
- Add the prefab `BallparkStadium`, a detailed set of stands, spectators, floodlights, roof and advertising for the Ballpark. It has a light tier (`Low`) and a quality tier (`High`), each with moving, still or no spectators (`Crowd_Moving`, `Crowd_Still`, `Crowd_None`); all of them are switched by turning objects on and off. It also has folding seats with numbers, a warning track, LED ribbons, flags, the stadium name and a wide scoreboard screen, with broad dark steps, a lower LED screen and side buildings under it. All companies, teams and names are invented. Some surface textures are made from CC0 material of Poly Haven and ambientCG, and the spectators from CC0 sample characters of VRoid Studio.
- Add the prefab `Clubhouse`, a locker room to stand in before entering the Ballpark, with 42 empty lockers with blank name plates, two sofas, a double door to the field and a door to the tutorial. The emergency exit light, the fire extinguisher sign, the doors, the air conditioners and other fittings follow Japanese rules and the drawings of real products. It is modelled after public plans, dimensions and photos of NPB and MLB clubhouses; its teams and names are invented. Its light is baked into textures, so it looks the same in every scene. Some surface textures are made from CC0 material of Poly Haven and ambientCG.
- Declare the Mochie shaders (`com.mochie.shaders`) as a VPM dependency. Ballpark and Bullpen materials use them.

## [0.0.1]

- Initial package setup.
