# Model conventions

Classic scripts. Wrap in IIFE. Register one record per mechanic via:

    register({
      id:'round_bumper', name:'Pop bumper', group:'Impact',
      size:60, // maximum width OR height of model, in your own units, centered XY, +Z towards viewer, Y up. Fit to original longest dimension.
      duration:1.6, // seconds. Stage times given in seconds
      stages:{Ready:0, Approach:.25, Contact:.4, Rebound:.5, Reset:1.35},
      audit:'Function. Existing strengths and weaknesses. Proposed improvement.',
      variants:[['orbit','Orbit','Short art description.'], ...], // exclude original. first is recommended
      draw(g,v,t,c) { // variant index 0,1,2. t seconds, c is animated context
        g.box(0,0,0,30,20,5,'ink',2)
        return {ball:[x,y,z,scale],hits:[[.4,x,y,z,'impact',Math.PI/2]]}
      }
    })

Return ball (optional 4th scale defaults 1, use 0 invisible) and hits (scheduled VFX events with absolute seconds and XYZ origin, type, optional direction radians from right CCW). Same ball & hits used for original. Types: impact, speed, score, charge, complete, danger, pull, push, recover, jackpot, warp. c.motion = animation variant index independent of v. c.zone = 'studio', 'green_hill', 'casino_night', 'ice_cap', etc. c.radius in own units = effective ball radius. c.repel boolean for magnet. c.power 0..1. c.entry -1..1.
Methods on g (XYZ centers, radians right handed, rotation order Rz Ry Rx):

    g.group(x,y,z,rx,ry,rz,()=>{ ... },sx=1,sy=1,sz=1)
    g.box(x,y,z,width,height,depth,color,cornerCut=0) // 45 degree chamfered XY corners
    g.disc(x,y,z,radius,depth,color,segments=12,topRadius=radius) // axis Z
    g.ring(x,y,z,outerRadius,innerRadius,depth,color,segments=16,start=0,end=Math.PI*2)
    g.poly(x,y,z,[[x,y],...],depth,color) // extruded XY polygon, concave ok, local points
    g.rod([x,y,z],[x,y,z],radius,color,segments=8)
    g.sphere(x,y,z,radius,color,segments=10)
    g.star(x,y,z,radius,depth,color,tips=5,rotation=0) // up
    g.arrow(x,y,z,width,height,depth,color,angle=0) // UP, rotate Z by angle, chevron

Colors as keys: ink (midnight navy), rubber (soft dark indigo), steel (slate blue), chrome (pale silver), white (ivory), red (vermilion), blue (cobalt), gold (egg yellow), mint (turquoise), pink (coral pink), lamp (hot warm white), cyan (ice glow), amber (orange glow). Or '#rrggbb'. Use semantic keys where possible for theming. No alpha. Target hundreds to low thousands of tris each, all merged into ONE batch.
Global helper functions: clamp(value,lo=0,hi=1), smooth(a,b,t) smoothstep, pulse(t,start,duration) single sin half wave, mix(a,b,t), TAU = 2*pi.
Groups: 'Impact','Scoring','Travel','Objectives'.
IDs playfield: left_flipper right_flipper aux_flipper round_bumper triangle_bumper moving_bumper slingshot spring launch_tube
IDs transit: dash_panel magnetic_field teleporter elevated_rail covered_tube terrain_ramp sonic_loop ring ring_link goal
IDs scoring: score_chute spinner drop_target_bank switch_target wall_switch lane_barrier lane_indicator diverter one_way_gate
For other variants, e.g. forks, add via same approach where needed.
