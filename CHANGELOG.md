# Changelog

## 3.1.1 (2026-12-28)

- Smoother frame rate: the path network now builds in smaller slices after login, /reload and zone changes
  (even smaller in combat), so it no longer causes stutter.
- In combat, the guide window no longer redraws every second; it only follows when you reach a waypoint and
  catches up once the fight ends.
- The arrow redraws its distance label only when the text changes.

## 3.1.0 (2026-12-28)

- Retail: the profession page of the welcome guide is replaced by "Full speed": skip cutscenes, sell junk and
  repair at merchants (hold Shift to keep either from happening), plus your War Mode state. The same switches
  are in the options. Trainer and talent switches no longer show on Retail.
- Max level: a character at the level cap no longer gets the guide. If a route is still unfinished, Ultima asks
  once whether you want to finish it; otherwise it turns itself off for that character. The minimap button or
  /ultima brings it back.
- Retail: no more empty dark boxes around player names on nameplates.

## 3.0.0 (2026-12-28)

- New: a Retail version (The War Within / Midnight, 12.1.7) as its own download, UltimaLevelingXP-Retail. It
  guides the main leveling flow from level 1 to 90: race start zones, the 10-80 zones and the 80-90 Midnight
  zones, with the same window, arrow, map markers and quest automation as on Forever. Your start zone is picked
  from where you stand. Talent and profession helpers are Forever-only and hidden on Retail.
- New look shared with the other Blackwellcode addons: blue accent, and an options window with a side rail,
  a page list and cards.
- Night Elves at level 12 and 13 (and any other level that falls between two routes) now get the next route
  above their level instead of "No route".

## 2.9.0 (2026-12-24)

- Starting a route with a character already partway through it now picks up where your quest log and finished
  quests say you are, instead of at the first step. This also
  applies to "Automatic for your level" and the dungeon route switch.
- Route, dungeon and zone travel each open matching windows beside the guide (title, one-line explanation,
  sections), with your current route marked. The toolbar now has eight buttons (back, skip, pause, route,
  dungeon, zone, options, fold); middle-click on the minimap button opens the last of these three windows you
  used, Shift-click or `/ultima arrow` toggles the arrow, and the welcome guide is in the options.
- Pause button: stops automation, the arrow, map pins and the step list for this character until you resume;
  your progress still counts. The same button resumes.
- Finished quest items: bag tooltips mark quest items whose quests are turned in, and while the bank is open
  a button above the Ultima window stores only those in your character bank. Other items are never touched,
  and nothing is sold or destroyed (option under Automation).
- Bank steps now name the items to deposit or withdraw instead of only saying "the following items". Deposit
  steps list only the items you carry (when you hold any), and page series read as one entry (e.g.
  "Green Hills of Stranglethorn - Page 1, 4, 6").
- Walking across zone borders now shows a "Go to <zone>" leg for every crossing (the arrow points to the
  crossing instead of straight at the destination) and a "Continue to your destination" leg when walking to a
  zone. Climbing and jump shortcuts (e.g. Menethil Harbor towards Dun Morogh) are no longer used as crossings.
- Travel to Tanaris now uses the boat between Riverglades and Steamwheedle Port (both directions, both
  factions).
- Walking directions bridge short gaps between known paths, giving you a followable line of waypoints instead
  of a single straight arrow.
- Cleaner panel: while travelling, it shows the current leg in large type with distance and time, the remaining
  legs below it, and no second "now" block; your route continues after you arrive. Repeated lines are removed,
  long route hints are cut to two lines with the full text on hover, and the accent colour marks only your
  current target while quest, NPC and item names share one highlight.
- Objectives you finish along the way now appear below the current step under "Along the way" instead of on
  top of it.
- Back button now works at the start of a route (returns to the last step of the route before) and also stops
  at bank, vendor and trainer steps so you can reread them.
- The XP line shows your XP per hour and time to the next level once two minutes of play have been measured.
- An empty window now says why (route data not loaded, quest data still loading, or no route chosen yet).
  Showing or hiding the window in combat now runs as soon as combat ends (press again to cancel), and the
  arrow's target check runs only while you follow a route.
- Options are regrouped into six pages (language and the welcome window under General, nameplates under
  Warnings, professions under Talents). `/ultima help` lists every command.

## 2.8.0 (2026-12-04)

