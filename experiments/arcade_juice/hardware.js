// Project the game's facets once, then articulate the cached pieces at subpixel precision.
// In mesh space X points right, Y points up the field, Z points above the table.
(() => {
  'use strict';
  const {sin, cos, min, max, floor, ceil, PI} = Math;
  const elevation = 50 * PI / 180;
  const density = 12;
  const cache = new Map();
  const frames = {
    // Left, top, width, height, canvas anchor X/Y in table pixels.
    bumper:  [-22, -22, 44, 44, 0, 6.5],
    flipper: [-4, -5, 57, 10, 24.375, 1.5],
    head:    [-22, -19, 44, 29, 0, 8],
    coil:    [-11, -6, 22, 23, 0, 8],
    foot:    [-15, 0, 30, 21, 0, 8],
    ring:    [-6, -6, 12, 12, 0, 6*cos(elevation)]
  };

  function project(xyz, frame, spin) {
    const [left, top, , , ox, oy] = frame;
    const points = [];
    for (let i=0; i<xyz.length; i+=3) {
      const u = xyz[i]/1000, v = xyz[i+1]/1000, z = xyz[i+2]/1000;
      const x = u*cos(spin) - v*sin(spin);
      const y = v*cos(spin) + u*sin(spin);
      points.push([
        (ox + x - left)*density,
        (oy - y*sin(elevation) - z*cos(elevation) - top)*density,
        (z*sin(elevation) - y*cos(elevation))*density
      ]);
    }
    return points;
  }

  // Orthographic triangle rasterizer. Depth resolves the coil and the raised inlays.
  function facet(target, a, b, c, paint) {
    const {w,h,pixels,depth} = target;
    const [x,y,z] = a;
    const u=b[0]-x, v=b[1]-y, q=b[2]-z;
    const r=c[0]-x, s=c[1]-y, t=c[2]-z;
    const nz=v*r-u*s;
    if (nz < .00001) return;
    const nx=q*s-v*t, ny=u*t-q*r;
    const length = Math.hypot(nx,ny,nz);
    const diffuse = (-.53*nx - .70*ny + .48*nz)/length;
    const highlight = max(0,(-.31*nx - .41*ny + .857*nz)/length)**24;
    const facing = nz/length;
    const metal = paint[0] > 240 && paint[1] > 180 && paint[2] < 120 || paint[0] === 183;
    const shine = highlight*(metal ? .82 : .37) + .21*(1-facing)**3;
    const x0=max(0,floor(min(x,b[0],c[0]))), x1=min(w,ceil(max(x,b[0],c[0])));
    const y0=max(0,floor(min(y,b[1],c[1]))), y1=min(h,ceil(max(y,b[1],c[1])));
    for (let j=y0; j<y1; j++) {
      for (let i=x0; i<x1; i++) {
        const dx = i+.5-x, dy = j+.5-y;
        const l = dy*r-dx*s, m = dx*v-dy*u;
        if (l < -1e-6 || m < -1e-6 || l+m > nz+1e-6) continue;
        const k=j*w+i, d=z+(q*l+t*m)/nz;
        if (d<depth[k]) continue;
        depth[k]=d;
        // A broad key light and a paired reflection across polished paint.
        const line = i/w + .38*j/h;
        const strip = line>.31 && line<.43 ? .17 : line>.46 && line<.49 ? .13 : 0;
        const reflect = shine + strip * (metal ? 1.55 : 1);
        const light = .81 + .45*diffuse + .28*(.45-line);
        const dusk = max(0,1-light);
        pixels[k*4]   = paint[0]*light + reflect*212;
        pixels[k*4+1] = paint[1]*(light-.44*dusk) + reflect*242;
        pixels[k*4+2] = paint[2]*(light+.53*dusk) + reflect*255 + dusk*63;
        pixels[k*4+3] = 255;
      }
    }
  }

  function surface(w,h) {
    const canvas = document.createElement('canvas');
    canvas.width=w;
    canvas.height=h;
    return canvas.getContext('2d');
  }

  function bake(piece, step) {
    const frame = frames[piece];
    const w=frame[2]*density, h=frame[3]*density;
    const image = new ImageData(w,h);
    const pixels = image.data, depth = new Float32Array(w*h).fill(-Infinity);
    const target = {w,h,pixels,depth};
    const parts = window.JuiceMeshes[piece] || window.JuiceMeshes.spring;
    for (const [name,color,xyz,indices] of parts) {
      if (parts===window.JuiceMeshes.spring) {
        // The extra direction marker belongs to the field, separate from the machine.
        if (name==='LaunchDirection') continue;
        const group = name==='MetalCoil' ? 'coil' : ['CoilSeat','SpringFoot'].includes(name) ? 'foot' : 'head';
        if (piece!==group) continue;
      }
      const points = project(xyz,frame,step*PI/24);
      const paint = color.slice(1).match(/../g).map(s=>parseInt(s,16));
      for (let i=0; i<indices.length; i+=3) {
        facet(target,points[indices[i]],points[indices[i+1]],points[indices[i+2]],paint);
      }
    }
    // Bevels catch light on the upper left and cast a short occlusion line below.
    const offset = (w+1)*2;
    for (let i=offset; i<depth.length-offset; i++) {
      if (depth[i]===-Infinity) continue;
      let light=1, rim=0;
      if (depth[i]-depth[i-offset]>6) rim=88;
      else if (depth[i-offset]-depth[i]>6 || depth[i]-depth[i+offset]>6) light=.58;
      for (let k=i*4; k<i*4+3; k++) pixels[k]=pixels[k]*light+rim;
    }
    const picture=surface(w,h);
    picture.putImageData(image,0,0);
    const silhouette=surface(w,h);
    silhouette.drawImage(picture.canvas,0,0);
    silhouette.globalCompositeOperation='source-in';
    silhouette.fillStyle='#111638';
    silhouette.fillRect(0,0,w,h);
    const ink = surface(w,h);
    const stroke = piece==='ring' ? 3 : piece==='flipper' ? 4 : 6;
    for (let i=0; i<8; i++) {
      ink.drawImage(silhouette.canvas, Math.round(cos(i*PI/4)*stroke), Math.round(sin(i*PI/4)*stroke));
    }
    ink.drawImage(picture.canvas,0,0);
    return ink.canvas;
  }

  function stamp(ctx, piece, flash, step=0) {
    const key=piece+step;
    if (!cache.has(key)) cache.set(key,bake(piece,step));
    const canvas=cache.get(key);
    const [x,y,w,h]=frames[piece];
    ctx.drawImage(canvas,x,y,w,h);
    if (flash>0) {
      ctx.save();
      ctx.globalCompositeOperation='lighter';
      ctx.globalAlpha*=flash*.83;
      ctx.drawImage(canvas,x,y,w,h);
      ctx.restore();
    }
  }

  function shadow(ctx,x,y,width,height) {
    ctx.save();
    ctx.translate(x,y);
    ctx.scale(width,height);
    const shade=ctx.createRadialGradient(0,0,.52,0,0,1);
    shade.addColorStop(0,'rgba(4,8,36,.58)');
    shade.addColorStop(1,'rgba(4,8,36,0)');
    ctx.fillStyle=shade;
    ctx.fillRect(-1,-1,2,2);
    ctx.restore();
  }

  // Angle is clockwise from each part's rest pose. Positive press shortens the stroke.
  function draw(ctx,event,{angle=0,press=0,flash=0,spin=0}={}) {
    ctx.save();
    ctx.rotate(angle);
    switch(event) {
      case 'bumper':
        shadow(ctx,2,10,23,16);
        ctx.translate(0,3*press);
        ctx.scale(1+.065*press,1-.16*press);
        stamp(ctx,'bumper',flash);
        break;
      case 'spring':
        shadow(ctx,1,13,16,10);
        stamp(ctx,'foot',0);
        ctx.save();
        ctx.translate(0,15);
        ctx.scale(1,1-.42*press);
        ctx.translate(0,-15);
        stamp(ctx,'coil',flash*.55);
        ctx.restore();
        ctx.translate(0,7*press);
        stamp(ctx,'head',flash);
        break;
      case 'ring':
        shadow(ctx,.3,4,4,1.3);
        stamp(ctx,'ring',flash,((Math.round(spin*24/PI)%24)+24)%24);
        break;
      case 'flipper':
        shadow(ctx,24.5,2.4,29,4);
        stamp(ctx,'flipper',flash);
        break;
    }
    ctx.restore();
  }

  window.Hardware = {draw};
})();
