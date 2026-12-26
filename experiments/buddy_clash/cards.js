// Buddy Cards V1. Snapshot of the standard Compendium's numbers, gameplay
// rarities and level-one text. Keep numbers explicit even when the pool changes.
// Only Type and strength are workshop tuning. Modes supply abilities on copies.
(() => {
  const portraits = "../../assets/ui/buddies/rumble_party/";
  const script = globalThis.document?.currentScript?.src;
  const base = script ? new URL(portraits, script).href : portraits;

  function buddy(id, number, name, rarity, type, strength, pinballText, flavorText) {
    return {
      schemaVersion: 1, id, number, name, rarity, finish: "standard",
      art: base + id + ".png", level: 1, pinballText, flavorText,
      game: { type, strength, abilityId: null, abilityText: "" }
    };
  }

  const starters = [
    buddy("chao", 8, "Chao", "Common", "Speed", 1,
      "Get a 3% score bonus on everything.",
      "First to the table. Last to leave."),
    buddy("orbot", 5, "Orbot", "Common", "Speed", 2,
      "Earn 25% more points for each half-turn of a spinner.",
      "Has a spreadsheet for this."),
    buddy("dreamcast", 47, "Dreamcast", "Epic", "Speed", 3,
      "Make fixed score bonuses 25% stronger. A 20% bonus becomes 25%.",
      "Someone left the game running."),
    buddy("froggy", 2, "Froggy", "Common", "Speed", 3,
      "Earn 20% more on lanes. Find Big fishing each Act. Playing as Big? Look for Froggy!",
      "Big saved a seat by the pond."),
    buddy("cyan_wisp", 25, "Cyan Wisp", "Common", "Speed", 4,
      "Each Ring Link gives you 1 extra second to keep your combo going.",
      "A flash of blue across the grass."),
    buddy("ricky", 17, "Ricky", "Common", "Speed", 5,
      "Your first Ring Link each Act earns 90 extra points.",
      "Hid an acorn under the deck."),

    buddy("chip", 43, "Chip", "Epic", "Fly", 1,
      "Once per run, Chip comes to the rescue when you lose your last Ball.",
      "Plays for chocolate."),
    buddy("cheese", 9, "Cheese", "Common", "Fly", 2,
      "Earn 20% more points when you clear a Bonus Rack.",
      "Always saves Chocola a seat."),
    buddy("hero_chaos", 45, "Hero Chaos Chao", "Epic", "Fly", 3,
      "Start each Act with a 6% score bonus. Lose a Ball and it drops to 2%.",
      "A halo makes a fine card holder."),
    buddy("orange_wisp", 13, "Orange Wisp", "Common", "Fly", 3,
      "The first spring you hit each Act gives you 12 charge. Keep any overflow for your next Special this Act.",
      "The clouds are only a pit stop."),
    buddy("wizard_chao", 33, "Magician Chao", "Rare", "Fly", 4,
      "Earn 25% more for finishing Bonus Racks, Switch Banks, Spinner Goals and Lane Sets.",
      "Pick a card. Any card."),
    buddy("flicky", 14, "Flicky", "Common", "Fly", 5,
      "Every 5 physical Rings give you 1 virtual Ring and 25 points.",
      "Sings a little louder after a win."),

    buddy("master_king_koco", 51, "Master King Koco", "Legendary", "Power", 1,
      "Bumpers start at +10%. Each Act you clear with this Buddy adds 5 percentage points, up to 35%.",
      "Brought a throne to the picnic."),
    buddy("cubot", 6, "Cubot", "Common", "Power", 2,
      "Hit 4 different floor or wall switches in one Act for 80 points. Each new group of 4 pays again.",
      "Folded Orbot’s spreadsheet."),
    buddy("blue_wisp", 12, "Blue Wisp", "Common", "Power", 3,
      "Finish a Drop Target Bank for 25% more points.",
      "Excellent at cutting the deck."),
    buddy("chocola", 23, "Chocola", "Common", "Power", 3,
      "Pick up a physical Ring for 30 extra points on your next bumper. Hold one bonus at a time.",
      "Two straws, one milkshake."),
    buddy("dark_chaos", 44, "Dark Chaos Chao", "Epic", "Power", 4,
      "Get an 8% score bonus. In Challenge, start each Act with one fewer Ball.",
      "Kept the seat in the shade."),
    buddy("koco", 18, "Koco", "Common", "Power", 5,
      "Finish a Lane Set for 25% more points.",
      "Windy day? Sit on the cards.")
  ];
  globalThis.ClashCards = Object.fromEntries(starters.map(card => [card.id, card]));
})();
