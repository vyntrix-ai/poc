# Shapes and paint



Everything visible is a `Shape`: a container holding **geometry** and **paint**.

The shape carries position and transform, its geometry children carry size, and

its paint children carry colour.



```xml

<Shape x="200" y="150" name="Box" id="0:14">

    <Rectangle width="120" height="80" name="Path"/>

    <Fill name="Fill">

        <SolidColor colorValue="FF57A5E0" name="Color"/>

    </Fill>

</Shape>

```



That split matters constantly: `width` lives on the `Rectangle`, `x` on the

`Shape`. Bind or key the one that owns the property.



Draw order runs front-to-back: the **first** shape declared paints on top.

See [transforms.md](transforms.md#draw-order) ΓÇö it is the reverse of HTML.



**Drawing an illustration? Generate it, do not hand-author it.** This page is

for geometry you can state exactly: bars, dials, grids, dividers, a button

shape, a simple object like a star or a ball, an icon that is a few

rectangles and circles. Draw those yourself. For anything you would

otherwise ask a designer for (a character, a detailed object, a scene, a

detailed icon or logo) run `rive illustrate <what to draw>`. It returns layered,

editable shapes you can rig, where hand-placed vertices give a rough

approximation. Each call costs agent credits from a workspace, which paid

plans include every month, and needs `rive login`; see

[Generating art](#generating-art-instead-of-importing-it). Whenever you use

it, tell the user the art came from Quiver and cost agent credits from the

workspace the command named; say which art you drew by hand. With no credits,

draw a simpler version by hand and tell the user that a high-quality

illustration needs a plan with agent credits.



## Geometry



Parametric shapes take `width`/`height` and an origin:



| Element | Notes |

|---|---|

| `Rectangle` | `cornerRadiusTL/TR/BL/BR`; `linkCornerRadius` (default true) makes TL drive all four. Each radius is clamped to half the shorter side, with no warning: 110x50 rounds at most 25 |

| `Ellipse` | a circle is equal width and height |

| `Triangle` | |

| `Polygon` | `points`, `cornerRadius` |

| `Star` | extends `Polygon`, adding `innerRadius` ΓÇö so it has `points` and `cornerRadius` too |



`originX`/`originY` are normalized: `0.5` centres the geometry on the shape's

position, which is what you want for anything that rotates or scales.



A `Shape` can hold several geometry children ΓÇö they combine into one filled

path, which is how holes and compound shapes are made.



### Polygons and stars



`Polygon` is a regular n-gon inscribed in `width` ├ù `height`. `Star` extends it,

adding a second radius for the inner points:



```xml

<Shape x="150" y="150" name="Badge" id="0:20">

    <Star width="120" height="120" points="6" innerRadius="0.45"

          cornerRadius="2" name="Path"/>

    <Fill name="Fill"><SolidColor colorValue="FFE0B057" name="C"/></Fill>

</Shape>



<Shape x="320" y="150" name="Hex" id="0:22">

    <Polygon width="100" height="100" points="6" name="Path"/>

    <Fill name="Fill"><SolidColor colorValue="FF57A5E0" name="C"/></Fill>

</Shape>

```



`points` counts the corners ΓÇö `3` is a triangle, `6` a hexagon, and the default

is `5`. On a `Star` it counts the outer spikes, so a five-pointed star is

`points="5"`.



`innerRadius` is a fraction of the outer radius, not a length. `0.5` is the

default and reads as a conventional star; below about `0.3` the spikes turn into

needles, and at `1` a star is indistinguishable from its polygon.



`cornerRadius` rounds every corner, inner and outer alike, and is what turns a

star into a soft badge or burst.



**These differ in what they support.** `innerRadius` is marked animatable *and*

bindable; `points` and `cornerRadius` are marked bindable only:



| Property | Animatable | Bindable |

|---|---|---|

| `width`, `height`, `originX`, `originY` | yes | yes |

| `innerRadius` *(Star)* | yes | yes |

| `points` | no | yes |

| `cornerRadius` | no | yes |



So a pulsing star keys `innerRadius`, while a shape whose corner count follows

data uses a bind. `points` is an integer, so if you do key it the keyframe is

`KeyFrameUint`, not `KeyFrameDouble` ΓÇö see

[format.md](format.md#the-keyframe-type-must-match-the-property).



`rive schema Star` marks each property, and is the check to run before building

an animation around one.



### Custom paths



For exact geometry that is not parametric (an arrow, a chevron, a tab shape,

a chart line from data) use `PointsPath` with vertex children. Artwork is not

that: generate it with

[`rive illustrate`](#generating-art-instead-of-importing-it) rather than placing

vertices by hand.



```xml

<Shape x="100" y="100" name="Arrow" id="0:20">

    <PointsPath isClockwise="true" name="Path">

        <StraightVertex x="0" y="-40"/>

        <StraightVertex x="30" y="20"/>

        <CubicMirroredVertex x="0" y="0" rotation="0" distance="12"/>

        <StraightVertex x="-30" y="20"/>

    </PointsPath>

    <Fill name="Fill">

        <SolidColor colorValue="FFE0E0E0" name="Color"/>

    </Fill>

</Shape>

```



Vertices are in the shape's local space, in order. The four kinds differ only in

how they curve:



- `StraightVertex` ΓÇö a corner. Takes `radius` to round it, **clamped** to what

  the corner can take: never more than half the shorter adjacent segment, and

  reduced further on tight angles. Oversized values round as much as fits

  rather than distorting the path, so a large `radius` is a safe way to say

  "as round as this corner allows".

- `CubicMirroredVertex` ΓÇö smooth, symmetric handles. `rotation` and `distance`.

  `rotation` (radians) points from the vertex to the **out** handle, which

  shapes the segment to the next vertex; the in handle points the opposite way.

- `CubicDetachedVertex` ΓÇö handles set independently:

  `inRotation`/`inDistance` and `outRotation`/`outDistance`. Each rotation

  points from the vertex to its own handle, so a smooth point has

  `inRotation = outRotation + 3.1415927`.

- `CubicAsymmetricVertex` ΓÇö shared direction, independent lengths. `rotation`

  points to the out handle, as on `CubicMirroredVertex`.



**The two cubic types name their handles differently.** `CubicMirroredVertex`

has one pair, `rotation`/`distance`, because both handles mirror. The detached

and asymmetric ones have two pairs and prefix them ΓÇö `inRotation`, not

`rotation`. Reaching for `rotation` on a detached vertex is a build error, which

at least tells you immediately.



**Close the path with `isClosed="true"`.** An open `PointsPath` with a `Fill`

renders the fill across an implied straight line between the last vertex and the

first, which is rarely what you want for an icon. `isClockwise` is a separate

thing and does not close anything.



**`isClockwise` has to match the direction your vertices actually run.** It is

not computed for you, and nothing checks it. It defaults to `true`, so a path

whose vertices run counter-clockwise needs `isClockwise="false"` written on it.



With the `clockwise` fill rule, which the editor enables for features such as

feathering, the direction decides whether a contour fills or cuts a hole. Get

`isClockwise` wrong there and the shape does the opposite of what you meant,

usually meaning it vanishes.



To tell which way a path runs, walk its vertices in order. In Rive's

coordinates y grows downward, so a path going right along the top, down, then

back left along the bottom is clockwise. Reversing the order of the vertices

reverses the winding.



**Do not write `pathFlags`.** `rive schema` lists it on every path type, but it

is computed at build time from `isClockwise` and the hidden state, and an

authored value is ignored. It is not an error to write one, it simply has no

effect.



## Fills and strokes



Both are paint children of a `Shape`, and both need a colour child of their own

ΓÇö a `Fill` with no `SolidColor` or gradient inside draws nothing.



```xml

<Shape x="200" y="200" name="Ring" id="0:30">

    <Ellipse width="120" height="120" name="Path"/>

    <Stroke thickness="8" cap="round" join="round" name="Stroke">

        <SolidColor colorValue="FFFFFFFF" name="Color"/>

    </Stroke>

</Shape>

```



`Stroke` takes `thickness`, `cap` (`butt`, `round`, `square`) and `join`

(`miter`, `round`, `bevel`). `Fill` takes `fillRule` (`nonZero`, `evenOdd`, `clockwise`). A feathered fill needs `clockwise`, see [Effects and clipping](#effects-and-clipping).



A shape with no `Fill` is outline-only; one with both paints the fill first.



**Paint order inside a shape is the opposite of shape order between shapes.**

Sibling shapes paint first-declared-on-top (see [transforms.md](transforms.md));

paint children *within* one shape paint last-declared-on-top, so a second `Fill`

covers the first. Both rules matter the moment you layer ΓÇö put the glow paint

first and the crisp one last.



### Dashes and trims



Stroke effects nest **inside the `Stroke`**:



```xml

<Stroke thickness="4" name="Stroke">

    <SolidColor colorValue="FFFFFFFF" name="Color"/>

    <DashPath name="Dashes">

        <Dash length="20" name="On"/>

        <Dash length="10" name="Off"/>

    </DashPath>

</Stroke>

```



`Dash` children alternate drawn and gap, starting with drawn. `DashPath.offset`

shifts the pattern along the path, and `DashPath.offsetIsPercentage` switches

*that* to a fraction of path length. The matching `lengthIsPercentage` is on

each **`Dash`**, not on `DashPath`.



`TrimPath` draws only part of the outline ΓÇö `start`, `end` and `offset` as

fractions of path length (`end="1"` is the whole path), which is how progress

rings and drawing-on effects are made.



`modeValue` picks how a trim spanning several contours is measured:

`sequential` (the default) walks them end to end, `synchronized` applies the

same fraction to each. There is no `0`; writing one is an error naming the

accepted values.



### Sharing one effect across many paints



Authoring the same trim on eight strokes means eight objects to keep in step,

and keyframing the reveal means eight keyed objects. A **`GroupEffect`** is that

stack of effects written once. It holds the effects as children, and each paint

that wants them nests a **`TargetEffect`** pointing at it:



```xml

<GroupEffect name="Reveal" id="0:80">

    <TrimPath start="0" end="0.4" name="Trim"/>

</GroupEffect>



<Shape x="80" y="100" name="A" id="0:20">

    <Ellipse width="60" height="60" name="P"/>

    <Stroke thickness="4" name="S">

        <SolidColor colorValue="FF57A5E0" name="C"/>

        <TargetEffect targetId="0:80" name="Use Reveal"/>

    </Stroke>

</Shape>

```



The group sits in the artboard alongside the shapes rather than inside any of

them, and its effects apply in child order ΓÇö so a group holding a trim then a

dash trims first and dashes the result. Point a second shape's `TargetEffect` at

the same id and both strokes reveal together off one keyed `TrimPath`.



`TargetEffect` is only valid inside a `Fill` or a `Stroke`; anywhere else the

runtime rejects the whole file. A `targetId` naming something that is not a

`GroupEffect` is the softer failure ΓÇö that paint just draws unaffected.



## Gradients



A gradient replaces `SolidColor` inside a `Fill` or `Stroke`, with two or more

`GradientStop` children:



```xml

<Fill name="Fill">

    <LinearGradient startX="0" startY="-60" endX="0" endY="60" name="Gradient">

        <GradientStop colorValue="FFFFE066" position="0"/>

        <GradientStop colorValue="FFCC3311" position="1"/>

    </LinearGradient>

</Fill>

```



`position` is `0`ΓÇô`1` along the gradient. `startX/Y` and `endX/Y` are in the

shape's local space, so a vertical gradient differs in Y and not X.



`RadialGradient` takes the same stops; `start` is the centre and `end` sets the

radius.



Stops with no `position` all sit at `0` and the gradient renders flat ΓÇö a common

silent mistake, since nothing errors.



## Effects and clipping



**`Feather`** softens a stroke, nested inside it:



```xml

<Stroke thickness="5" name="Glow">

    <SolidColor colorValue="FF3FE0C8" name="Color"/>

    <Feather strength="7" name="Feather"/>

</Stroke>

```



`inner="true"` feathers inward from the edge; the default feathers outward.

`offsetX`/`offsetY` move the blur. On an inner feather the colour then gathers

on the edge *opposite* the offset: `offsetX="10" offsetY="-6"` shades the left

and bottom edges. That is an inner shadow, so offset toward the light to shade

the far side.



The feathered paint **is** the blurred shape ΓÇö it replaces the crisp one rather

than adding a halo behind it. A glowing outline is therefore two paints: the

feathered one first, the crisp one after. Within a shape the later paint draws

on top, so the crisp copy sits over its own glow.



```xml

<Shape x="250" y="100" name="Node" id="0:30">

    <Ellipse width="70" height="70" originX="0.5" originY="0.5" name="Path"/>

    <Stroke thickness="5" name="Glow">

        <SolidColor colorValue="FF3FE0C8" name="C"/>

        <Feather strength="7" name="F"/>

    </Stroke>

    <Stroke thickness="2.5" name="Crisp">

        <SolidColor colorValue="FF3FE0C8" name="C"/>

    </Stroke>

</Shape>

```



> **A feathered `Fill` needs `fillRule="clockwise"`.** The renderer skips a

> feathered fill under any other rule, so the paint disappears entirely ΓÇö at

> every strength, and with `inner="true"` ΓÇö while the build stays clean and

> `problems` stays empty. The editor switches the rule for you when you feather

> a fill; here you write it:

>

> ```xml

> <Fill fillRule="clockwise" name="Shadow">

>     <SolidColor colorValue="66000000" name="Color"/>

>     <Feather strength="24" offsetY="16" name="Feather"/>

> </Fill>

> ```

>

> `offsetX`/`offsetY` move the blurred copy, which with a crisp `Fill` declared

> after it is a drop shadow. A `Feather` placed directly under a `Shape` rather

> than inside a paint parses and does nothing.



**`ClippingShape`** masks a shape to another shape's geometry. It nests inside

the shape being clipped and names the clipper by id:



```xml

<Shape x="100" y="100" name="Photo" id="0:40">

    <Rectangle width="200" height="200" name="Path"/>

    <Fill name="Fill">...</Fill>

    <ClippingShape sourceId="0:50" name="Clip"/>

</Shape>



<Shape x="100" y="100" name="Mask" id="0:50">

    <Ellipse width="180" height="180" name="Path"/>

</Shape>

```



The clipper is a normal shape elsewhere in the artboard. Give it no `Fill` and

no `Stroke` and it masks without drawing ΓÇö a shape with no paints still

contributes its geometry.



A `ClippingShape` clips every drawable under its parent, not only that parent.

Put it directly under a `Node` and it clips all the node's descendants: shapes,

images, text and `ScriptedDrawable`s.



Keep the clipping source shown: `hidden="true"` hides its descendant paths

in runtime export, leaving an empty mask that hides the clipped artwork.

To make a mask invisible while retaining its geometry, use no paints or a

transparent fill instead of hiding the shape.



Clips follow the fill's post-effect path.



### 9-slice: stretching a bitmap without stretching its corners



An `Image` that has to change size distorts everything in it ΓÇö rounded corners

smear, borders thicken on one axis. **`NSlicer`** cuts the image into patches

with cut lines and stretches only the middle bands, the same idea as CSS

`border-image` or a 9-patch.



It nests inside the `Image` and holds the cuts as children: `AxisX` for vertical

cut lines, `AxisY` for horizontal ones. Two of each gives the classic nine

patches.



```xml

<Image assetId="0:720" name="Surface" id="0:198">

    <LayoutParticipant layoutWidthScaleType="fill" layoutHeightScaleType="hug" name="LP"/>

    <NSlicer name="Slicer" id="0:199">

        <AxisX offset="0.34" normalized="true" name="x0"/>

        <AxisX offset="0.66" normalized="true" name="x1"/>

        <AxisY offset="0.34" normalized="true" name="y0"/>

        <AxisY offset="0.66" normalized="true" name="y1"/>

    </NSlicer>

</Image>

```



`offset` is where the cut falls. With `normalized="true"` it is a fraction of

the image, which is usually what you want ΓÇö the same slicer then works whatever

the source resolution is. Leave `normalized` off and the offset is in image

pixels.



`NSlicer` has no properties of its own, so `rive schema NSlicer` looks empty;

everything is in the `Axis` children. One texture plus a slicer is what lets a

single component artboard be placed at several widths with its corners intact.



### When the effect you want is not here



`Feather`, `blendModeValue`, `ClippingShape` and the stroke's `Trim`/`Dash` are

the effects the format has. For anything else, attach a script to the one

shape or region that needs it ΓÇö see

[luau/protocols.md](luau/protocols.md#scripts-as-effects), and

[luau/api/gpu.md](luau/api/gpu.md) for effects that need WGSL.



## Images



An image is a `Shape`-level drawable referencing an `ImageAsset` root element:



```xml

<Image x="100" y="100" assetId="0:60" name="Logo"/>



<ImageAsset file="logo.png" name="logo" id="0:60"/>

```



An `Image` has **no `width`/`height`** ΓÇö it takes its size from the asset, and

`x`/`y` plus `originX`/`originY` place it. `fit` and `alignmentX`/`alignmentY`

only matter when a layout sizes it.



The asset is a root element referencing a project file; the bytes are embedded

at build time. Embedded bytes, when you need them, go in a nested

`FileAssetContents`, never in a `bytes` attribute on the asset itself.



To make an image bend rather than just move ΓÇö an arm, a flag, a face ΓÇö nest a

`Mesh` in it and skin that. See

[rigging.md](rigging.md#images-deform-the-same-way-once-they-have-a-mesh).



## Importing an SVG



```bash

rive svg art/squirrel.svg          # writes art/squirrel.rml

```



The output is **markup, not an asset**: real `Shape`s, `PointsPath`s, `Fill`s

and gradients you can key, rig and hand-edit. Dropping an `.svg` in the project

directory does not do this on its own. The build treats it as a blob, which

draws nothing, and says to run `rive svg` on any `.svg` no markup references

and no `.rml` sits beside.



The `.rml` is yours to edit once written, so `rive svg` does not overwrite an

existing one without `--force`.



| Flag | Does |

|---|---|

| `--out=<path>` | where to write (default: the input, with a `.rml` extension) |

| `--artboard=<name>` | artboard name (default: the file's stem) |

| `--size=<WxH>` | artboard size, with the drawing scaled to fill it (default: its viewBox) |

| `--no-fit` | keep the drawing's own scale inside a sized artboard |

| `--no-center` | with `--size`, leave the drawing where the viewBox put it instead of centering it |

| `--fragment` | write only the `<Artboard>`, without the `<Rive>` root, to paste into an existing file |

| `--force` | overwrite an existing output |

| `--quiet` | print nothing on success |



**Without `--size`, nothing moves.** The artboard takes the SVG's viewBox and

the art stays where it was drawn in it, so a padded icon keeps its padding.

Give it `--size` and the artboard becomes a frame you chose, with the art

centered in it. Use that when several illustrations should share a canvas.



**A sized artboard is filled.** The drawing is scaled up or down to fill 90% of

the frame, keeping its aspect ratio. Generated SVGs often come back on a small

canvas, and would otherwise land as a speck in the middle of the artboard. The

scale sits on the wrapping `Content` node, so every shape keeps its own

coordinates and strokes scale with it. `--no-fit` keeps the drawing's own size.

While `illustrate` streams, previews fill to the viewBox rather than to what has

been drawn so far, so the art does not shrink as each new shape arrives.



Centering measures the drawing's bounds *after* transforms, so a shape pushed

around by a group transform still counts where it lands. Bounds follow the

curves themselves, not their control handles. Note the bounds

include a detached shadow or scattered sparkles, so a drawing with those

centers its box rather than its visual weight.



**Draw order flips.** SVG paints the last sibling on top; Rive paints the

first. The conversion reverses every level for you, which is why the RML reads

back-to-front compared to the SVG source. See

[transforms.md](transforms.md#draw-order).



What survives, and what does not:



| SVG | Becomes |

|---|---|

| `rect`, `circle`, `ellipse` | parametric `Rectangle` / `Ellipse`, still editable |

| `path`, `line`, `polyline`, `polygon` | `PointsPath` with cubic handles |

| `g`, `a` | `Node`, with the transform decomposed onto it |

| `switch` | its first child only |

| `svg` nested inside another | a `Node` carrying its x/y and viewBox scale; overflow is not clipped |

| `use`, `symbol` | resolved inline: the use's transform, then its x/y, with a symbol's viewBox scaled into the use's width/height |

| `fill`, `stroke`, gradients | `Fill` / `Stroke`, `LinearGradient` / `RadialGradient` |

| `stroke-dasharray`, `stroke-dashoffset` | a `DashPath` in the `Stroke` |

| `<style>`, `class`, presentation attributes | resolved into the shape's paint |

| `clipPath` | a paintless clipper shape plus a `ClippingShape` |

| `mask` | **the same, as a clip** (see below) |

| `text`, `image`, `filter`, `mix-blend-mode` | **dropped, with a warning** |



Anything dropped is reported on stderr rather than silently skipped, so read

the output. A skewed transform is also flagged: Rive nodes carry rotation and

scale but not skew, so it is approximated.



**Units.** Lengths take px, pt, pc, mm, cm, in, em (16) and ex (8). A

percentage is of the viewBox: its width for x-like values, its height for

y-like ones, and the diagonal over ΓêÜ2 for `r` and `stroke-width`. In a gradient

with the default bounding-box units it is a fraction of the shape's box. A

length with an unknown unit is invalid and falls back to its default.



**Gradients.** A radial's radius follows its `gradientTransform`, but Rive

radials are circles. A stretched or skewed radial, a focal point (`fx`/`fy`)

away from the center, or a `spreadMethod` of `reflect` or `repeat` is

approximated, with a warning. `fill-opacity` and `stroke-opacity` scale every

stop.



**Bad input fails.** A number that overflows or reads as `nan` is ignored with

a warning, and the shape or group it would break is skipped. An SVG that leaves

nothing to draw is an error, and `rive svg` exits non-zero. So is one whose

`<use>` references expand past 100,000 elements.



**Clipping.** Each `clipPath` becomes a `Node` of geometry with no paint, so

it never draws, and the clipped element gets a `ClippingShape` pointing at it.

On a `<g>` the `ClippingShape` nests in the node, which clips every drawable

in the group. Several children of one `clipPath` end up in one clipper and

union, matching SVG; `clip-rule="evenodd"` carries across. A `clipPath`'s

own `transform` and `clipPathUnits="objectBoundingBox"` are honored; the box is

the clipped shape's, or for a group, the box of what it holds.



A clip path is authored in the user space of whatever *references* it, so the

same `clipPath` used at two different transforms produces two clippers. That

is deliberate, not duplication to clean up.



**A `mask` is converted as a clip**, which is an approximation worth knowing

about: SVG composites a mask by luminance, so a gradient or partially

transparent mask becomes a hard-edged clip. The conversion warns when it does

this.



### Generating art instead of importing it



```bash

rive login

rive illustrate a red rocket ship

rive illustrate --image=logo.png        # vectorize a raster instead

```



Generates with Quiver and runs the same conversion, writing

`a-red-rocket-ship.rml` plus the `.svg` it came from. Generation takes about

half a minute. The prompt needs no quotes: the words after `illustrate` are

joined into one. Prompts and images are sent to QuiverAI through Rive's relay.



`--image` takes a local PNG, JPEG, WebP or GIF of at most 20 MB, recognized by

its contents rather than its extension, or an `http(s)` URL.



**Reach for this before drawing an illustration yourself.** Writing SVG path

data or RML vertices by hand, whether you are a person or a model, gets you a

handful of primitives approximating a shape. Quiver is a vector model, so what

comes back is built the way an illustrator builds: layered shapes in a sensible

order, curves with real control points, gradients, a clipped detail where a

detail belongs. The conversion then turns all of that into editable Rive shapes,

so the result is something to rig rather than something to redraw.



Generating takes longer and costs agent credits. Hand-author geometry you can

describe exactly (a bar, a dial, a grid, an icon that is three rectangles), and

generate anything you would otherwise have asked a designer for.



**No credits? Draw it by hand, and say why it is simpler.** When the command

reports no workspace to bill or no credits left, it prints an upgrade link and

charges nothing. Draw a simpler version yourself so the work is not blocked,

and tell the user that a high-quality illustration needs a plan with agent

credits, passing on the link. Run `rive illustrate` again once they have

credits, to replace the hand-drawn version.



**A new file is written as it draws.** The result streams, and each time

another shape finishes, a new `.rml` is rewritten with everything complete so

far, so a `rive <dir>` watching the project redraws while the art builds, the

way the editor does. Point `--out` inside a watched project to see it. A file

that already exists (with `--force` or `--append`) is not previewed into: it is

written once, from the finished drawing.



The final file is *not* the accumulated preview: Quiver rewrites its draft

before finishing, so the conversion runs once more on the finished drawing.

Previews are for watching; the last write is authoritative. `--no-stream`

waits for the finished drawing instead.



**A failed run leaves the output as it found it.** A new file it previewed into

is removed, and an existing one keeps its contents.



**The `.svg` is kept** beside the `.rml`, under the same stem

(`a-red-rocket-ship.svg`). Converting it again is local and free, so a

conversion problem never needs a second generation. After a fix, convert it

with `rive svg a-red-rocket-ship.svg --out=a-red-rocket-ship.rml`, adding

`--force` if that `.rml` exists; when a conversion fails, the error prints the

exact command. An `.svg` with its `.rml` beside it is that markup's source: the

build does not suggest converting it, and since a project with markup packs

only the assets its markup declares, it is not in the `.riv`. Pass `--no-svg`

to not keep it.



#### Who pays



Generating spends **Rive agent credits**, billed to the workspace named by

`teamId`, so the command needs `rive login`. Agent credits come with Rive's paid

plans, which include a monthly amount per seat, and an admin can buy top-ups

([rive.app/pricing](https://rive.app/pricing)). Only a workspace you can write

to, other than your personal one, can pay: a Free account with no other

workspace has nothing to bill, and the command says so with a link to upgrade.

A workspace that runs out says the same, so you can pick another with `--team`.

Either way the art can still be drawn by hand, at lower quality; see

[No credits?](#generating-art-instead-of-importing-it).

The workspace comes from `--team=<id>`, or `illustrate.teamId` in `rive.yaml`,

or the workspace this project already pushes to. Failing all three, the CLI

asks, and records the answer in `rive.yaml` when the output is inside a

project. Where there is no terminal to ask on, it lists the workspaces and

exits.



Before the request, the command prints the workspace it will bill, by name and

id (`billing Acme (43567)`; the id alone when the name cannot be looked up).

After it, it prints the workspace charged. `--quiet` hides neither line.



A call that fails says whether anything was spent. A refusal before the drawing

starts (signed out, out of credits, no access, rate limited) charged nothing. A

stream that starts and then breaks may have been charged; check

`build/illustrate.log` before retrying.



Each call that reaches the relay, failed or not, appends a line to

`build/illustrate.log`, which counts the calls an unattended agent made.

`build/` is gitignored, so the ledger stays local. A line holds the time, the

model, the agent credits, Quiver's tokens in/out, the workspace, the output,

the status (`ok` or `failed:<code>`), the prompt id the relay billed, and the

prompt:



```

2026-11-05T22:03:42Z  arrow-2  -  1763/6995  406311  cactus.rml  ok  8d1c0b52-5f0e-4b8a-9a43-2f1d6c7e9b10  a small green cactus in a pot

```



The relay does not report agent credits yet, so that column reads `-` and the

terminal line says only which workspace paid. Tokens are Quiver's own count,

not what the workspace is billed; they show which calls ran large.



| Flag | Does |

|---|---|

| `--image=<file\|url>` | vectorize a raster image instead of generating: PNG, JPEG, WebP or GIF, at most 20 MB |

| `--style=<text>` | style guidance: "flat design", "line art", "minimalist" |

| `--model=<id>` | Quiver model; see below |

| `--team=<id>` | workspace to bill (or `illustrate.teamId`) |

| `--out=<path>` | where to write (default: a name derived from the prompt) |

| `--size=<WxH>` | artboard size, with the drawing scaled to fill it (default: its viewBox) |

| `--no-fit` | keep the drawing's own scale inside a sized artboard |

| `--artboard=<name>` | artboard name |

| `--append` | add an artboard to an existing `.rml` instead of replacing the file |

| `--auto-crop` | with `--image`, crop to the subject |

| `--no-svg` | do not keep the generated `.svg` |

| `--no-stream` | wait for the finished drawing instead of writing as it builds |

| `--force` | overwrite existing output, or with `--append` replace an artboard of the same name |

| `--quiet` | print nothing on success except the workspace billed and any artboard replaced |



### Models



`arrow-2` is the default, the model the editor uses too. `--model=<id>` passes

any other model Quiver offers; one it does not know fails with "model not

found".



### Several illustrations in one file



```bash

rive illustrate a rocket --out=scene.rml --artboard=rocket

rive illustrate a cloud  --out=scene.rml --artboard=cloud --append

```



`--append` adds an artboard rather than replacing the document. Each

illustration keeps its own source beside the markup, named for the file and

its artboard (`scene.cloud.svg`).



An artboard of the same name is not replaced unless you pass `--force`. With

it, the new drawing takes that artboard's place, keeping its id and size, and

the artboard's animations and state machines are removed: they animate shapes

the new drawing does not have. The command says what it replaced and what it

removed.



## Finding the rest



Every property of any of these, with types, defaults and accepted enum values:



```bash

rive schema Stroke

rive schema --search gradient

```



`rive schema <Type>` is authoritative; this page covers how the pieces nest,

which is the part schema cannot tell you.