- New navigation window: the new toolbar button, "Travel to a zone" in the route list or `/ultima travel` opens a
  window with one tile per zone, with tabs for Eastern Kingdoms and Kalimdor. Each tile shows the zone's level
  range and your faction's flight point there; zones are grouped into "For your level", higher, lower, and cities.
  Hover a tile to see the whole way there (flights, boats, zeppelins, Hearthstone); click it to start the
  navigation. A card on top shows the current destination with its legs and an "End navigation" button.
- Travel to any zone: `/ultima travel <zone>` guides you to the zone with arrow and window, using flights, boats and
  zeppelins of your faction, and ends by itself when you arrive. `/ultima travel off` stops it.
- Quests can be accepted in any order: quest givers of upcoming steps standing near you are accepted
  automatically too, not only the one of the current step.
- Dungeon tooltip is easier to read: yellow with a check mark = done, green ">" = in your quest log,
  red "!" = level too low, white "-" = still open.
- Hearthstone steps name the place ("Bind your Hearthstone in X"), and the use step names where your Hearthstone is
  actually bound. A "Hearth to X" step is skipped only when your Hearthstone is clearly bound somewhere else.
- When the route says to use your Hearthstone, the arrow turns into a Hearthstone button with its cooldown, and the
  Hearthstone icon in the window becomes clickable.
- Quest items in collect, use and equip lines show as an icon with the item tooltip; Shift- or Ctrl-click links it.
- Short quest description: accepted quests show the quest goal from your quest log under the first open line
  (option "Show what to do for each quest", on by default).
- Travel planner: walking between zones now follows real zone borders instead of a straight line, so it no longer
  sends you across a zone you cannot walk through.

## 2.7.0 (2026-11-30)

- Hints, side steps and optional steps meant for one class or race now show only for that class or race. Before,
  for example, a Paladin was told to save Liferoot for the Warrior-only Whirlwind Axe quest.
