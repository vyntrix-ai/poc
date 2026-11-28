# Building a screen in passes



Do not emit a finished screen in one go. Build it outside-in in visible passes,

rebuilding after each one.



Builds are cheap ΓÇö a full screen compiles in about a second ΓÇö so the cost of

this is close to zero, and it buys three things:



- **Structural mistakes surface while they are cheap.** Sizing errors are the

  expensive kind, and they are visible in the first pass, before any detail has

  been written on top of them.

- **Anyone watching can see the direction.** A wireframe after ten seconds says

  more about where you are heading than ten minutes of silence.

- **They can redirect you mid-build**, instead of discovering at the end that

  the whole shape was wrong.



## Pass 1: the wireframe



Lay out every region as an empty filled box, roughly the size it will end up.

No text, no art, no detail ΓÇö the same thing apps show as a loading skeleton.



```xml

<LayoutComponent width="390" height="844" styleId="0:2" name="Screen" id="0:1">

    <LayoutComponentStyle layoutWidthScaleType="fill" layoutHeightScaleType="fill"

                          flexDirectionValue="column"

                          gapVertical="12" gapVerticalUnitsValue="points"

                          paddingLeft="16" paddingLeftUnitsValue="points"

                          paddingRight="16" paddingRightUnitsValue="points"

                          paddingTop="16" paddingTopUnitsValue="points"

                          name="Screen Style" id="0:2"/>



    <LayoutComponent height="180" styleId="0:4" name="Header" id="0:3">

        <LayoutComponentStyle layoutWidthScaleType="fill" layoutHeightScaleType="fixed"

                              name="Header Style" id="0:4"/>

        <Fill name="Fill"><SolidColor colorValue="FF1E2430" name="C"/></Fill>

    </LayoutComponent>



    <LayoutComponent height="122" styleId="0:6" name="Hourly" id="0:5">

        <LayoutComponentStyle layoutWidthScaleType="fill" layoutHeightScaleType="fixed"

                              name="Hourly Style" id="0:6"/>

        <Fill name="Fill"><SolidColor colorValue="FF1E2430" name="C"/></Fill>

    </LayoutComponent>



    <LayoutComponent height="280" styleId="0:8" name="Forecast" id="0:7">

        <LayoutComponentStyle layoutWidthScaleType="fill" layoutHeightScaleType="fixed"

                              name="Forecast Style" id="0:8"/>

        <Fill name="Fill"><SolidColor colorValue="FF1E2430" name="C"/></Fill>

    </LayoutComponent>

</LayoutComponent>

```



That renders as three grey blocks in the right places ΓÇö which is exactly what

it should look like.



**Give every wireframe box a `Fill`.** An empty box with no fill draws nothing,

so a wireframe without fills renders a blank screen and the pass is wasted.



**Do not leave a box `hug` in this pass.** A `hug` box with no children has zero

size and vanishes. Either size it `fixed`/`fill` now, or give it a placeholder

child.



## Keep it from thrashing



Every later pass adds content *inside* boxes that already exist. If a box's

size comes from its own style, adding content to it changes nothing on screen ΓÇö

the wireframe stays put and detail appears within it.



**So decide the sizing model in pass 1 and do not change it.** Switching a box

from `fixed` to `hug` in a later pass re-lays out everything around it, and the

screen jumps.



Where the content genuinely has to determine the size, use `hug` from the

start and accept that box growing once, when its content lands. That is one

honest movement, not a cascade.



## Later passes



Work down the tree, one region at a time:



1. wireframe ΓÇö every region, sized and filled

2. structure within each region ΓÇö rows, cells, nested boxes

3. text and real content

4. art and detail



Finish a region before starting the next. Half of every region is worse to look

at, and worse to redirect, than all of one and none of the next.



**Art comes from `rive illustrate`, not from hand-placed vertices.** Anything

beyond simple geometry (an illustration, a character, a detailed icon) is

generated and converted to editable shapes; point `--out` at the project so

the preview redraws while it streams. Simple shapes and objects (bars, dials,

dividers, a star, an icon of a few shapes) stay hand-authored. Each call costs

agent credits from the workspace the command names, so whenever you use it,

tell the user the art came from Quiver and cost agent credits from that

workspace, and say which art you drew by hand. With no workspace to bill or no

credits left, draw a

simpler version by hand, and tell the user that a high-quality illustration

needs a plan with agent credits, with the upgrade link the command printed.

