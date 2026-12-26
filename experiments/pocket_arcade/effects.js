// Short mechanical effects only. A single reusable noise buffer, no audio files
// or looping sources. Timing is independent from the deal and gameplay RNG.
const Sfx = (() => {
  let context, paper
  function ready() {
    if (!window.AudioContext || state().muted || document.hidden) return false
    if (!context) {
      if (!navigator.userActivation?.hasBeenActive) return false
      context=new AudioContext()
      paper=context.createBuffer(1,Math.floor(context.sampleRate*.5),context.sampleRate)
      const data=paper.getChannelData(0)
      for (let i=0;i<data.length;i++) data[i]=Math.random()*2-1
    }
    if (context.state==='suspended') context.resume().catch(()=>{})
    return true
  }
  function burst(delay,hz,end,seconds,volume,noise=true) {
    const t=context.currentTime+delay, gain=context.createGain()
    const source=noise?context.createBufferSource():context.createOscillator()
    const output=noise?context.createBiquadFilter():source
    if (noise) {
      source.buffer=paper
      source.playbackRate.value=.88+Math.random()*.23
      output.type='bandpass'
      output.Q.value=.75
      source.connect(output)
    }
    output.frequency.setValueAtTime(hz,t)
    output.frequency.exponentialRampToValueAtTime(end,t+seconds)
    gain.gain.setValueAtTime(0,t)
    gain.gain.linearRampToValueAtTime(volume,t+.004)
    gain.gain.exponentialRampToValueAtTime(.0001,t+seconds)
    output.connect(gain).connect(context.destination)
    source.start(t)
    source.stop(t+seconds+.005)
  }
  function play(effect) {
    try {
      if (!ready()) return
      if (effect==='tear') {
        burst(0,2500,6500,.23,.095)
        for(let i=0;i<9;i++) burst(i*.022,4200-i*240,900,.05,.1)
        burst(.21,350,95,.105,.055,false)
      } else if(effect==='lift') {
        burst(0,850,5300,.22,.11)
        burst(.055,3700,1300,.12,.07)
      } else if(effect==='flip'||effect==='shine') {
        burst(0,1300,5200,.135,.11)
        burst(.09,460,100,.07,.07,false)
        if(effect==='shine') {
          burst(.16,5400,8700,.38,.07)
          burst(.2,1765,1750,.51,.025,false)
          burst(.2,2620,2620,.32,.014,false)
        }
      } else {
        burst(0,650,2900,.09,.16)
        burst(0,effect==='bank'?660:220,75,.14,.08,false)
      }
    } catch { /* Audio availability never blocks a game action. */ }
  }
  document.addEventListener('visibilitychange',()=>{
    if (document.hidden && context) context.suspend().catch(()=>{})
  })
  return play
})()
