// Store only the workshop journal. Validate an entire import before replacing it.
globalThis.Journal = (() => {
  const key = 'buddy-clash.journal.v1'
  const metrics = ['Ease of understanding', 'Enjoyment', 'Strategic depth', 'Match duration',
    'Replayability', 'Connection to Spinball Runners', 'Frustration', 'Visual presentation']
  const modes = Object.keys(Tables)
  const fresh = () => ({
    version: 1, favorite: null, history: [],
    reviews: Object.fromEntries(modes.map(mode => [mode, { ratings: metrics.map(() => 0), notes: '' }]))
  })
  let data = fresh()
  let readable = true, writable = true
  function parse(text) {
    const src = JSON.parse(text)
    const result = fresh()
    const invalid = () => { throw Error('Invalid Buddy Clash journal') }
    if (src?.version !== 1 || !Array.isArray(src.history) || src.history.length > 100 ||
        (src.favorite !== null && !modes.includes(src.favorite))) invalid()
    result.favorite = src.favorite
    for (const mode of modes) {
      const row = src.reviews?.[mode]
      if (!Array.isArray(row?.ratings) || row.ratings.length !== metrics.length ||
          row.ratings.some(n => !Number.isInteger(n) || n < 0 || n > 5) ||
          typeof row.notes !== 'string' || row.notes.length > 3000) invalid()
      result.reviews[mode] = { ratings: row.ratings, notes: row.notes }
    }
    for (const entry of src.history) {
      const { mode, pal, seed, perks, scores, date } = entry
      if (!modes.includes(mode) || !Object.hasOwn(Pals, pal) || typeof pal !== 'string' ||
          typeof seed !== 'string' || !/^[a-zA-Z0-9_-]{1,24}$/.test(seed) ||
          typeof perks !== 'boolean' || !Array.isArray(scores) || scores.length !== 2 ||
          scores.some(n => !Number.isInteger(n) || n < 0 || n > 999) ||
          !Number.isSafeInteger(date) || date < 0 || date > 8640000000000000) invalid()
      result.history.push({ mode, pal, seed, perks, scores, date })
    }
    return result
  }

  try {
    const raw = localStorage.getItem(key)
    if (raw !== null) data = parse(raw)
  } catch {
    // Don't overwrite an unreadable journal. The user can still export this session.
    readable = false
  }
  function save() {
    if (!readable) return false
    try {
      localStorage.setItem(key, JSON.stringify(data))
      writable = true
      return true
    } catch { writable = false; return false }
  }
  function download() {
    const a = document.createElement('a')
    a.href = URL.createObjectURL(new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' }))
    a.download = 'buddy-clash-journal.json'
    a.click()
    setTimeout(() => URL.revokeObjectURL(a.href), 5000)
  }
  return { data, metrics, parse, save, download, get available() { return readable && writable }, replace(next) {
    Object.assign(data, next)
    readable = true
    return save()
  } }
})()