See [drawing.md](drawing.md#generating-art-instead-of-importing-it).



## Patch, do not regenerate



Edit the file in place. Rewriting the whole document each pass costs as much as

writing it several times over, and re-emitting a large tree is how closing tags

get lost.



**Write the markup yourself. Do not write a program that writes it.** A Python

or JavaScript script, or a shell loop, that prints a `.rml` file writes the

whole file again on every run. Each run drops what the file gained since the

last one:



- the ids that `rive push` wrote into it. Without them the

  next push deletes every object in the Rive file and creates it again. See

  [push.md](push.md#keep-the-ids-in-scenerml).

- the changes made in the Rive Editor and brought down with `rive pull`

- the changes a teammate or another agent made in the markup



The script also becomes a second source. The Editor cannot edit it, and the

next person has to learn that the markup is not the place to edit.



This holds for a first draft, and for a screen with many parts that look

alike. The format repeats things for you:



| The screen has | Write |

|---|---|

| one card, tile or row many times, each with its own text and colours | one component artboard and a list. See [data.md](data.md#lists-and-repeated-artboards) |

| one control in a few places | one component artboard, placed where it is needed, with its values set at each place. See [data.md](data.md#stateful-components-per-instance-data) |

| a few objects that differ in one or two values | the element, copied, with those values changed and a new `id` or none |



Do not move the screen into a Luau or AnimaScript script to avoid writing

markup. A designer cannot edit a screen that a script draws. See

[README.md](README.md#use-each-for-what-it-is-good-at).



A script may still compute data that nobody edits by hand: the vertices,

triangles and weights of a mesh ([rigging.md](rigging.md#mesh-craft)), or a

packed byte string. Put the result into the one element it belongs to and leave

the rest of the file as it is. Scripts that convert images, fonts or audio, and

scripts that test the build, do not write markup, so this rule does not cover

them.



Expect the file to change under you on the first `rive push`:

`rive` writes an `id=` onto every element that had none, and adds any

`AnyState` or `ExitState` a layer left out, so the ids survive the next rebuild

and the next push. `--verify`, `--publish` and `--screenshot` write nothing back.

That first diff touches nearly every line and is worth its own commit; after it,

a push only adds ids for markup you just wrote.



### A project that already has such a script



Retire the script before you add anything. Do not run it again and do not

extend it.



1. Take the `.rml` files as they are now. From here they are the source. If

   `.gitignore` lists them, remove that line. Commit them.

2. Record what the project is now: a `--screenshot` of each state you can

   reach, and the names of its artboards from

   `rive inspect . --json | jq '[..|objects|select(.type=="Artboard")|.name]'`.

3. Signed in, put the files into the form the Rive Editor writes: one object on

   a line, and an id on every object. They are then easy to read, and a later

   `rive pull` shows as a small diff.



   ```bash

   rive . --rev=build/rt.rev                    # an Editor file; this also writes ids into the .rml files

   rive create /tmp/rt --from-rev=build/rt.rev  # that file, written out as a new project

   ```



   Copy the `.rml` files from `/tmp/rt` over your own, and keep your own

   `rive.yaml`, scripts, images and fonts. Each `.rml` file is there under the

   name and folder it has in your project. The copies differ from your files

   in four ways:



   - `rive create` may write an asset or a script at another path and point

     `file=` there. Set each `file=` back to your own path.

   - Whatever was inline in the markup is now a file beside it: script and

     shader source, and an asset's bytes. Copy those files too.

   - Whatever `excludeFromRev` drops is missing. Comment `excludeFromRev` out

     in `rive.yaml` before the two commands, and put it back after.

   - XML comments are not kept. Move the ones you still need into the README

     first.



   Not signed in: leave this step for later and go on.

4. Take the same screenshots again with `--compare=<the earlier png>`. Each

   should report 0 pixels different, and the artboard names should be the

   ones from step 2.

5. Delete the script. Remove every line in the README, `AGENTS.md` or other

   notes that says a file is written by it or tells the reader to edit it.

6. Commit that alone. Then make your change in the markup.



## Check every pass



After each pass, in order:



```bash

rive <dir> --verify                       # did it still parse and compile?

rive <dir> --screenshot=build/pass2.png   # what does it look like now?

rive inspect <dir> --json | jq '[..|objects]|length'

```



`--verify` also prints warnings, such as `dense-keys` for a track keyed on

every frame. The build still succeeds, but fix them before the next pass: each

one shows at runtime or costs the next person who edits the file.



`--screenshot` is local and needs no session, like `--verify` and `--test`.

Of those three, none requires `rive login`; `--publish` does, because

it signs through the API, and so does `--rev`.



### What each one actually proves



The three checks answer different questions, and the gap between them is where

silent failures live:



| | Answers | Blind to |

|---|---|---|

| `--verify` | does it compile, and would the `.riv` load? | anything that only shows when the scene runs or renders |

| `--test` | do the scripts behave? | everything with no `Tests` script |

| `--screenshot` | does it look right? | nothing visual ΓÇö this is the backstop |



`--verify` builds the `.riv` in memory and reads it back through the importer

before reporting success, so a file that would fail to load is a build failure

rather than something the next tool discovers. It still writes nothing and

still needs no session. If it reports



```

the built riv could not be re-imported; it would fail to load at runtime

```



the document compiled but does not survive the round trip, and no `.riv` is

written. Read the errors above that line first: a property carrying a value the

runtime has no case for is the usual cause, and those are reported by name. If

nothing above it names an object, it is worth reporting as a tool bug.



**`inspect` shows the RML you authored, not the `.riv` that was written.**

The tree it prints is the parsed document, so anything the exporter drops on the

way out is still there in full ΓÇö correct ids, correct nesting, `problems` empty.

Three separate export gaps have been found this way, each one authorable,

clean through every static check, and inert at runtime. When something is wired

correctly and still does nothing, "it is in `inspect`" is not evidence that it

shipped; render it, or look in the bytes:



```bash

rive <dir> --publish

strings -n 3 build/<name>.riv | grep -c "MyEventName"

```



**The screenshot is still the one that finds real defects.** `--verify` and

`inspect` are structural hygiene ΓÇö they will both pass a screen with an

invisible shape, a collapsed icon or text in the wrong place. Neither has ever

caught an appearance bug, because neither looks at one. Do not treat a clean

pair as evidence the pass worked.



Nor does `--verify` run anything. A Luau script that type-checks can still throw

on its first call, and a `require` that resolves at check time can still fail to

resolve at run time ΓÇö both compile clean and do nothing. Scripts need `--test`

or a render before you believe them.



`--screenshot` resolves its path against the **current directory**, not the

project directory, and a missing directory fails with only

`screenshot failed: <path>`. Create the directory first, or write somewhere

that exists.



The object count must go **up** every pass. If it drops, an edit truncated the

tree.



**Some passes are invisible, and that is fine.** A pass that adds a state

machine can add a hundred objects and change the screenshot not at all ΓÇö states,

listeners and transitions do nothing until something is clicked, and an idle

animation is at its resting value on frame 0. For those passes the object count

and a `jq` readback are the evidence; use `--advance=<N>` to see an animation and

the viewer to see interaction.



That check matters more than it looks. A dropped closing tag can leave a

document that parses to nothing ΓÇö and while both commands now report the parse

error, an empty file is otherwise indistinguishable from a clean one. The

object count is what tells you the difference between "nothing is wrong" and

"nothing is there".



Also worth asserting as you go:



```bash

# every layout box still has its style linked

rive inspect <dir> --json | jq '[..|objects|select((.type//"")=="LayoutComponent" and .styleId==null)]|length'

```



Anything other than `0` means a box was added without its

`LayoutComponentStyle`, and it will not lay out the way you wrote it.



## Prove the interaction works



Structure is not behaviour. A state machine that builds, inspects clean and

reads back correctly with `jq` can still be wired so that nothing happens, or

so that it happens exactly once. Two flags let you check without a human:



```bash

rive <dir> --screenshot=rest.png

rive <dir> --screenshot=on.png    --pointer=click@120,60 --advance=20

rive <dir> --screenshot=off.png   --pointer=click@120,60 --pointer=move@400,400 \

                                  --pointer=click@120,60 --advance=20

```



Coordinates are in **artboard space**, not window pixels. `click` is a move, a

press and a release with a frame between each, because a state machine only

sees a gesture when it next runs. The trailing `--advance` then steps whatever

settling the resulting transition needs before the capture ΓÇö and it counts

from *after* the gestures, not from scene time zero.



**An advance steps where you put it.** `--advance` is an interaction like the

gestures, so one before a click runs an intro first, and one between two

clicks lets the first one's transition land before the second. It takes

frames, or a time in seconds or milliseconds:



```bash

rive <dir> --screenshot=ready.png --advance=1s --pointer=click@120,60 --advance=20

```



**`--advance=N` is N/60 seconds into the animation.** The first frame

advances by zero, as a runtime's does, which enters each layer's first state

at the `--viewport` size. With no `--advance` the capture is the timeline's

frame 0; `--advance=N` (or `=Ts`) is N/60 (or T) seconds in. Compare a

reference at time t against `--advance=<t*60>`, with no offset.



**Frames wait for script threads.** A capture steps frames faster than real

time, so after each one it waits for the AnimaScript jobs the scene started to

finish and for its workers to go idle. The same flags then give the same

capture on every run. Lanes still busy after a minute end the waiting, and the

run then still writes its capture but exits with failure.

`--no-settle-lanes` turns the waiting off; see

[animascript/threading.md](animascript/threading.md#captures).



**Put something between two clicks on the same target.** A value a listener

writes is not visible to the next listener that reads it until a frame has

passed, so back-to-back clicks can both act on the pre-write value and a toggle

latches on. Any filler gesture works; a `move` well away from the control is

the cheapest.



Every listener whose target contains the point fires ΓÇö drawing one thing over

another does not block it unless the thing on top is explicitly opaque

(`isTargetOpaque`), and a fully transparent fill is still hit-testable. Two

listeners writing the same property will fight, which is the usual reason a

control appears dead in one spot and works everywhere else.



Compare the three. `rest` and `on` must differ, or the control does nothing.

`off` must match `rest`, or it only works one way ΓÇö the single most common

state machine bug, and invisible to every static check.



You do not have to look at the pngs to compare them. `--compare` prints how

much of the new capture differs from an earlier one, and `--probe` prints the

colour at a point as `AARRGGBB`, the form a `colorValue` takes in RML:



```bash

rive <dir> --screenshot=on.png --pointer=click@120,60 --advance=20 \

           --compare=rest.png --probe=120,60

# probe 120,60 FF57A5E0

# compare rest.png: 4.17% of pixels differ (2400 of 57600)

```



`0.00%` means nothing changed, and any change at all reads as at least

`<0.01%`. A probe answers "is it drawn here, and in which colour" without an

image. A probe reads the final pixel, so an opaque

fill matches its `colorValue` exactly and a translucent one reads as its blend

with whatever is under it. Probes are in capture pixels, the artboard's

own unless `--viewport` changes the size. When you do need to see a capture,

`--scale=0.5` writes it at half size, which is plenty for checking a layout;

save full size for detail.



**Keep the state you want to test in a view model.** A script's own locals

are visible only in the [debugger](debugging.md), so checking them from the

command line means adding `print`s, reading the log and taking them out

again. A position, score or mode the script writes to a view model property

instead can be read with `--data-dump`, sampled over time with

`--data-dump-every`, and set before the run with `--data` ΓÇö text to compare,

with no screenshot and no edits to revert. See

[data.md](data.md) and

[luau/protocols.md](luau/protocols.md#driving-markup-from-the-pointer) for the

script side.



### Dragging



`drag` presses at the first point, moves to the second in `steps` moves, and

releases:



```bash

rive <dir> --screenshot=scrolled.png '--pointer=drag@200,300>200,80:12'

```



**Quote the argument.** The `>` between the two points is a shell redirection

otherwise: the flag is truncated at `drag@200,300`, the CLI reports

`--pointer=drag wants x1,y1>x2,y2[:steps]`, and that message lands in a file

named `200,80:12` in whatever directory you ran from.



**The step count controls how far each move jumps**, so the same distance in

one step is a coarse drag and in twenty is a fine one. That changes how much

scroll offset a *drag* produces, and it is what you want for testing direct

manipulation.



**That makes the step count the velocity, and a fling reproducible.** A capture

runs in a deterministic mode, so scroll physics derives velocity from

the replay's own 1/60s clock rather than the wall clock. The same gesture throws

the same distance on any machine and in any run, and the same distance in two

steps travels further than in sixty.



Two consequences worth knowing. Fling *distance* is now measurable ΓÇö capture at

several step counts and check they differ, and a fling that lands identically at

every speed is not carrying momentum. Fling *feel* is still a human judgement:

matching a real thumb means matching real event timing, which a synthesised

gesture does not attempt. Tune the numbers by reasoning about them (see

[layout.md](layout.md#tuning-the-fling)) and confirm the result in the live

window, which runs on real time.



The default is 8. A gesture is otherwise fully composable from the primitives,

so `down`, several `move`s and an `up` express anything `drag` does, with the

spacing under your control.



### Wheel and trackpad



`wheel` and `trackpad` scroll the way a mouse does: the pointer sits over a

scroll view and the view moves, with no press and no drag.



```bash

rive <dir> --screenshot=wheel.png --pointer=wheel@200,200:0,-150 --advance=20

rive <dir> --screenshot=swipe.png --pointer=trackpad@200,200:0,-150:4 --advance=60

```



The second pair is how far the **content** travels, in artboard units and in a

drag's sense: `0,-150` moves it up and reveals what is below, as

`drag@200,300>200,150` would. The mouse moves to the point first, as a real one

has to be there to scroll there.



- **`wheel`** is a detented mouse wheel. It is one notch unless counted ΓÇö

  `:5` splits the travel over five notches a frame apart ΓÇö and it stops

  exactly where its travel ends.

- **`trackpad`** is a two-finger swipe. It begins, moves in `steps` (default

  8) and lifts, and the runtime then flings from its speed, so it lands past

  its travel. The step count is the velocity, as it is for `drag`, and the

  throw is reproducible.



**A scroll only reaches a view that can move the way it points.** The

innermost scroll view under the point that can move along that axis takes

it, so a vertical list ignores a sideways wheel and a horizontal strip inside

it takes one. When nothing takes it the run says so ΓÇö `wheel: nothing at

200,250 scrolled` ΓÇö rather than leaving a capture of a list that never moved.

The usual causes are a point over a gap or along the wrong axis, a view

already at that end (a wheel cannot push past an edge, where a trackpad

stretches an elastic view instead), or `wheelInteractive="false"` on the

`ScrollConstraint`, which keeps drags and refuses wheel and trackpad.



### Multitouch



`--touch` is a finger where `--pointer` is the mouse:



```bash

# two fingers held on two buttons at once, lifted in the other order

rive <dir> --screenshot=chord.png \

    --touch=down@80,80 --touch=down:1@300,80 \

    --touch=up@80,80 --touch=up:1@300,80 --advance=20

```



`down`, `move`, `up` and `tap` take a pointer id after a colon; without one

the finger is 0. Each id is its own pointer, so two fingers hold two

listeners, drag two things, and reach a script as two values of `event.id`.

Two differences from the mouse matter:



- **A finger has no hover.** It arrives and presses in the same frame, where

  `click` moves first and waits a frame.

- **A lifted finger is gone.** `up` is also that finger's exit, so enter and

  exit listeners unwind as they do on a phone. The mouse keeps hovering after

  a `click` until `--pointer=exit`.



For fingers that move together ΓÇö a pinch, a two-finger pan ΓÇö give `drag` more

than one finger, `+` between them. They land, move and lift in the same

frames, and finger `i` is pointer `id + i`:



```bash

# pinch out: two fingers moving apart over 12 moves

rive <dir> --screenshot=zoomed.png \

    '--touch=drag@150,200>100,200+250,200>300,200:12' --advance=30

```



Quote it, as for any drag. Ids run 0ΓÇô255, since a script reads `event.id`

from a byte, and a drag takes up to ten fingers. The mouse and finger 0 are

both pointer 0, as they are on a device, so mixing `--pointer` with an

unnumbered `--touch` drives one pointer from both.



### Gamepad



`--gamepad` synthesises pad input the same way. It is repeatable, and it shares

one queue with `--pointer`, `--touch` and `--semantic-action`, so they replay

in the order they were written ΓÇö a stick held while a drag runs is a different

scene from the same two events the other way round.



```bash

rive <dir> --screenshot=punch.png \

    --gamepad=axis@leftX:-0.9 \

    --gamepad=button@west:down --gamepad=button@west:up --advance=20

```



**A capture mode is required**, as it is for the other two: synthesised input

needs a scene to go into, so `--gamepad` without `--screenshot` or

`--semantics` is a usage error rather than a flag that quietly does nothing.



Buttons and axes take **names** from the W3C standard layout ΓÇö `south`, `east`,

`west`, `north`, `leftShoulder`, `rightShoulder`, `leftTrigger`, `rightTrigger`,

`back`, `forward`, `leftStick`, `rightStick`, `dpadUp`, `dpadDown`, `dpadLeft`,

`dpadRight`, `start`, and axes `leftX`, `leftY`, `rightX`, `rightY`,

`leftTrigger`, `rightTrigger`.



Prefer the names. A bare index is accepted and is **W3C 0-based**, matching the

wire format and `GamepadInput.inputIndex` ΓÇö but a Luau `gamepadEvent` reads the

same slot as `changeIndex` **+ 1**. `west` means the same button everywhere;

`2` does not.



`button@<x>:down` and `:up` are the press and the release. A value in `0..1`

sets analog pressure instead, which is what a trigger reports. Values past the

rails clamp, because real sticks report slightly past them; a value that is not

a finite number is rejected.



**A pad is connected implicitly** by the first event, so a run can go straight

to `button@west:down`. `--gamepad=connect` does it explicitly when a

`gamepadConnected` handler is what you are testing, and `--gamepad=disconnect`

fires the other end. There is no mapping variant: a synthetic pad connects

through the same `gamepadConnected` a real one does, and nothing in the

event reports anything but the standard mapping.



The event goes through the very handlers a plugged-in controller's events go

through, so it dispatches exactly like a real pad's ΓÇö reaching **state machine

listeners and scripts both**. That matters: a `listenerTypeValue="gamepad"`

listener has no other way to be exercised headlessly.



`--data` does the same for bound values, setting a view model property before

the scene runs:



```bash

rive <dir> --screenshot=full.png --data=battery/level=100

```



Repeat either flag for several values or gestures. An unknown property path is

reported rather than ignored.



`battery/level` is a **nested** view model: a `battery` property holding another

view model, which has `level`. The path is relative to the instance bound to the

artboard and every segment is a property name ΓÇö the view model's own name is

never part of it, so a flat view model takes the bare property

(`--data=level=100`). See [data.md](data.md#the---data-path).



### Keyboard



`--key` replays a keystroke through the same dispatch a real keyboard takes,

so filters, phases and modifiers all apply:



```bash

rive . --screenshot=out.png --key=down --key=down --key=enter

rive . --data-dump=- --key=right:down          # the press alone

rive . --data-dump=- --key=tab:down+shift      # a different event to shift-less tab

```



The key is any name `rive schema KeyboardInput` accepts, or the same number

the markup takes. The phase is `down`, `repeat` or `up`; leaving it off sends

a whole keystroke, a down and an up, which is what a person pressing the key

produces. That default matters for the thing worth testing here: **one

keystroke should move a menu exactly one row.** A listener masked for every

phase moves it two, and only a full press shows that.



```bash

rive . --data-dump=- --key=down --advance=10

```



One `--key=down`, then read the selection out of the dump. If it moved by two,

the phase mask is the bug.



Keys reach only whatever holds focus, and a headless run starts with nothing

focused unless the file establishes it, so `--key` says so rather than

leaving you to read it as a filter that did not match. See

[focus.md](focus.md#nothing-is-focused-until-something-focuses-it).



### Scenes that fetch



A capture waits for the scripts' `fetch()` calls and image decodes to land

before it draws, so a scene that fetches once needs nothing extra. A scene

that fetches again after a response, such as a map that reads a tile index and

then its tiles, starts the second round on a later frame, after that wait has

ended. `--wait-net` is the same wait as a step, so put one where the scene

chains:



```bash

rive . --allow-net --screenshot=map.png \

    --wait-net --advance=1 --wait-net --advance=30

```



That waits for the first response, steps the frame that starts the next

fetches, waits for those, then plays half a second for whatever fades in

when they land. A wait steps frames only while something is outstanding, so

it adds none to a scene that is not fetching. It gives up after 10 seconds

with requests still outstanding, and the run fails.



## Many captures in one run



Every flag above does one build, one load and one capture, then exits. That is

the right shape for a check; it is the wrong shape for a sequence. A hundred

frames of an animation is a hundred processes, a hundred GPU contexts and a

hundred compiles of the same scene, and the whole sequence has to be known

before the first one starts.



`--commands` keeps the run open instead. The build and the load happen once,

and the steps arrive a line at a time on standard input:



```bash

printf 'advance 1\nscreenshot f0.png\nadvance 1\nscreenshot f1.png\nquit\n' \

    | rive <dir> --commands

```



```

ok advance

ok screenshot: f0.png

ok advance

ok screenshot: f1.png

ok quit

```



A thousand frames this way is one run of a few seconds, against several

minutes of process launches ΓÇö and nothing has to be decided in advance. A

driver can look at `f0.png`, then decide what to send next.



**A command is its flag with the dashes dropped.** There is no second syntax:

`advance 30`, `--advance=30` and `advance=30` are one command, and anything

`--pointer=` accepts, `pointer` accepts.



| Command | Does what `--`*flag* does |

|---|---|

| `advance <N\|Ns\|Nms>` | steps animation time |

| `wait-net` | steps until fetches and decodes land |

| `pointer <spec>`, `touch <spec>` | a mouse or finger gesture |

| `key <spec>`, `gamepad <spec>` | a key or gamepad event |

| `text <text>` | types text into what holds focus |

| `data <path>=<value>` | writes a view model property |

| `semantic-action <type@label>` | an accessibility action |

| `screenshot [path]` | writes a png |

| `semantics [path]`, `data-dump [path]` | writes the tree or the state |

| `viewport <WxH>` | lays the artboard out at a size |

| `artboard [name]`, `fit [mode]` | switches artboard, or sets the fit |

| `reload` | rebuilds the project and loads it |

| `quit` | ends the run |

| `help`, `?` | lists them |



Blank lines and `#` comments are skipped. A path with no argument falls back

to what the flag set, or to the default beside the `.riv`.



A streamed `data` is a step, like a gesture: it writes the property where it

sits in the sequence, and a `reload` drops it. The starting value a reload

re-applies is the flag, `--data=<path>=<value>` ahead of every interaction ΓÇö

a stream has no "before the run started" to put one in.



**Every command answers on stdout**, `ok <verb>` or `err <verb>: <why>`,

flushed as it lands. That is the handshake: write a line, read the answer, and

the png is on disk before the next line goes out. A capture's answer carries

the path it wrote.



**Stdout carries nothing else.** For the length of a `--commands` run the

scene's own `print`, the build log and `--probe`/`--compare`'s lines all go to

stderr, so one command is one line and a scene that prints `ok done` cannot be

read as an answer. A driver reads a line per line it wrote:



```python

def send(process, line):

    process.stdin.write(line + "\n")

    process.stdin.flush()

    return process.stdout.readline().rstrip("\n")

```



**A refused command does not end the run.** A typo in line 400 of a

thousand-line sequence answers `err`, the rest still run, and the run exits 1

at the end ΓÇö so a sequence is never silently half-finished, and never thrown

away over one bad line.



**The run ends at `quit` or at end of input.** A driver that closes the pipe

ends it; a shell pipeline ends it when the `printf` is done. `--commands=<path>`

reads a file instead of stdin, for a sequence written out ahead of time, and

`--commands=-` is stdin spelled out.



**`reload` rebuilds without restarting.** Edit the source, send `reload`, and

the next capture is of the new build in the same process and the same GPU

context ΓÇö the inner loop of "change one number, look at it" without paying

for a launch each time. A failed build answers `err` and leaves the last good

scene loaded, so the stream can carry on against it.



**`viewport` mid-stream is the cheap responsiveness check.** One run, every

size:



```bash

printf 'viewport 900x600\nscreenshot wide.png\nviewport 320x700\nscreenshot narrow.png\nquit\n' \

    | rive <dir> --commands

```



A streamed `data-dump` or `semantics` cannot write to stdout, for the same

reason the flags cannot in this mode: the acknowledgements are there. Name a

file. And `--data-dump-every` keeps sampling across a `reload` or an

`artboard` switch ΓÇö the scene it was reading is gone, so the stream gets a

second `"kind": "header"` line and a fresh baseline, and the samples after

it are about the new scene.



`--probe`, `--compare` and `--scale` apply to every capture the stream takes,

as they do to a one-shot's. `--seed`, `--viewport` and `--no-settle-lanes`

still set where the run starts, and the flags' own outputs ΓÇö a `--screenshot=`

or a `--data-dump=` ΓÇö still land once the stream ends. Captures are identical

to the one-shot ones: a streamed capture after N advances is the same bytes as

`--screenshot --advance=N`.



A command stream is not the watch window. There is no window, nothing runs in

real time, and time only moves when `advance` says so ΓÇö which is what makes it

repeatable. For the live window's own single-letter commands, see

[The viewer window](#the-viewer-window).



### The same stream in a window



`--window` plays a stream in the watch window instead, in real time, so a

driver can work a preview that a person is watching. Use it only when someone

is: a window opened to check your own work is one that pops up on the user's

desktop, and headless captures check the same thing.



```bash

tail -f /tmp/commands.txt | rive <dir> --commands --window

```



It is the same protocol: every verb above, one answer per line on stdout,

the log on stderr. What changes is time.



- **Gestures play over real frames.** A click is three frames and a

  `drag@x1,y1>x2,y2:60` is sixty-odd, shown as they happen, and the answer

  comes once the last frame has played. Lines behind it wait, so a driver

  that reads each answer knows the click has landed before it sends the

  next.

- **`advance` steps only a paused window.** A playing one is refused; send

  `p` to pause it, step, and `p` again to play.

- **`wait-net` is refused.** Responses land as the window runs.

- **A paused window queues gestures** and answers them at once, since

  nothing plays them yet: their frames play one per `advance` step, or

  when the window plays again. The lines after them are not held back. A

  hidden window with `window.hiddenFrameRate: 0` does the same until it is

  shown.

- **`reload` answers when its own build lands,** `err` if it failed (the

  last good scene stays up) or a `--data` value did not apply to it. A

  build that was already running when it asked does not count. Saving a

  file in the project rebuilds as it always does.

- **A gesture cut short answers `err`.** A rebuild (a save, or `reload`)

  or an artboard switch drops the frames still queued, so a drag it

  interrupts answers `interrupted` rather than `ok`.

- **If the first build fails** there is no scene, but the stream still

  runs: `help`, `reload` and `quit` work, and anything that needs a scene

  answers `err`. Fix the project and send `reload`.

- **The stream's gamepad is its own pad,** with an id no real controller

  has, so `gamepad disconnect` never unplugs the one in your hands.

- **`viewport` resizes the window** to that size and answers once a frame

  has been drawn at it, or `err` with the size the window has if the

  platform will not allow it. **`screenshot` captures the window as it

  is**, at its own pixels and scale. A capture matches a headless one only

  where the sizes do.

- **The window's own commands run too:** `p`, `b`, `z`, `rev` and the rest

  answer `ok`.

- **The mouse and keyboard still work.** Real input reaches the same scene,

  so a hover test can be thrown off by a cursor resting on the window.

- **`quit` closes the window,** and nothing after it in the stream runs. At

  the end of input the window stays open

  and stops reading. `--commands=<path>` plays a file, and then the terminal

  takes the window's typed commands as usual.



Headless stays the tool for checks and goldens: the same stream gives the

same captures every run there, and in a window it depends on the machine and

its frame rate.



## Prove it is actually responsive



A layout tree and a hand-positioned screen look identical in a single

screenshot. `--viewport` is what tells them apart ΓÇö shoot the same file at a

second size and see whether anything moved:



```bash

rive <dir> --screenshot=wide.png  --viewport=900x600

rive <dir> --screenshot=narrow.png --viewport=320x700

```



`--viewport` sets the size the scene is laid out at -- the capture here, and

the window when watching, so the same number shows you the same layout either

way. It is not a fit. An artboard that lays itself out reflows into it, which

is the point of the check. A **fixed-size** artboard does not: it renders at

its authored size anchored top-left, so a smaller viewport crops it and a

larger one leaves background around it. That is the flag working, not a layout

bug.



Do this once the wireframe is up, before any detail exists. That is the cheapest

moment to discover the whole structure is pinned, and the most expensive one to

miss ΓÇö every later pass is built on top of it.



Things to look for: fixed regions holding their size, flexible ones absorbing

the difference, nothing overflowing the artboard, and gradients still reaching

the edges of the boxes they fill.



Then do the same for text. Set each bound string to the longest value it can

take, a translation for example, and shoot again:



```bash

rive <dir> --screenshot=long.png --data=title="Benachrichtigungen"

```



Look for a label that runs into the next item, crosses a line, or sits off the

centre of its button. The usual cause is a `Text` placed with a typed `x`/`y`;

see [layout.md](layout.md#layout-instead-of-coordinates).



## The viewer window



With no flags at all:



- **The window opens at the artboard's size**, and keeps following it. Change

  the artboard's size in the source and the window moves with it on the next

  build. That stops the moment you drag the window ΓÇö from then on the size is

  yours and nothing resizes it. `z` (or **View ΓåÆ Size to Artboard**) puts it

  back and resumes following. Switching artboards always resizes.

- **The fit is `layout`.** The artboard is resized to the window and its layout

  reflows, so dragging the window is a real resize of the scene rather than a

  zoom. That is what makes the window a responsive check, and it is what a

  capture does too.

- **A status bar runs along the bottom.** It shows frames per second, the

  frame interval, the scene's advance and record times, the script heap,

  the process's memory and the script VM's tier, refreshed twice a second.

  The window grows by its 28 points so the artboard keeps its size,

  and the scene is laid out above it. On the right it shows who is signed

  in, linked to the account page, and on a free plan an upgrade button. A

  paid plan can hide it with `b`, `--no-status-bar` or `window.statusBar:

  false`. Captures and benches never include it.

- **File ΓåÆ Restart (Cmd+R) builds again and plays from the first frame.** The

  same thing a save already does, on demand: for watching an animation a

  second time without touching a file. A build that fails leaves the scene

  that was playing up and says why in the log, exactly as a save's failed

  build does.



Two flags override those defaults.



`--viewport=<WxH>` pins the size. The window opens at it and stays there; the

artboard gets no vote and no rebuild moves it:



```bash

rive <dir> --viewport=300x200

```



`--fit=<mode>` changes the mapping. Every mode other than `layout` leaves the

artboard at its authored size and scales the drawing into the window instead:



```bash

rive <dir> --viewport=900x600 --fit=contain

```



`fill`, `contain`, `cover`, `fit-width`, `fit-height`, `none` and `scale-down`

mean what they do in every Rive runtime. `none` draws one artboard unit per

point, so the artboard appears at its authored size whatever the display.



Both flags apply to `--screenshot`, `--semantics` and `--commands` too, where

`--viewport` is the capture size. Live, the fits are also under the **View** menu, and `f` in

the terminal switches between them (`f contain`, or bare `f` to list them).



### Setting data while it runs



The window reads commands from its terminal, and `data <path>=<value>` is one

of them: it writes a view model property into the running scene, exactly as

a `--commands` stream's `data` does, and the log answers `data <path>: ok` or

why not. The path is the same one `--data` takes.



```

data battery/level=100

```



Nothing restarts. The scene keeps its state, its scripts keep running, and

the write lands before the next frame. That makes a running preview

something an agent or a tool can drive: pipe lines into the window's

standard input and keep the pipe open, since the window stops reading at the

end of its input.



```bash

touch /tmp/commands.txt

tail -f /tmp/commands.txt | rive <dir> &

echo 'data level=100' >> /tmp/commands.txt

```



- **Keep the command file outside the project.** The window rebuilds on any

  change in the project's folder, so a file inside it restarts the scene with

  every line.

- **Lines wait for the first build.** Ones sent while the window is still

  opening are held until a scene has loaded, then run in order.

- **A rebuild starts the scene again,** from its authored values and any

  `--data` flags, so writes made before it are gone, as a `--commands`

  stream's are after `reload`. To start from a value every time, pass it as

  `--data=<path>=<value>`.

- **Every other window command works the same way,** so a driver can also take

  a screenshot of what is on screen with `s <path>`.

- **Nothing answers here.** To drive a window and read an answer per line,

  with gestures and keys too, run it as a command stream; see

  [The same stream in a window](#the-same-stream-in-a-window).



A bare `data`, or one with no `=`, is refused and points at `data-dump`, which

is what writes the bound values to a file (`d` for short).



Input is the real thing. The mouse wheel and a trackpad's two-finger scroll,

the platform's own momentum included, reach scroll views as they would in an

app, and on a phone each finger is its own pointer that exits when it lifts ΓÇö

what `--pointer=wheel`, `--pointer=trackpad` and `--touch` reproduce headless.

