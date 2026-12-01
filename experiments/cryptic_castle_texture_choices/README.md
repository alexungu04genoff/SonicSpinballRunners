# Cryptic Castle

First material vote for the castle from *Shadow the Hedgehog* (2005). Each row offers two new color studies. C is N/A because the project has no existing Cryptic Castle material set.

The selected materials, slot-sized decor and courtyard renders are in the [refinement review](../cryptic_castle_texture_refined/README.md).

- [Causeway and battlements, 1–4](01-causeway-and-battlements.png)
- [Upper court and drawbridge, 5–8](02-upper-court-and-drawbridge.png)
- [The haunted keep, 9–13](03-the-haunted-keep.png)

## Reference and composition

The supplied GameCube atlas ties large cobbles, mossy blockwork, checkered tile, carved friezes and ironwork together. The supplied approach shots show a bridge entering an enormous pumpkin through its carved mouth. The header illustrates that approach. Both rind choices fit the same gate silhouette.

The route map shows long spans between larger round structures. That spacing leaves room around the main gate and gives the forked towers distinct silhouettes. [Stage 3 map by G.E.R.](https://www.vgmaps.com/atlas/PS2/ShadowTheHedgehog-Stage3-CrypticCastle.jpg)

The grave ledge has a narrow timber transition below the green tower. An interior screenshot pairs pale cracked stone with a bright spider seal. Those details informed the drawbridge, gravestone and upper-court choices. [Original gameplay captures](https://www.shadowspeedrun.com/Levels/CrypticCastle/)

The GameCube stage model is archived as OBJ with materials and textures. The studies are drawn independently from the reference images. [Cryptic Castle stage model, submitted by igorseabra4](https://models.spriters-resource.com/gamecube/shadowth/asset/308488/)

## Art sources

`patterns.gdshader` draws each choice. `bake.gd` renders its albedo at the size specified in `materials.json`. `compose.py` lays out the swatches and illustrates the gate approach. For the rail, flame, tablet and sky, the boards show the intended viewing orientation. A grave outline and plinth frame the tablet study on the board.
