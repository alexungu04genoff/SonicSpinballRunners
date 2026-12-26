globalThis.Tables = {
  rush: {
    title: 'Ring Rush', time: '1–2', color: '#1177bd', felt: '#146192', unit: 'Rings',
    pitch: 'Pick your battles. Save your best card for the big prize.',
    short: 'Outguess your rival in five secret duels.',
    rules: [
      'Each hand has strengths 1 to 5. Play one card face down each round. You cannot reuse it.',
      'A card of the round’s Type gets +2. The higher total takes the Rings. A tie pays both players in full.',
      'The five prizes are worth 1, 2, 3, 2 and 1 Rings. You can see every favored Type from the start.'
    ],
    guide: [
      'Pick a Buddy. The number below it already includes the +2 Type bonus. Your rival has locked in a card.',
      'The middle prize is worth 3. Check its Type before spending your best card.',
      'Big prize! Compare the totals under your cards. Played cards are gone for good.',
      'Only two duels left. Check the last Type before choosing.',
      'Play your last card. If the duel ties, both players get the Ring.'
    ]
  },
  heist: {
    title: 'The Great Ring Heist', time: '2–3', color: '#7740b8', felt: '#553983', unit: 'Rings',
    pitch: 'How much can you stuff in a vault before someone pulls the alarm?',
    short: 'Fill the vault or grab the loot and run.',
    rules: [
      'Play nine secret turns. If you both sneak, add both strengths to the vault. Exactly 10 pays 5 each. Over 10 empties it!',
      'On a safe double sneak, the bigger card also earns 1. Grab instead to take the pot. A lone sneaker pockets their played strength.',
      'Two grabs trip the alarm. Whoever played the smaller last card escapes with 3. Equal cards save nothing.',
      'An empty vault forces both to sneak. Replace each used card while supplies last. Split any final pot equally, rounding down.'
    ],
    guide: [
      'Sneak a card into the vault. The bigger card earns 1 on a safe turn. Hit 10 for 5 each. Over 10 busts!',
      'Grab to steal the vault, or sneak to add more. If your rival grabs alone, you pocket your played strength.',
      'On two grabs, the smaller previous card saves 3. Check who has the edge before reaching in.'
    ]
  },
  team: {
    title: 'Team Battle', time: '2–4', color: '#d95328', felt: '#9b482e', unit: 'Points',
    pitch: 'Draft from the same three Buddies. Make the whole team click.',
    short: 'Draft a trio and find the perfect lineup.',
    rules: [
      'Take turns choosing from the same three cards. Pick a Buddy, then an empty seat on your row. The market refills.',
      'Score each card’s strength. A matching seat adds 2. Each neighboring pair of the same Type adds 2.',
      'A trio with all three Types adds 4. Check the score preview on each empty seat before you commit.',
      'After both trios fill up, keep the points and draft a second team with the other player starting.'
    ],
    guide: [
      'Choose a market card. Now pick a seat on your row. Matching the seat’s Type adds 2.',
      'A neighbor of the same Type adds 2. One of each Type adds 4. Try different cards to preview the points.',
      'Finish the trio. A weaker card can earn more by completing all three Types.',
      'New team, same score. Both players shop here, so you can also take a card your rival needs.'
    ]
  },
  panic: {
    title: 'Pinball Panic', time: '2–4', color: '#087e91', felt: '#114961', unit: 'Points',
    pitch: 'Pass one Ball back and forth. Leave your rival a nasty rebound.',
    short: 'Aim the flippers and dodge the drain.',
    rules: [
      'Pick a Buddy. Strength moves the silver Ball that many bumpers around the loop. Flip left for counterclockwise or right for clockwise.',
      'Earn the bumper’s points plus 2 if its Type matches. It goes dark. Your rival flips from your landing spot.',
      'Land on a dark bumper and drain. Give your rival 3 points and relight the entire loop. You can drain on purpose.',
      'Each Ball lasts eight flips. The other player starts Ball 2 with fresh hands and bumpers. Keep both scores.'
    ],
    guide: [
      'Select a card to aim. Strength counts steps. The flippers show where you’ll land and score.',
      'Match the bumper’s Type for +2. A hit turns it dark. Your rival plays from the spot you leave.',
      'Dark bumpers drain and give your rival 3. A drain relights everything. Look for a safe route.',
      'Look ahead. Leave a dark patch around the Ball and your rival may have nowhere safe to go.',
      'Second Ball! New hands and a fresh loop. Your points carry over.'
    ]
  },
  picnic: {
    title: 'Picnic Split', time: '2–3', color: '#448324', felt: '#3e763a', unit: 'Berries',
    pitch: 'You divide the picnic. Your rival gets first pick. Then trade jobs.',
    short: 'Split the treats. Your rival picks first.',
    rules: [
      'There are six trays of three Buddies. The host sets one Buddy beside a tart worth 3 extra berries.',
      'The guest chooses the solo Buddy with the tart or the other two Buddies. The host gets what’s left. Swap jobs each tray.',
      'Each card earns berries equal to its strength. Every three cards you collect of the same Type pay 5 more berries.',
      'Each offer shows the exact payout for both players, including any sets. Try leaving two equally tempting choices.'
    ],
    guide: [
      'As host, set one Buddy beside the +3 tart. Imagine which side your guest will take. You keep the rest.',
      'As guest, choose the tart or the pair. Check both payouts. A third card of one Type earns 5 extra berries.',
      'Read the Type stamps. If a pair would complete a set for your rival, split those cards apart.'
    ]
  }
}

globalThis.Pals = {
  moss: {
    name: 'Moss', trait: 'Sleepy beginner', style: 'Often picks a card on a whim.',
    idle: 'One quick game…', win: 'Oh! I did it?', lose: 'A tiny nap first.', wow: 'I’m awake!'
  },
  poppy: {
    name: 'Poppy', trait: 'Bold spender', style: 'Loves big plays and early grabs.',
    idle: 'Let’s play!', win: 'Flower power!', lose: 'Nice move!', wow: 'What a twist!'
  },
  pip: {
    name: 'Pip', trait: 'Clever planner', style: 'Weighs the odds and what you gain.',
    idle: 'Your move.', win: 'Just as planned.', lose: 'Hmm. Well played.', wow: 'Aha!'
  }
}
