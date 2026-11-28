# Bones, skinning and constraints

Two ways to make one thing follow another: **constraints**, which tie a
component's transform to a target, and **skinning**, which deforms geometry —
a vector path, or an image once it carries a `Mesh` — by a bone hierarchy.

Both are heavily used in real files — this is how characters, mechanical
linkages and reactive UI get built.

Looking for a **joystick** — one 2-D control that poses a rig? It is a
scrubbing control rather than a constraint, so it lives in
[easing.md](easing.md#joysticks), alongside the blend states it is related to.

Looking for **3D**? See [3D](#3d).

## Constraints

A constraint is a child of the component it constrains, usually naming a target
by id:

```xml
<Shape x="200" y="100" name="Follower" id="0:20">
    <Rectangle width="40" height="40" name="Path"/>
    <Fill name="Fill"><SolidColor colorValue="FF57A5E0" name="C"/></Fill>
    <TranslationConstraint targetId="0:30" strength="0.5" name="Follow"/>
</Shape>

<Node x="400" y="100" name="Target" id="0:30"/>
```

`strength` is `0`–`1`, so a constraint can partially apply — which is how
easing-by-follow effects are made.

| Constraint | Ties |
|---|---|
| `TranslationConstraint` | position |
| `RotationConstraint` | rotation |
| `ScaleConstraint` | scale |
| `TransformConstraint` | all three at once |
| `DistanceConstraint` | stays within a `distance` of the target |
| `IKConstraint` | bends a bone chain to reach the target |
| `FollowPathConstraint` | rides along a path |

### IK, and the two things it is actually used for

`parentBoneCount` says how many bones *above* the constrained one join the
solve, and it is what selects between the two behaviours:

- **`parentBoneCount="1"`** — a two-bone solve. The classic elbow or knee: the
  chain bends so the tip reaches the target. By default the middle joint goes
  on the clockwise side of the line from the first bone to the target, in the
  chain's parent space: a leg hanging down bends its knee toward screen left, so
  a character facing right needs `invertDirection="true"`. A parent with a
  negative scale mirrors this.
- **`parentBoneCount="0"`** — a one-bone solve, which is Rive's **look-at**.
  The bone simply aims at the target. This is how you point a turret, a head, or
  a hydraulic ram at something, and nothing else in the format does it.

An `IKConstraint` must sit on a `Bone`. On any other target the whole file fails
to import, and the error names no object — so if a build dies with
`the built riv could not be re-imported` shortly after you added IK, check what
you parented it to first.

**A `RootBone` may be nested inside another `Bone`.** That is how you anchor an
aim constraint to something that is itself moving — a ram whose barrel is bolted
to a swinging boom. It reads like a contradiction, and it is legal and load
bearing.

### `DistanceConstraint` modes

`modeValue` picks what `distance` means, and `rive schema` does not list the
values:

| | |
|---|---|
| `0` closer | acts only when the object is *further* than `distance`, pulling it back — a maximum radius |
| `1` further | acts only when it is *closer*, pushing it out — a minimum radius |
| `2` exact | always acts, pinning the object onto the ring |

Mode `0` is the **circular gate**: the object moves freely inside the radius and
cannot leave it. That is what a joystick knob wants — constrain the handle to a
`Node` at the centre of the joystick's box and the knob travels in a disc rather
than the rectangle a `TranslationConstraint`'s min/max would give it. See
[easing.md](easing.md#joysticks).

Mode `0` is also the default, so a `DistanceConstraint` with no `modeValue`
already behaves as a gate.

### Targets are not always required

`TranslationConstraint`, `RotationConstraint` and `ScaleConstraint` work with
**no target** — they then constrain against the parent. Every other constraint
needs `targetId`, and omitting it means the constraint silently does nothing.
`rive inspect` reports the ones that genuinely need a target.

### Per-axis control

The translation, scale and transform constraints expose each axis separately:
`copyFactorX`/`copyFactorY` scale how much of the target's value is taken
(negative values mirror), `doesCopyX`/`doesCopyY` switch an axis off, and
`minValueX`/`maxValueX` clamp the result when `maxX`/`minX` are enabled.

`sourceSpaceValue` and `destSpaceValue` choose whether values are read and
applied in world or local space — the usual cause of a constraint that works
until its parent moves.

### Follow path

`FollowPathConstraint` puts a component at `distance` along the target path
(`0`–`1` of its length), with `orient` turning it to face along the path. Keying
`distance` is how something animates along a curve.

## Bones

Bones are transforms in a chain. A `RootBone` starts one and takes `x`/`y`;
`Bone` children inherit position from their parent's tip:

```xml
<RootBone x="0" y="0" length="76" rotation="-1.5707964" name="Body" id="0:40">
    <Bone length="18" rotation="0" name="Neck" id="0:41">
        <Bone length="24" rotation="0" name="Head" id="0:42"/>
    </Bone>
</RootBone>
```

`length` positions the next bone in the chain; `rotation` is radians, relative
to the parent bone. A bone is a `TransformComponent`, so anything that can be
constrained can be constrained to one.

Bones alone move whatever is parented to them. To deform geometry, skin it.

## Skinning

A `Skin` binds a vertex list to bones. It nests **inside the thing it deforms**
— a `PointsPath` here, a `Mesh` under [Images](#images-deform-the-same-way-once-they-have-a-mesh)
below, and nothing else — holds a `Tendon` per bone, and each vertex carries a
`Weight`:

```xml
<Shape name="Arm" id="0:50">
    <PointsPath name="Path" id="0:51">
        <StraightVertex x="0" y="-10">
            <Weight values="255" indices="1"/>   <!-- all of tendon 0 -->
        </StraightVertex>
        <StraightVertex x="80" y="-10">
            <Weight values="255" indices="2"/>   <!-- all of tendon 1 -->
        </StraightVertex>

        <Skin tx="0" ty="0" name="Skin">
            <Tendon boneId="0:40" tx="0" ty="0" name="Upper"/>
            <Tendon boneId="0:41" tx="76" ty="0" name="Fore"/>
        </Skin>
    </PointsPath>
    <Fill name="Fill"><SolidColor colorValue="FFE0E0E0" name="C"/></Fill>
</Shape>
```

**`Tendon`** names a bone and records the bind pose — `tx`/`ty` and the `xx`
… `yy` matrix values are the bone's transform at the moment of binding, which is
what deformation is measured against.

The four matrix components are read as `Mat2D(xx, xy, yx, yy, tx, ty)`, so the
**x unit vector is `(xx, xy)`** and the **y unit vector is `(yx, yy)`**. Every
example here binds with an identity rotation, where the two orderings are
indistinguishable; they are not once a bone is rotated. A bind at +90° is:

```xml
<Tendon boneId="0:40" xx="0" xy="1" yx="-1" yy="0" tx="0" ty="0" name="Upper"/>
```

Get the pair the wrong way round and the rest pose renders mirrored or
collapsed, with no error and an empty `problems`.

**`Weight`** on a vertex says which bones move it and by how much. `indices`
selects up to four tendons, `values` the matching influences out of 255. Both
are packed integers, one byte per slot, slot *i* of one pairing with slot *i* of
the other — slot 0 is the low byte.

**`indices` is 1-based: each byte is `tendonIndex + 1`, and a `0` slot is
the identity transform**, a real influence that holds the vertex where it was
bound. A vertex whose only slot is `0` therefore keeps its bind position while
everything around it deforms, which looks exactly like bones not working at
all; `inspect` reports it as `weight-without-bone`. This is also why the
property's default is `1` — "the first tendon", not "the second".

**The values must total 255.** The runtime divides each byte by 255 and does
not renormalize, so 128 + 128 scales the vertex by 256/255. Split an even
blend 128/127. Tendons 0 and 1 at half influence each is therefore:

```
indices = 1 | (2 << 8) = 513
values  = 128 | (127 << 8) = 32640
```

```xml
<Weight values="32640" indices="513"/>
```

`inspect` prints every Weight decoded beside the packed form:

```json
"rig": {"influences": [{"tendon": 1, "weight": 0.502}, {"tendon": 2, "weight": 0.498}]}
```

`CubicWeight` does the same for cubic vertices, adding `inIndices`/`inValues`
and `outIndices`/`outValues` so the bezier handles deform with the point.

Only four bones per vertex, and that is the runtime's limit rather than a
convention — `indices` has four slots and there is nowhere to put a fifth.

### Images deform the same way, once they have a mesh

Everything above works on a `PointsPath` — a vector shape. An **image** deforms
too, but it has no vertices of its own to move, so it needs geometry first: a
`Mesh`, a triangulated set of vertices carrying texture coordinates, nested
inside the `Image`.

```xml
<Image x="150" y="150" assetId="0:60" name="Arm" id="0:20">
    <Mesh triangleIndexBytes="AAECAAID" name="Mesh" id="0:21">
        <ContourMeshVertex x="-100" y="-100" u="0" v="0" name="V0">
            <Weight values="255" indices="1"/>
        </ContourMeshVertex>
        <ContourMeshVertex x="100" y="-100" u="1" v="0" name="V1">
            <Weight values="255" indices="2"/>
        </ContourMeshVertex>
        <ContourMeshVertex x="100" y="100" u="1" v="1" name="V2">
            <Weight values="255" indices="2"/>
        </ContourMeshVertex>
        <ContourMeshVertex x="-100" y="100" u="0" v="1" name="V3">
            <Weight values="255" indices="1"/>
        </ContourMeshVertex>

        <!-- Bones for this example: Upper starts at (50, 150), Fore at (150, 150), both unrotated. -->
        <Skin tx="150" ty="150" name="Skin">
            <Tendon boneId="0:40" tx="50" ty="150" name="Upper"/>
            <Tendon boneId="0:41" tx="150" ty="150" name="Fore"/>
        </Skin>
    </Mesh>
</Image>
```

**The `Skin` and its `Tendon`s must be in the same space.** The `Skin`'s own
`xx` ... `ty` is the transform of the thing it deforms at the moment of
binding, as each `Tendon`'s is for its bone. The runtime moves a vertex to the
weighted sum of `bone world transform * inverse(Tendon) * Skin * vertex`. The
Editor writes both in artboard space, as above: the `Skin` is the image's
world transform and each `Tendon` is its bone's world transform. Mix the two
spaces, for example a `Skin` at `0,0` under an image at `150,150` with world
`Tendon`s, and the rest pose draws shifted, with no error.

From `Skin` down it is **identical to the path case** — the same `Skin`, the
same `Tendon` per bone, the same packed `Weight` on each vertex. A mesh and a
points path are the only two things that can be skinned, and they are skinned
the same way. So the only extra work an image costs you is the mesh itself.
Where to put its vertices, edges and weights so the image bends well is in
[Mesh craft](#mesh-craft).

**`x`/`y`** are the vertex position in the image's local space: `0,0` is the
image's own `x`/`y`. A mesh ignores `originX`/`originY`, so with the default
origin `0,0` is where the centre of the unmeshed image drew. **`u`/`v`** are
where that vertex samples the texture, normalized `0`–`1`. Moving a vertex drags
its bit of the image with it, which is the whole trick.

**`triangleIndexBytes`** is the triangle list: three vertex indices per
triangle, varuint-encoded and then base64'd into the attribute. The four
vertices above with `AAECAAID` are `0,1,2` and `0,2,3` — the two triangles of a
quad. It is validated as base64, so a malformed value is a build error, but what
it *decodes to* is not checked until load.

Contour vertices come first. `ContourMeshVertex` marks a vertex on the outline;
the editor reads the leading run of them as the silhouette, and interior
`MeshVertex` points follow. At runtime the two behave identically, so this only
matters for a file that has to survive a round trip through the editor.

**Two ways a mesh builds and then misbehaves**, and they fail very
differently at runtime:

- **The `Mesh` is not a child of an `Image`.** Nothing else can host one, and a
  mesh that lands anywhere else is simply ignored — the image draws normally,
  undeformed, and moving the bones does nothing to it. `inspect` reports it as
  `mesh-not-under-image`; `--verify` passes, because the file loads.
- **`triangleIndexBytes` is missing, or an index is `>=` the vertex count.**
  This one takes the **whole file** down: the runtime rejects the `.riv` as
  malformed, so every artboard in it fails to load, not just this image.
  `--verify` fails and names the mesh and the index
  (`mesh-triangle-index-out-of-range`, `mesh-without-triangles`).

`inspect` decodes the buffer beside the object, so what you wrote is readable:

```json
"rig": {"vertices": 4, "triangles": [[0, 1, 2], [0, 2, 3]]}
```

A `Skin` gets its tendons listed with their bind matrices in the order a
`Weight` slot counts them, and every `Weight` its influences by tendon number.
What none of this catches is appearance: a transposed bind is a valid matrix
that happens to be the wrong one. Take a `--screenshot` for that.

### Take it from a `.rev`

Skinning is the one part of the format that is genuinely painful to author by
hand — the weights are packed, the bind pose has to match the bones' actual
transforms, and a mesh adds an encoded index buffer. `--verify` and `inspect`
name the structural mistakes, but not a bind that is merely wrong. If the
geometry comes from a designer, take the skinned path or mesh from a
decompiled `.rev` rather than writing it.

## Mesh craft

A mesh that builds is not yet a mesh that deforms well. "The triangulation
determines how the mesh deforms"
([Spine User Guide](https://esotericsoftware.com/spine-meshes)), so where the
vertices and edges go decides how the image bends.

**The CLI has no trace, triangulate or weight step.** It stores the vertices,
the `triangleIndexBytes` and the `Weight` values you write, and checks only
that they load. The Rive Editor has **Auto Trace** and **Auto Weights**. The
CLI runs neither. Generate the outline, the triangles and the weights with
your own script, from the image's alpha channel and the bone positions, then
[audit the result](#audit-a-mesh-before-you-show-it). Put what the script
computes into that one `Mesh`. The script does not write the `.rml` file: see
[workflow.md](workflow.md#patch-do-not-regenerate).

### Build from the art's outline, never a grid

A grid of rows and columns over the texture box ignores where the part bends.
It draws triangles over empty pixels, and its lines cut across drawn features.

- Trace the outline where alpha is above 10% (26 of 255), then reduce it to the fewest
  points that keep the shape: "as few vertices as possible to approximate the
  general outline"
  ([Mesh creation tips](https://esotericsoftware.com/blog/Mesh-creation-tips-vertex-placement)).
- Keep every outline point just outside the art, within about 3% of the
  part's size. No outline edge may cut through opaque pixels, soft fur edges
  included.
- Leave out blank space. Transparent pixels should be at most about 20% of the
  mesh's area. A plain 4-corner quad around a diagonal limb is more than half
  empty.
- Use 1 to 2 outline points per small bump, such as a toe or a tuft of fur.
- Where the part hides under another part, close it with one straight edge.

### Most vertices on the outline

- A part that never changes shape needs no mesh. Leave it a plain image under
  its bone or node, and it moves with that bone.
- A rigid part that only bends a little needs no interior vertices: a pupil, a
  brow, a tooth, a finger, a strand of hair. Give it 8 to 30 outline vertices
  and 1 or 2 bones.
- Add interior vertices only where the part bends or changes shape: across a
  joint, along a drawn line or a fold, on a shading boundary, around a feature
  that moves. On a face, place "at least one vertex on each side of every
  feature"
  ([Mesh creation tips](https://esotericsoftware.com/blog/Mesh-creation-tips-vertex-placement)).
- Start with the fewest vertices that give the shape. Add more last, and only
  where a pose shows a problem.

### Vertex budget

Size the budget from the part's size relative to the character's height,
never from pixels. The same part drawn at twice the resolution needs the same
mesh. With `s = sqrt(area inside the outline) / character height`:

| `s` | Vertices, about |
|---|---|
| 0.10 | 21 |
| 0.25 | 30 |
| 0.50 | 39 |

In between, use `30 * (s / 0.25) ^ 0.38`, rounded to a whole number. The
budget is that count plus 3 vertices for each joint row. A joint row is a row
you place for a joint: the row on the joint line and the rows on each side of
it, 5 at most for one joint (see [Rows at joints](#rows-at-joints)). A drawn
line used as one of those rows counts. A row that serves two joints counts
once. Rows on a straight section do not count. An arm with `s` = 0.17, 5 rows
at the elbow and 3 at the wrist has a budget of 26 + 24 = 50. A part cut into
several images has one budget for each mesh.

Compute the budget in code and stay within it. Go over it only when a pose
test fails without the extra vertices, and name that pose. Where a recipe
below gives a vertex count for a part, the top of that range is the part's
budget. The usual cause of a mesh over budget is an outline with too many
points. On a full character the result is usually: arm 30 to 50, tail 36 to
60, torso with legs 60 to 100, head 50 to 80, collar 16 to 30.

### Rows at joints

- Check the rig first. Add rows only where a bone bends the part. A part with
  one bone gets none.
- At each joint, put one row of vertices across the limb on the joint line,
  with a vertex at the pivot, the point where the child bone starts. Add one
  row on each side, 0.2 to 0.5 limb widths away. A limb width is the width of
  the art at that joint. For a bend over about 60 degrees, use 4 to 5 rows,
  closest together on the inside of the bend.
- On a straight section use 1 or 2 rows at most. Never space rows evenly along
  a limb that bends at joints. A limb that bends along its whole length on a
  chain of bones, such as a rubber-hose arm, is built like a tail: evenly
  spaced rows.
- On each row, space the vertices about 1.7 times the gap to the next row.
  Rows 0.25 limb widths apart with only a centre vertex give triangles of
  about 27 degrees.
- If a drawn line, such as a cuff, lies closer to the joint than the row
  spacing, use the drawn line as that row. Do not add a second row beside it.
- One skinned mesh loses width at a joint that bends far. A test arm by
  Esoteric bent about 45 degrees before the loss showed
  ([Spine forum](https://esotericsoftware.com/forum/d/7201-ideal-number-of-body-parts-to-avoid-joint-deformation)).
  Past that, add a helper bone at the joint and scale it, or cut the limb into
  two parts that overlap with rounded ends.

### Forced edges along drawn lines

A forced edge is an edge the triangulation must keep. Put one along every
drawn line (an eyelid, a lip line, a cuff), around every feature, along every
joint row, and along the bone. No triangle may cross one: a triangle that
spans a drawn line smears the line when it deforms.

The runtime draws the triangles in `triangleIndexBytes`, so your triangulation
must already contain these edges. Also write each one as a `ForcedEdge` child
of the `Mesh`:

```xml
<ForcedEdge fromId="0:104" toId="0:131" name="Forced Edge"/>
```

`fromId` and `toId` are the ids of two vertices of that mesh, so give those
vertices an `id`. `ForcedEdge` is
Editor data: it is kept in the `.rev` and left out of the `.riv`. The Editor
reads it when it triangulates the mesh again after an edit, which it does in
`u`/`v` space. Without it, the Editor keeps your vertices but connects the
interior ones its own way. Not every Editor path reads forced edges yet, so
after an edit in the Editor, check that each forced edge is still an edge of
the mesh.

Split a forced edge at every vertex it passes through. One that runs through
a vertex, or crosses another forced edge, is dropped with no error.

### Triangle quality on bending parts

- On a part that bends, the median smallest angle of the triangles should be
  30 degrees or more, with at most 15% of triangles under 20 degrees. Measure
  over the whole mesh, not the joint zones alone. A rigid part may keep thin
  triangles.
- Do not run every diagonal in the same direction. The part then bends
  differently to the left and to the right. Mirror the mesh of a symmetric
  part.

### Weights: fewest bones, parent first

- Weight each vertex "to the minimum number of bones necessary"
  ([Mesh weight workflows](https://esotericsoftware.com/blog/Mesh-weight-workflows)).
  Most vertices take 1 or 2 bones. Use 3 where three bones meet on a limb or
  torso, and 4 only on hair and cloth.
- Parent first. Start every vertex at 100% to the bone highest in the
  hierarchy, then add each child bone going down.
- Keep each rigid section rigid: at least 4 vertices at 100% to its bone. A
  short section between two joints may only fit 3.
- Centre the blend on the joint. The child bone's share goes from 10% to 90%
  over a width you start from the bend: about 0.4 limb widths for a bend
  under about 45 degrees, and 0.7 to 1.0 for an elbow or knee that bends 60
  degrees or more. A tail, or another part that bends along its whole length,
  starts at 0.8 to 1.0. Start at about 0.2 for hands, jaws and eyelids, and
  at 0.5 to 1.3 for hair, cloth and wings. A wrist is a limb joint, not a
  hand: size its blend from its bend.
- Weights exist only at vertices, so the rows set the blend you get. Make
  the blend wider than the distance between the two rows beside the joint
  row, so those rows get a mixed weight. With side rows 0.3 limb widths out,
  that is more than 0.6. A narrower blend leaves the joint row as the only
  blended one, and the joint bends like a hinge. This floor overrides the
  starting widths above.
- The pose test decides the width. If a triangle flips at an extreme pose,
  widen the blend. If it still flips, thin triangles at that joint are the
  usual cause: see [Triangle quality](#triangle-quality-on-bending-parts).
- Keep a drawn band, such as a cuff, on one bone. Move the blend off it,
  toward the side that has no drawn line. This rule wins over centring the
  blend on the joint.
- Do the same for any stiff thing drawn on a part that bends: a badge, a
  buckle, a button, a pocket. Put a ring of vertices around it, joined by
  forced edges, and give every vertex on and inside the ring 100% of the same
  one bone. The same mix of two bones is not enough: a 50/50 mix shrinks the
  feature by 13% when the child bone turns 60 degrees. The bend then happens
  in the triangles around it. If it sits inside a joint's blend, shift the
  blend toward the other side of the joint. Outline vertices beside the ring
  may still blend. In a test, a badge 0.4 limb widths across that sat 0.4
  limb widths from an elbow was pushed out of shape by 6% to 15% of its size
  when the blend ran across it.
- Remove influences under about 1%, then make each vertex total 255 again
  (see [Skinning](#skinning)).
- Test with the bones posed past the range the animation needs. Errors show
  first at the extremes.

When two rules pull against each other, this order decides: no flipped
triangle at the extreme poses, then rows at the joints, then the vertex
budget, then triangle angles.

### Draw the art straight

"The more an image is bent, the more it distorts, so it is best to start with
an image near the center of the bending range"
([Spine User Guide](https://esotericsoftware.com/spine-weights)). A part that
bends both ways should be drawn straight. If you make the art, make it
straight, then pose it with the bones.

If the art is already drawn bent, bind it as drawn and test bending it
further the same way first. That direction runs out first. In a test, two
tail meshes that were drawn curled held 100 degrees at each joint against the
curl. Bent further into the curl, 2 to 4 triangles flipped at 80 degrees.

### A part that folds over itself

Where a mesh overlaps itself, the CLI's renders draw the triangle that comes
later in `triangleIndexBytes` on top. The Rive Renderer does not promise that
order on every device: its atomic mode, a fallback for a GPU without raster
ordering, does not support a mesh that overlaps itself. So for a tail that
curls over its own base, or a forearm that folds onto the upper arm:

- If the file must look the same on every device, cut the part into two
  images where it crosses and join them with a seam (see
  [Seams between layers](#seams-between-layers)).
- If it stays one mesh, decide which end is in front. Sort the triangles so
  that end comes last, for example by where each triangle's centre lies along
  the bone chain.
- Check a `--screenshot` of the pose where the part crosses itself. An
  unsorted mesh shows a patchwork of both layers there.
- An edit in the Editor triangulates the mesh again, so check the order again
  after one.
- A limb that must cross itself in front in one pose and behind in another
  cannot be one mesh. Cut it into two images.

### Seams between layers

Two images that must move as one need the same motion where they meet: a part
cut into a front and a back layer, line art over its fill, a sleeve over an
arm.

- Let the back layer's art continue under the front layer, so no background
  shows between them.
- Make the strip where the layers overlap the same in both meshes: vertices
  at the same places on the artboard, the same share of each bone and the
  same triangles, from the front layer's cut edge to the end of the back
  layer's art. The simplest way is to compute the rows and the weights once
  in artboard space, for both layers together, and then write each mesh in
  its own terms: vertex `x`/`y` and `u`/`v` for that image, and weight
  `indices` in the order of that mesh's own `Tendon`s. Copying the packed
  numbers from one mesh to the other is right only when both images have the
  same size and position and list the same bones in the same order. In a
  test, a back layer that matched only along the cut edge moved away from the
  front layer under it by about 2% of the tail's width.
- Test it at the extreme poses: carry points on the seam through both meshes
  and measure how far apart they land. In a test, two layers of a tail that
  were meshed one at a time stepped apart by about 5% of the tail's width at
  a 35 degree bend. With the same vertices and weights they stayed together.

### Recipes per part

| Part | Pattern |
|---|---|
| Round eye that deforms | A centre vertex, spokes to the rim as forced edges, 1 or 2 rings between. 20 to 24 outline points, 30 to 40 vertices in all |
| Eye white, iris, pupil | 8 to 14 outline points and a centre vertex. 1 bone |
| Upper eyelid, open | A strip of two rows, 4 to 6 points on each edge, joined across. No other interior vertices |
| Closed eyelid with a lash line | Many outline points along the lash edge, one interior row just above it, few points on the rest |
| Lashes, brows, thin strokes | A ladder: pairs of vertices across the stroke, about one stroke width outside the ink, 1.5 to 3 stroke widths apart |
| Mouth, lip line | Dense along the lip line and at the corners, sparse in the skin around it. Mirrored. Upper and lower lip have the same structure |
| Nose | 16 to 20 outline points and 3 to 6 interior points down the middle. An outline alone gives thin triangles |
| Ear | Its own mesh: 6 to 12 outline points, a forced edge from base to tip, a row at the base where it hinges. 2 bones |
| Head or face base | Outline on the hair or fur edge, 12 to 25 points. A ring of 6 to 12 around each eye socket. A row that follows the mouth line. Features 2 to 3 times denser than cheeks. Mirrored. 30 to 80 vertices |
| Limb | Rows across the bone: 0.2 to 0.5 limb widths apart at each joint, 1 or 2 on each straight section. A forced line along the bone, or two lines at 1/3 and 2/3 of the width on a wide limb. At a plain rounded end, a fan of triangles from one vertex |
| Tail, long bending part | Rows every 0.5 to 1 width, all across the tail, with a row on each joint of its bone chain. A tail with few bones bends only at its joints: follow [Rows at joints](#rows-at-joints) there and keep the rows 0.5 to 1 width apart between them. Where it must curl tighter, usually toward the tip, use shorter bones and put the rows closer |
| Hair strand | Its own mesh and its own bone chain |
| Torso | Rows at the shoulders, the waist and the hips. Lines at 1/3 and 2/3 of the width, so the chest can swell when it breathes. A clean row at the neckline. Mirrored |
| Collar, band | A strip: rows across the band with a centre vertex, and a row at any V-shaped dip. Never a fan from outline points alone |
| Cloth: skirt, cape | Rows and columns along the flow of the cloth |

### Audit a mesh before you show it

A mesh can pass `--verify` and still be a grid. Measure it with a script that
reads `scene.rml` and the texture. The vertex budget is a limit: exceed it
only for a pose that fails without more vertices. The other numbers on this
page are Rive's starting points, and the pose test overrides them. `rive inspect <project-dir> --json` prints
each mesh's decoded triangles.

| Check | Pass |
|---|---|
| Vertex count against the budget: the formula plus 3 for each joint row, or the top of the recipe's range | within it |
| Art above 10% alpha outside the mesh | none |
| Transparent share of the mesh's area | about 20% or less |
| Triangles that cover almost no art | none |
| Interior edges that are exactly horizontal or vertical | few. Most of them means a grid |
| Smallest angles, on bending parts | median 30 degrees or more |
| Rows at each joint the rig bends | present, with a vertex at the pivot |
| Bones per vertex, and each vertex's total | mostly 1 or 2, total 255 |
| Rest pose: `--screenshot --advance=0` against the image before it had a mesh | no pixel moved, apart from resampling on a few edge pixels |
| Triangles that flip at the extreme poses | none |
| A part that folds over itself, at that pose | the end meant to be in front is on top |
| Layers that share a seam, at the extreme poses | points on the seam land in the same place in both meshes |

Then look. Draw the triangles over the texture and check that edges follow
the drawn lines: a mesh can pass every number and still have no vertex on an
eyelid. Key a test animation that bends each joint past its range, and take a
`--screenshot` with `--advance` at each extreme pose. A capture plays the
artboard's default state machine, or the first animation when it has none
(see [gotchas.md](gotchas.md#without-a-state-machine-an-artboard-is-half-alive)).
In a rig that already has a state machine or other animations, the capture
can show something else, so run the test in a copy where the test animation
is the one that plays. To count flipped triangles, skin the vertices in your
script the way [Skinning](#skinning) describes and compare each triangle's
signed area with its rest value.

## 3D

Rive draws real 3D. For 3D content (models, cameras, lights, depth), use it
rather than faking depth with 2D shapes:

- **A script draws the scene into a GPU canvas.** `context.gpuCanvas()`
  gives a render target; WGSL shaders, pipelines, depth buffers and
  textures do the rest. See [gpu.md](gpu.md) and
  [animascript/api/gpu.md](animascript/api/gpu.md).
- **`Mat4` is the camera.** `Mat4.perspective` and `Mat4.lookAt` build the
  projection and view; see [animascript/api/mat4.md](animascript/api/mat4.md).
- **Meshes, skins and animation data ship as blobs**, a `.glb` or a packed
  `.bin`, read with the `buffer` library; see
  [assets.md](assets.md#bulk-bytes-belong-in-a-blob). The `mesh_skin_as`
  sample (`rive samples`) loads a skinned `.glb`.
- **Live artboards can be textures in the scene**, for screens, signs or a
  HUD; see [gpu-performance.md](gpu-performance.md#live-artboards-inside-a-3d-scene).
- **Write it in AnimaScript.** Per-frame maths runs many times faster than
  in Luau; see [gpu-performance.md](gpu-performance.md#luau-or-animascript).
- **On the web**, `@rive-app/webgl2` draws a GPU canvas only with
  `enableGPUCanvas: true` and without `useOffscreenRenderer`. Otherwise the
  file loads in immediate mode and the 3D draws nothing.

### A rigid object in a picture

A car, a prop or a device painted in an image can turn toward the cursor as
one solid. Outline points with a depth guessed from their `x` read as a
stretched picture when it turns. Build a low-poly model of the object
instead:

- **Vertices on real corners and creases.** Put a vertex on each corner of
  the object and along each crease where two of its planes meet. Edges run
  along the creases and the silhouette. Do not lay a grid or evenly spaced
  columns over the picture: their vertices miss the creases, so the planes
  bend.
- **One plane per triangle.** Every triangle lies in one flat plane of the
  object, such as a door, a window or the roof. A vertex on a crease belongs
  to both planes.
- **True 3D positions from a fitted camera.** Fit a camera (yaw, pitch, roll,
  focal length) and a box of the object's real size to the visible corners
  with least squares, and define each plane in 3D. A vertex's position is
  where its view ray meets its plane, so every vertex projects back onto its
  place in the image. A depth model can check the order of the depths. It is
  not the source of the positions.

Turn the model with a rigid 3D rotation about its centre, then project it
with the fitted camera. Draw it in a GPU canvas with a depth buffer, with the
image as its texture; see [gpu.md](gpu.md). For the texture coordinate, pass
each vertex's rest position in 3D to the fragment shader and project it there
with the fitted camera. A UV stored per vertex is right only at the vertices.
Between them the texture slides on every plane that does not face the camera.

A script can also draw the planes with `drawImageMesh` and no GPU canvas (see
[animascript/api/renderer.md](animascript/api/renderer.md)). That call stores
a UV per vertex, so split each plane into small cells to keep the slide
small. Splitting inside one plane is fine: every new vertex lies in that
plane, so the object stays rigid. In a test, a box in a 900 px picture
turned 12 degrees. With one cell on each face its surface details slid up to
3 px. With 4 by 4 cells they stayed within 1 px. The slide grows with the
turn and with a wider lens. A convex object needs no depth buffer: skip the
planes that face away from the camera.

When the pointer drives the turn, keep it small and ease it back to rest when
the pointer leaves. Attach shadows and lights to the model's planes so they
move with it. A car took 43 vertices on 16 planes.

### A head turn from a front drawing

A face drawn from the front can turn about 20 degrees each way and stay a 2D
rig that a designer edits. The picture has no depth, so give it one: decide
how far each point of the face sticks out toward the viewer, then move each
point sideways by that depth. For a turn of `yaw`, a point at depth `z` and
at `x` from the head's centre line moves to `x * cos(yaw) + z * sin(yaw)`.

- **Depth.** The outline is depth 0. The tip of the nose or muzzle is the
  deepest point. In between, fit an egg shape to the outline and add a bump
  for the nose. Points at the same depth get the same weights.
- **Face Turn.** One bone that slides sideways. Weight each vertex of the head
  mesh to it by `depth / deepest depth`, from 0 on the outline to 100% at the
  nose tip. At the full turn it travels `deepest depth * sin(yaw)`.
- **The drawn edge.** The mesh outline sits just outside the art. Add a ring
  of vertices on the drawn edge of the head, also at depth 0. Without it the
  drawn edge slides off the silhouette as the face stretches, by about 2% of
  the head's width in a test.
- **Parts behind the outline.** Ears set back on the head, or hair at the back,
  lie behind depth 0. Keep them as separate images behind the head and slide
  them the other way, by their own depth times `sin(yaw)`. They need no mesh.
- **Narrowing.** Scale a node around the head's centre line by `cos(yaw)` in
  x. Put Face Turn, the parts behind the outline, and a second bone inside it.
  Give every vertex inside the drawn edge the rest of its weight on that
  second bone. The outline and the ring on the drawn edge stay on Head Base.
  The inside of the face then narrows and the drawn edge stays.
  Everything inside the scaled node travels less, so divide the travel of
  Face Turn and of the parts behind the outline by `cos(yaw)`.
- **Keys.** Key every moving property at the centre and at both extremes. A
  property keyed on one side only stands still for the other half of the turn.
  The scale follows `cos(yaw)`, which is not a straight line: with three
  linear keys the face is about 1.5% too narrow halfway through a 20 degree
  turn. For a turn that is even in angle, ease the two scale segments instead
  of adding keys: from the centre key to an extreme,
  `<CubicEaseInterpolator x1="0.2" y1="0" x2="0.55" y2="0.11"/>` is within
  0.03% of the scale on that turn, and the segment into the centre takes the
  mirror, `x1="0.45" y1="0.89" x2="0.8" y2="1"`.
- **Layers on the face.** An eye or a mouth drawn as its own image has to ride
  the surface under it. Give it the weights of the head mesh at that place.

The first sibling draws on top, so the head image comes before the parts
behind it:

```xml
<Node x="400" y="400" name="Head Pivot" id="0:50">
    <Image assetId="0:21" name="Head" id="0:23">
        <!-- the mesh, skinned to Head Base, Face Turn and Narrow Bone -->
    </Image>
    <RootBone length="40" name="Head Base" id="0:30"/>
    <Node name="Narrow" id="0:52">
        <RootBone length="40" name="Narrow Bone" id="0:32"/>
        <RootBone length="40" name="Face Turn" id="0:31"/>
        <Node name="Ears Slide" id="0:51">
            <Image assetId="0:20" name="Ears" id="0:22"/>
        </Node>
    </Node>
</Node>
```

The animation keys three properties: `x` of Face Turn (`propertyKey` 90), `x`
of Ears Slide (`propertyKey` 13) and `scaleX` of Narrow (`propertyKey` 16).

Measured on a test head against the real 3D head turned up to 20 degrees:

| Rig | Share of the true motion |
|---|---|
| The whole face slides by one amount | 63% |
| Weights by depth | 87% |
| Weights by depth, back parts slide the other way | 89% |
| Weights by depth, back parts slide the other way, narrowing | 93% |

Spine riggers build the same turn from a control bone and a back bone that
moves the opposite way
([Mix and match example](https://esotericsoftware.com/spine-examples-mix-and-match)).

A 2D rig cannot show surface the drawing does not have. The test stopped at
20 degrees. A bigger turn needs art for the far side that was never drawn.

### A 3D-looking turn from a 2D rig

Only if you want it as a 2D rig: stylized art that a designer edits with the
Editor's 2D tools, such as a gem or a coin turning. Put the depth in the
hierarchy, so one eased rotation moves every point:

- A **Tilt** node with `scaleY` = sin(pitch) squashes a flat ring into the
  ellipse seen from that pitch. Key `scaleY` to change the pitch.
- A **Spin** node inside it turns the ring. Key only its `rotation`.
- The shape sits inside Spin, drawn flat as seen from above.
  `transformAffectsStroke="false"` keeps its line width even through the
  squash.

A square turning on a plane seen from 30 degrees above (sin 30° = 0.5):

```xml
<Node x="200" y="150" name="Ring" id="0:80">
    <Node scaleY="0.5" name="Tilt" id="0:81">
        <Node name="Spin" id="0:82">
            <Shape name="Square" id="0:90">
                <PointsPath isClosed="true" name="Path" id="0:91">
                    <StraightVertex x="60" y="0"/>
                    <StraightVertex x="0" y="60"/>
                    <StraightVertex x="-60" y="0"/>
                    <StraightVertex x="0" y="-60"/>
                </PointsPath>
                <Stroke thickness="2" transformAffectsStroke="false" name="Edge">
                    <SolidColor colorValue="FFE0E0E0" name="C"/>
                </Stroke>
            </Shape>
        </Node>
    </Node>
</Node>
<LinearAnimation loopValue="loop" fps="60" duration="120" name="Turn" id="0:95">
    <KeyedObject objectId="0:82">
        <KeyedProperty propertyKey="15">
            <KeyFrameDouble value="0" frame="0" interpolationType="cubic">
                <CubicEaseInterpolator x1="0.42" y1="0" x2="0.58" y2="1"/>
            </KeyFrameDouble>
            <KeyFrameDouble value="1.5707964" frame="120"/>
        </KeyedProperty>
    </KeyedObject>
</LinearAnimation>
```

Two keys turn the whole shape. A path with points on several rings, such as a
gem facet between its top and its girdle, cannot sit inside one Spin. Give each
ring its own Ring, Tilt and Spin with a `RootBone` on it, skin the path, and
bind each point at weight 255 to its ring's bone, with the tendon equal to
that bone's world transform at setup ([Skinning](#skinning)). Then:

- **A point split between bones on different rings** moves to the average
  of the two motions and leaves both rings.
- **A skinned path ignores its shape's transform.** Moving or scaling the
  `Shape` does nothing; move or scale the nodes above the bones.
- **Faces that turn away still draw.** Hide them with opacity `hold` keys.

## Solo

A `Solo` shows exactly one of its children at a time:

```xml
<Solo activeComponentId="0:62" name="Icon States" id="0:60">
    <Shape name="Idle" id="0:61">...</Shape>
    <Shape name="Active" id="0:62">...</Shape>
    <Shape name="Error" id="0:63">...</Shape>
</Solo>
```

`activeComponentId` names the visible child; the rest are not drawn. It is
animatable and bindable, so keying it switches states in a timeline, and binding
it lets data pick the variant — which is how icon sets and multi-state badges
are built without a state machine.

Keying it takes `KeyFrameId` on propertyKey 296, not `KeyFrameDouble` — a
reference is not a number, and the wrong keyframe type does nothing at all:

```xml
<KeyedObject objectId="0:60">
    <KeyedProperty propertyKey="296">
        <KeyFrameId value="0:61" frame="0"/>
        <KeyFrameId value="0:62" frame="30"/>
        <KeyFrameId value="0:63" frame="60"/>
    </KeyedProperty>
</KeyedObject>
```

`hold` is the right interpolation here, and it is the default, so these need no
`interpolationType`. See
[format.md](format.md#the-keyframe-type-must-match-the-property).

A `Solo` is a `Node`, so it positions and transforms its children normally.
Inside a layout box it is transparent: only the **active** child takes part in
the layout, so switching variants reflows the box around the one showing. See
[layout.md](layout.md#groups-and-solos-inside-a-layout).

## Tags

`Tag` is editor organisation — labels for filtering the hierarchy. Any component
can carry tag ids:

```xml
<Tag name="Interactive" id="0:70"/>
<Tag name="Generated" id="0:71"/>

<Shape tagIds="0:70-0:71" name="Button" id="0:14">
    ...
</Shape>
```

`tagIds` is a dash-separated list, the same form as bind paths. Tags carry a
`hidden`/`locked`/`filtered` flag set of their own.

Nothing at runtime reads tags, so they cost nothing in the `.riv`. They are
worth setting anyway: a large file is far easier for a designer to navigate
afterwards if its parts are labelled.
