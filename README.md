# Superhuman: Realistic Flight, Telekinesis & Laser Eyes

[![Watch the Superhuman teaser](images/banner.jpg)](https://youtu.be/M3gLQksyoh0)

**▶ [Watch the teaser](https://youtu.be/M3gLQksyoh0)** (1:20)

**What if the powers were real?**
A body with weight. A turn you lean into. One punch that throws somebody across downtown, and you are already in the air to hit them again before they fall.

Superhuman gives Jason and Lucia real superpowers. You fly at up to 450 m/s, about 1,000 mph. You move people, cars and airliners with your mind. You cut steel with your eyes. Each power has its own movement, its own sound and its own effect on the street below. No menu, no spawn list: everything is on a button, and one power flows into the next.

## Built to feel real

- A hover and six speeds, 42 to 450 m/s. Each step up is one press, so you decide how fast it gets.
- **The body has mass.** It leans into a turn and stays steady through it, picks up speed with weight behind it, and digs in to brake.
- **Over 1,300 custom animations**, with separate sets for Jason and Lucia. She doesn't fly like him.
- You land the way you came in: a soft step, a run, a skid, a roll, or one knee and a cracked road.
- Fly straight at a wall. You turn in the air, hit it feet first, break pieces off it and kick away.
- Lamp posts, signs and the edges of arches are dodged for you, so you can look at the city.
- Keep going into the sea. Under water you do up to 120 m/s, with bubbles and movements of its own.

## Things to do in your first ten minutes

- **Lift a parking lot.** Up to two cars, four people and six objects hang in the air at once. Throw them, or close your hand and watch doors, hood and glass come off.
- **Take a helicopter without landing.** Catch up, press one button, open the door, throw the pilot out and sit down. It keeps flying. Fly back out whenever you like.
- **Stop bullets.** They hang in front of your palm. Send them back.
- **Outrun traffic.** On foot, no flight needed: up to 118 m/s, blue lightning behind you, the world in slow motion. It works on water and up the side of a tower.
- **Take someone by the throat.** One hand, their feet off the ground. Fly on with them, hit them with the free fist, or throw them.
- **Fight across the whole sky.** An uppercut from the ground sends them up. Fly after them, hit them again before they fall, and again, then spike them back into the asphalt.
- **Burn a line down the street.** The laser reaches 400 m. It cuts doors off, starts fires and brings down an airliner.
- **Drop somebody. Then catch them.** People who fall, burn or drown can be taken in both arms and set back on their feet.
- **Hit the ground.** Hold the button longer and the wave throws whole cars.

**The street reacts.** Drivers brake and honk, people turn and duck, windows burst and car alarms go off when you pass too fast.

## Try these combos

- Throw a car and keep the laser on it.
- Throw anything, then press throw again at once: a thunderclap drives it on.
- Grab an enemy and fly into a wall. No extra button.
- Come in low and shallow, push the stick forward, and flight turns into the run.

## It stays out of the way

The powers live in the air. With your feet on the ground, triggers and bumpers belong to the game again, so driving, shooting and missions keep their usual buttons. Mission characters can't be picked up, to protect the story.

## Controls: gamepad / keyboard

**From the ground**
- Take off: **A** twice, hold the second / **Space** twice, hold the second, or **K**
- Speed run: **L3** twice, hold the second, stick forward / **Left Ctrl** twice, hold the second, and **W**
- Uppercut: hold **B** next to someone, bare hands / **R**

**In the air**
- Up, down: **A**, **B** / **Space**, **Left Ctrl**
- Land: keep holding **B** / **Left Ctrl** at the ground. A short press only takes you lower, and your powers stay on
- Next speed: **L3** / **Left Shift**
- Brake: stick back / **S**
- Telekinesis: hold **LT** / hold **right mouse**
- Throw what you hold: **RT** / **left mouse**
- Crush what you hold: press and hold the **right stick** / **C**
- Shield, with empty hands, hovering: press and hold the **right stick** / **C**. Send the bullets back with **RT** / **left mouse**
- Thunderclap, with empty hands: **RT** / **left mouse**
- Laser: hold **RB** / **Q**
- Grab: **LB**, tap for the neck, hold for both arms / **G**
- Punch: **X** / **F**
- Ground slam, below 14 m: **Y** / **Z**
- Board a vehicle you are looking at: **Y** / **Z**. Fly out: **A** twice, hold the second / **K**

## Install

1. Close the game and back up your saves.
2. Install [VISE](https://github.com/letilav0/VISE) 0.9.10 with its `vise-luau` and `vise-vfs` parts.
3. Copy `packages` and `mods` from the archive into the folder with the game's .exe and merge them.
4. Start the game, go outside, press jump twice and hold.

**Update:** delete `packages\control_powers`, then install again.
**Remove:** delete `packages\control_powers`, and in `mods\stream\addon` every `cpw_*.zcd` and `cpl_part.zcd`.

## Good to know

- Single player only.
- Made on Vodka Continued with VISE 0.9.10. Newer VISE and other ports are untested, so please press "Did it work?" and tell us.
- With the native renderer switched on, no VISE mods load, this one included.
- No menu and no button remapping yet.
- There is some blood.
- Don't combine it with another flight or superpower mod: both would steer the same body.
- Mods with a lot of custom animations may take the slots this one needs.
- On weaker PCs the top speeds over downtown can stutter.
- This is an early release. You will meet an odd transition now and then. Tell us where you were, what you pressed and what you saw.

**You take off but the character stays stiff?** The animations were not found. Check `vise-vfs` and the `cpw_*.zcd` files, then restart the game.

## Credits

VISE by letilav0. Ground marks and dust follow Riptide and Kerosene (MIT). Most animations start from motions made with NVIDIA Kimodo and are rebuilt by our own tools. All sounds are synthesised for this mod, with no third-party recordings.

Made with the help of AI, played and judged by a human.

Free to play and to film. Please don't reupload it, claim it as yours or take its animations, sounds or scripts for other mods. Want to use something? Ask first.

Not affiliated with Rockstar Games or Take-Two.

## Download

**Get the archive from the Releases page** of this repository. The scripts in `src` are the ones inside that archive, there to be read: on their own they don't run, the animations and sounds are only in the archive.

The source is open to look at, not to reuse: see `LICENSE.txt`. Want to use something? Ask first.

Found a bug? Open an issue and paste the lines of `vise.log` that contain `control:`. Please don't post the whole log: it holds folder names of your PC.

## Screenshots

![Laser eyes at full speed. The airliner loses.](images/01-laser-airliner.jpg)
![One hand on the throat, the other already swinging.](images/02-throat-grab.jpg)
![Downtown at sunset, one press per speed.](images/03-sunset-flight.jpg)
![Two cars in the air. Close your hand and the doors come off.](images/04-car-crush.jpg)
![They are still flying. So are you.](images/05-air-chase.jpg)
![On foot, 118 m/s, the world in slow motion.](images/06-lightning-run.jpg)
![Lucia sends him across the bay.](images/07-lucia-long-hit.jpg)
![Open the door in mid-air and take the pilot's seat.](images/08-midair-boarding.jpg)