- Objective, turn-in and collect lines of quests your character can never get (another class's quest, the other
  faction's quest) are hidden instead of shown greyed out. Quests the route picks up later stay visible.
- Skyborne start zone: quests of the other faction are no longer offered.
- Hunters get the 40-40 Dustwallow Marsh route.
- Catch-up steps never lead into steps of another class, race or faction.
- A turn-in carried over from an earlier route no longer disappears because of another class's step.
- New dungeon picker: the gate button opens a window with one tile per dungeon, showing the dungeon's loading
  screen from the game, the minimum level of its quests and your progress (done, in your quest log). Dungeons
  you can start now come first, then the ones that need a higher level, each sorted by level. Hover a tile for
  every quest with its minimum level; quests above your level are shown in yellow. A running preparation is
  marked, and "Back to <route>" leaves it.
- Minimum quest levels for all dungeon preparations, from the quest database for WoW Forever.
- The route list and the new dungeon picker close when you click anywhere else, and with Escape.
- Each quest route now exists only once: the Classic duplicates are gone, the WoW Forever version stays.
  A character that was on a Classic duplicate continues with the WoW Forever route of the same name.
- The route list shows only the route type you chose: routes with dungeons appear only while "Dungeon routes"
  is on, and then instead of the plain routes.
- Dungeons whose quests are all handed in move to the end of their section.
- Dungeons whose open quests are all grey for you (little XP) get their own section, "Hardly worth it", based on
  the game's own grey limit.
- Level conditions of the route data are read correctly: a step marked "skip from level N" no longer waits until
  you reach level N, and steps meant only for higher levels no longer show up too early.
- Item count conditions such as "fewer than 20 water" were reversed; they now work as written.
- Group steps stay optional: they show a hint and you can skip them with > when you play alone.
- The hidden window no longer redraws every second; lost bonuses are still announced.
- More conditions of the route data work: "skip if you know this spell" no longer forces you to train it,
  Hearthstone steps are skipped while the Hearthstone is on cooldown, money and subzone conditions, and steps for
  the way without a dungeon. Steps meant only for other seasons, self-found or other XP rates are gone
  (1985 steps), and the first step of the Skyborne start route is back.
- A postponed turn-in is no longer forgotten when its step only briefly does not apply.
- Quests that were not offered are tried again after you hand in another quest, not only after a level up.
- With a catch-up step shown, > postpones the waiting turn-in instead of skipping it.
- "Reset this page" in the options only picks a new route if the route type really changed.
- Buff food is recognised in Russian, Korean and Chinese clients.
- Translated clients (German, French, Spanish, Portuguese, Chinese): travel steps that need knowledge the travel
  planner lacks (boat, tunnel, elevator, ...) now stay in the route, as in the English client. Before, the
  translated hint hid that knowledge and the planner could skip such a step.
- Quest chains come from the quest database for WoW Forever. Before, a chain read backwards from the route data
  could make a follow-up quest count as done (e.g. in Uldaman), so it silently disappeared.
- Buff and reputation conditions of the route data work: steps that need a buff or a reputation level wait for it,
  steps that only apply with or without a buff or reputation are shown or skipped accordingly. In combat, when the
  game hides these values, Ultima decides nothing.
- After a flight, only the flight step to the place you actually flew to counts as done. Before, any landing
  ticked off the first open flight step.
- After a loading screen, Ultima waits until your quest log is loaded before it skips or postpones anything.
  Quest objectives that are still loading no longer count as open.

## 2.6.0 (2026-11-21)

- Paths learn from you: Ultima remembers where you walk (account-wide) and uses those stretches for the dots
  and the arrow. Walk once straight across open ground and the next path takes that shortcut. Flights,
  boats, falls, swimming, ghost runs and teleports are not recorded. `/ultima trail` shows how much is stored,
  `/ultima trail reset` deletes it.
- Fewer detours: a path along known routes may now be at most 1.5 times the straight line plus 40 yards
  (before: plus 120). Where other routes cross the straight line, the straight line wins once the path is a
  quarter longer.
- Route data updated to the latest guide source: new flight points on Mount Hyjal, corrected dungeon zones for
  The Drowned City and Alcaz Prison, updated Dwarf/Gnome 1-14, Alliance 11-20 and Skyborne routes.

## 2.5.2 (2026-11-21)

- Hearthstone steps: if your Hearthstone is already set to the place the step names, the step counts as done
  (English client). Before, it only finished when you bound the Hearthstone during that very step.

## 2.5.1 (2026-11-17)

- Wailing Caverns (Alliance): Smart Drinks is only asked for once you have handed in Raptor Horns; Mebok does
  not offer it before. Without Raptor Horns the dungeon list counts 4 quests and the preparation no longer
  waits at Mebok.

## 2.5.0 (2026-11-17)

- New dungeon preparation for Alliance: Wailing Caverns (Trouble at the Docks, Smart Drinks, Deviate Hides,
  Deviate Eradication, The Glowing Shard), listed after The Deadmines. Every quest is checked to exist for
  the Alliance.
- Riverglades is complete: routes that pull in shared guide parts now contain them (Alliance 38-40 Riverglades
  went from 3 to 181 steps, 42-44 from 4 to 111; also Horde Riverglades and some dungeon routes).
- Route data: class and item notes no longer break step conditions; routes with several follow-up routes
  keep all of them (e.g. Loch Modan leads humans to Westfall); NPC ids no longer show in names and targets.
- Steps where you accept and hand in the same quest, and optional steps, are no longer skipped by mistake;
  dungeon preparation no longer waits for quests of another class.
- Circular waypoint paths start at the right point; side steps stay visible without unlocking earlier
  main steps.
- Route data updated to the latest guide source: new zone Riverglades (Alliance 38-40 and 42-44, Horde
  40-42 and 43-44), new Horde dungeon preparations The Drowned City and Krol'dok Stronghold, reworked
  routes from level 38 to 50, flight points Rog'mar and Farhold Keep.
- Steps for content that does not exist yet on WoW Forever (phase 5, before Naxxramas) are left out.
- Routes for one class or race (e.g. the Hunter route 21-23 Ashenvale/Stonetalon) are only offered to that
  class or race.
- Zephras Isle (levels 1-13): waypoints work again; their map was read as a coordinate.
- Steps that run alongside the main step, or stay pinned, no longer disappear after the first refresh.
- Postponed turn-ins: they come back when you return to their route after a bonus route, and an abandoned
  quest no longer blocks the route.
- Quest progress markers on nameplates and the target frame show again (Questie).
- Ferries: once you reach the dock, the arrow no longer points back to it while the ship sails.
- Restarting a dungeon preparation shows the flight again; the talent card no longer claims early points
  below level 10; the route button switches from the dungeon list to the route list.
- Talents: at the respec level the automatic build choice stays on its build and asks you to respec; builds
  that start at point 6 no longer mark the first 5 points as wrong.
- After a route data update, saved step progress of a changed route is reset instead of pointing at the
  wrong steps (quests you have done are still recognized).
- Travel: flights are only suggested over flight points you know (connecting flights need every stop);
  on a mount the planner uses your riding speed.
- The arrow finds your corpse when it lies in another zone than the graveyard; map pins keep up with your
  progress even when the arrow is hidden.
- Food tile ignores cooking recipes; the dungeon hint counts dungeon quests filed under the zone.
- Waypoint chains (e.g. Ashenvale to Ratchet): a waypoint you passed stays passed. Before, leaving its radius
  sent the arrow back to it, so you ran back and forth at the zone border.
- The arrow shows distance and walking time to the goal along the whole path, not just to the next waypoint.
- Quest giver check: when one step has quests from several NPCs, talking to one of them no longer marks the
  other NPCs' quests as "not offered".
- Dungeon preparation keeps the whole journey (flight, walk, flight point) instead of jumping to the last
  leg. Skip works right away; a skipped quest is collected at the end.
- Back really shows the previous step until you click Skip.
- Postponed turn-ins move with you to the next route: once the quest is done, the turn-in shows up
  there, until you hand it in.
- Optional turn-ins from the route source are handed in when ready and no longer ignored.
- Travel planner: only ferries of your own faction; an old flight destination no longer starts a flight to
  the wrong place; Hearthstone followed by a flight shows both legs; Hearthstone works in non-English
  clients after you visited a flight master; no "Crossing" without a ferry.
- Nameplates: checks protected values before using them, follows the on/off switch on the target frame
  too, redraws after combat.
- The big step line keeps its size after loading screens; long distances fit their column; the travel
  line no longer runs into the next mark; the layout follows the bonus tiles during combat.
- Route type in the options switches the route at once; changing the language says when /reload is needed.
- Welcome window: the first page no longer overlaps (the window grows for longer texts), hiding the whole
  interface no longer counts as seen, and it opens in front of the options window.
- Talents: a missing talent counts once, not per rank; a stored build that no longer exists falls back to
  automatic; the talent card stays on screen.
- Errors caught by Ultima are also passed to the game's error handler (BugSack).

## 2.4.2 (2026-11-15)

- The navigation arrow shows the house colours: orange on the way, green when you are close. Its texture
  still carried the old turquoise, and the colour on top mixed with it since 2.3.0.

## 2.4.1 (2026-11-14)

- Sleeping bag quest chain no longer reports itself finished halfway: its steps follow one another and are
  never skipped or postponed.
- Quest chains: if a later part of a chain is in your quest log or done, Ultima counts the earlier parts as
  done too and continues where you are in the chain (for example The Defias Brotherhood).
- The arrow skips places where nothing is left to do: if you already have the quest from the first quest
  giver of a step, it leads straight to the next one.
- Dungeon preparation now ends as soon as every quest for the dungeon is in your quest log, then Ultima goes
  back to your leveling route. Quests you skipped still count as missing and Ultima leads you to them.
- Loot instantly: with auto loot on, Ultima picks up everything at once when the loot opens. On by default,
  switch it off in the options under Automation.
- Steps with two quest givers in two places (dungeon preparation, e.g. Shoni and Wilder in Stormwind) now
  name the right person for each waypoint instead of always the first one.
- Quest automation also works with quest givers that show the old greeting list when the game does not
  know a quest's name yet: Ultima then uses the name from its route data.
- Quest automation keeps a short log of its last decisions in the saved data, to find out why it did or
  did not act at a quest giver.
- During a flight the arrow shows the flight and its destination, and the map shows no path back to the
  flight master. Before, the travel planner kept suggesting the flight master the whole flight long.

## 2.4.0 (2026-11-12)

- Everything by button, no commands needed: the window has eight buttons (back, skip, choose route,
  prepare a dungeon, arrow on/off, options, help, fold), each with a tooltip that says what it does.
  They are real buttons now: tiles in a toolbar at the bottom of the window, grouped by purpose, with
  hover, pressed and on states. Options, talent card and the welcome guide use the same buttons. The
  help button opens the welcome guide, which shows every button with its symbol, name and purpose.
- More symbols in the window: every step and action line starts with its symbol (accept, turn in, kill,
  collect, travel ...), the status strip shows the bonus icons, travel legs show boat, flight or Hearthstone.
- Prepare a dungeon: with the gate button pick a dungeon and Ultima collects every quest
  for it, leads you through the dungeon and to the turn-ins, then goes back to your leveling route. The list
  shows how many of the dungeon's quests you have done; hover a dungeon for its quests. "Back to <route>"
  leaves the preparation at any time. Travel legs to quests you already finished are left out.
- Welcome window on the first start of each character, four short pages: a sketch of the window with
  numbered parts and the main features, all buttons explained, your route (professions, dungeons) and the helpers (automation,
  travel planner, arrow, hints, map and nameplate markers, talents). Every switch applies at once.
  Reopen it with the help button.
- Professions along the route, per character: switch off First Aid, Cooking or Fishing and Ultima leaves
  out the trainer visits and skill-up steps and follows the route as if you never learned the profession.
  Quests stay in. Also in the options under Professions.
- Route steps are skipped with a right-click; the tooltip now says so.
- Sleeping bag quest chain: starting it from the status strip no longer ends it at once. A second start
  resumed at the step where you left off; if that quest was not in your log, the chain counted as finished
  and Ultima went straight back to your route. Now every start follows your quest log.
- Sleeping bag quest chain: every stop now has a waypoint (the camp and the Mound of Dirt in Stonetalon, the
  dam in Loch Modan, the ramp at the wall in Hillsbrad), and the Westfall and Barrens spots are more precise.
  The arrow no longer says "At your destination" anywhere in the world.
- Mound of Dirt hint corrected: it lies on the ledge north of the camp, not east of it.
- Steps that only name a zone no longer count as reached while you are outside that zone, so the
  "Nobody here?" hint no longer appears there.
- The arrow hides its empty dial when there is no target.

## 2.3.0 (2026-11-12)

- New look: graphite panel with hairlines instead of rounded cards, Barlow type (shipped with the addon,
  SIL Open Font License), one orange accent that marks what is next.
- Route progress is a rail of ticks on the left edge of the panel; the orange mark sits on your current step.
- The current step reads as one large sentence with distance and walking time as figures on the right;
  further actions show their verb in a column of their own.
- Bonus tiles became a quiet status strip: label above, value below, a word in orange when you can act.
- The arrow sits on a round graphite dial with an orange arrowhead, distance large, time small below it.
- Options window and talent card follow the same style. Labels use sentence case instead of capitals.
- Russian uses the game's Cyrillic font, Korean and Chinese the client font.

## 2.2.3 (2026-11-12)

- An error in one part of the addon no longer stops the others from reacting to the same event; it is
  shown once in chat (and in BugSack) instead.
- The XP and route bars stop updating every frame once they reach their value; the path network builder
  switches itself off when it is done.
- Quest log changes of group members no longer trigger a route update.
- Quest markers read Questie through a checked adapter: an unsupported Questie version switches the
  markers off and `/ultima status` names the reason. If EllesmereUI nameplates change their layout, the
  markers fall back to the standard nameplates.
- Language options say which client languages still lack route hints or NPC names.
- German: "Gegenstand" and "Lager" instead of English terms.

## 2.2.2 (2026-11-11)

- Author name is now Blackwell Code (addon list, license).
- Download link for the latest version: `UltimaLevelingXP.zip` on the Releases page.
- GitHub forms for bug reports, wrong route steps and ideas.

## 2.2.1 (2026-11-11)

- Path dots and arrow: no more long detours. A path is only used when it is at most 1.5 times the
  straight line; short distances are walked directly.
- The path starts where it is shortest from your position, not at the nearest point behind you.
- Walking paths of different routes that come close are connected, so the network finds more direct ways.
- The path follows you: it is recalculated from your position when you leave it or move on.
- Even spacing of the path dots, recorded zigzags smoothed out.

## 2.2.0 (2026-11-11) - first public release

- Leveling talents: target ranks and the next point in the talent window, a card with build choice
  and the next points, chat reminder for free talent points, option page "Talents", `/ultima talents`.
- Profession checks: steps that ask you to raise a profession are skipped when your skill is already
  high enough.
- Buff food in the bags is detected in every client language.
- Horde: Swamp of Sorrows route no longer offered above its level.
- Options with 8 pages, automatic scaling by resolution, options reachable from the minimap button
  and the window.
- Interface in 10 languages, following the game client unless chosen otherwise.
- Route logic reworked: no more stuck steps, deferred turn-ins, previous route first, travel planner
  with known flight paths and Hearthstone, floor hints.
