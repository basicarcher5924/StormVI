# StormVI

**Hurricanes and dynamic weather for GTA VI**

<img src="docs/warning.png" width="260" alt="Full-screen hurricane warning on the phone: category 5, arrival time, wind, eye and heading">

*Preview drawn from the mod's own code, not a game screenshot.*

Lua mod for GTA VI (Xbox 1.0.2.1) on PC with VODKA. More weather variety, random storms, and hurricanes you can feel that
do damage by category. It changes no game files.

**Download:** get `stormvi-en.zip` from this repository's **Releases** page. Don't use GitHub's green *Code > Download ZIP*
button: that one can't be installed from the game's menu. There is also a Spanish edition (`stormvi-es.zip`).

## Hurricanes

A hurricane is a point that crosses the map at 10 m/s, with an eye 600 m in radius and a wall that reaches 3 km. It is born
4.8 km from you, over the sea when possible. If you stay put and it doesn't turn: 3 minutes to arrive, 10 minutes of
hurricane (4 of wall, 2 of eye, 4 of the other wall with the wind reversed), then about 3 minutes moving away.

- **It changes course** by 20 to 65 degrees. It may pass beside you, or come back. A phone message tells you.
- **You can escape it:** what you feel depends on how far you are from the eye.
- **At sea** it gets stronger: with its eye over water it goes up one category in about 5 minutes, and can go up two. It
  brings storm surge, bigger waves and waterspouts (experimental, category 2 and up), and boats drift. While you ride a boat
  or jet ski, waves stay below a limit and the mod softens big jumps.
- **During a story mission it pauses**, and picks up in the same phase when the mission ends.

| Category | Real wind | What happens |
|---|---|---|
| 1 | 119 to 153 km/h (74 to 95 mph) | Bags, boxes and cones move. Walking is hard. |
| 2 | 154 to 177 km/h (96 to 110 mph) | More objects and shoves. The odd car window breaks. |
| 3 | 178 to 208 km/h (111 to 129 mph) | Broken windows, people fall, gusts nudge cars. It can hurt you. |
| 4 | 209 to 251 km/h (130 to 156 mph) | Cars slide with each gust and can flip. Signs and poles come loose. |
| 5 | 252 km/h or more (157 mph or more) | The wind drags cars and objects, and can kill you after about five minutes outside. |

- **Indoors** nothing happens to you, and behind a wall that blocks the wind, much less.
- **Your car** gets pushed too with you in it, parked or driving.
- **Helicopters and planes** don't move while parked, so they stay on rooftops, and you can speed up and take off normally.
  A few seconds into the flight sideways turbulence starts. It never pushes you down or slows you.
- **Flying objects** are only the ones already in the street. The mod creates none. If your street has no loose objects,
  nothing will fly.

## Phone

- A **Weather** message shows at the bottom right when a hurricane is announced. It doesn't stop the game.

  ![Phone message: hurricane warning, category 5, arrives in 3 minutes](docs/message.png)

- Open the phone to see the full **hurricane warning**. Close it with A, B, Enter or Backspace.
- The Weather app shows the hurricane, its phases by time, its wind, where its eye is and where it's heading.
- Temperature and wind use your own game units.

## Install or update

1. Install [ViceHook](https://github.com/0x000NULL/vicehook/releases) **0.31.0 or later**: extract its zip and run
   `install.bat`. When it asks about the menu, type `v` (ViceMenu).
2. Download `stormvi-en.zip` from **Releases**. Leave it in Downloads without extracting it. In the game press **F4**, open **Mods > Install
   from a zip** and pick it.
3. In the same menu open **Lua mods > StormVI**.

ViceHook and VISE can't be installed at the same time: the game closes.

To try it quickly, pick a category and choose **Start a hurricane**. **Skip to the next phase** takes you straight to the wall
or the eye.

## Settings

| Setting | Options |
|---|---|
| Weather pace | Slow, Normal, Fast |
| Storms | Never, Few, Normal, Many |
| Time between hurricanes | Never, **Every 20 to 50 min**, Every 1 to 2 hours, Every 3 to 6 hours. Minutes played, from when one leaves until the next is announced |
| Hurricane damage | Realistic, Light, None |
| Hurricanes can hurt you | Yes / No |
| Break shop windows (experimental) | Yes / No. Uses small, invisible, silent explosions away from you |
| Hurricane course changes | Never, Normal, Many |
| Storm surge | Yes / No. Moves all the water on the map at once |
| Waterspouts (experimental) | Yes / No |
| Hurricane on the map | Yes / No |
| Wet ground and spray | Yes / No |
| Extra mist behind your car | Yes / No. Turn it off if it looks like smoke |
| Wind sound | Yes / No |
| Extreme wind and waves | Yes / No |
| Phone messages | Yes / No |
| Wind units | Same as the game, km/h, mph |

## If something fails

- Look in `ViceHook.log` in the mods folder: what doesn't work shows as `doesn't work here` or `error in`.
- If the game stutters in category 4 or 5, set **Hurricane damage** to Light.
- The mod usually notices a mission within seconds. In very long saves it can take up to 45, to avoid stutter.
- Don't use ViceMenu's "Keep this weather" or another weather mod at the same time.

## Suggestions

To suggest a change, open an issue in the **Issues** tab. Suggestions are welcome, but please don't modify the mod or
re-upload it anywhere else.

StormVI is an unofficial fan mod. It is not affiliated with or endorsed by Rockstar Games or Take-Two Interactive.
