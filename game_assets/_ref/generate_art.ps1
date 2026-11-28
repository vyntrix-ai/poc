# Rafi Tone - generate professional game art with Quiver (rive illustrate)
# Spends Rive AGENT CREDITS from your workspace: 20 generations.
# Run from:  C:\Users\Amit.Kar\Documents\Rive\game_assets
# Output goes OUTSIDE the project (..\rafi_art) so the raw files don't get
# compiled into the game; Claude will integrate them into scene.rml.

$out = "..\rafi_art"
New-Item -ItemType Directory -Force $out | Out-Null
$style = "polished modern 2D mobile game art, cel shading with soft gradients and subtle highlights, clean bold outlines, child friendly, vibrant colors, transparent background"

function Gen($name, $size, $prompt) {
    Write-Host "== $name"
    rive illustrate $prompt --style="$style" --size=$size --artboard=$name --out="$out\$name.rml" --no-stream
}

# ---------- Robot (built in parts so arms and head can animate) ----------
Gen "robot_torso"   "300x420" "friendly red cartoon robot body without head and without arms, rounded red chest with a glowing light-blue letter R badge, grey striped metal legs, red boots, standing, front view"
Gen "robot_head"    "260x260" "cute red cartoon robot head only, big glossy eyes, pink cheeks, happy smile, two thin antennae with glowing yellow tips, small grey ear bolts, front view"
Gen "robot_arm"     "90x260"  "single cartoon robot arm only, grey segmented metal arm hanging straight down vertically, red round hand at the bottom, shoulder joint at the top"
Gen "robot_arm_inhaler" "120x380" "single grey cartoon robot arm hanging straight down vertically, red hand holding an asthma inhaler canister attached to a clear plastic spacer tube, soft white child face mask at the bottom end"

# ---------- Animals (one per scene, facing right toward the robot) ----------
Gen "bear"   "360x420" "cute friendly brown bear cub standing on hind legs, curious happy expression, side three-quarter view facing right"
Gen "monkey" "340x400" "cute playful brown monkey with long curly tail, peach face, sitting and waving one arm, side three-quarter view facing right"
Gen "fox"    "420x340" "cute friendly orange fox with big fluffy white-tipped tail, sitting, side three-quarter view facing right"

# ---------- Shared animated props ----------
Gen "sun"    "320x320" "bright cartoon sun with soft glowing rays, no face"
Gen "cloud"  "420x200" "single fluffy white cartoon cloud with soft blue shading"
Gen "bird"   "140x90"  "small cartoon bird flying with wings spread, side view facing left, simple silhouette with soft colors"

# ---------- Scene 1: forest clearing (parallax layers back to front) ----------
Gen "forest_sky"   "1600x900" "daytime sky gradient from deep blue to pale blue, empty, no sun, no clouds"
Gen "forest_hills" "1600x500" "rolling soft green hills and distant pine forest silhouette, horizon strip, transparent sky above"
Gen "forest_trees" "1600x800" "row of lush cartoon forest trees at the left and right edges with an open clearing in the middle, transparent sky"
Gen "forest_front" "1600x260" "foreground grass strip with a sandy dirt path, small flowers, mushrooms and bushes at the edges"

# ---------- Scene 2: jungle ----------
Gen "jungle_back"  "1600x900" "bright jungle background, soft light through a dense distant canopy, misty green depth"
Gen "jungle_mid"   "1600x800" "jungle trees with hanging vines and big tropical leaves framing the left and right edges, open middle, transparent background"
Gen "jungle_front" "1600x260" "foreground jungle floor with large tropical leaves, ferns and flowers, transparent background"

# ---------- Scene 3: night forest with lanterns ----------
Gen "night_sky"    "1600x900" "magical night sky gradient with a glowing full moon and soft twinkling stars"
Gen "night_trees"  "1600x800" "dark enchanted forest trees framing the left and right edges with glowing hanging lanterns, open clearing in the middle, transparent background"
Gen "night_front"  "1600x260" "foreground night forest floor with glowing mushrooms and grass, transparent background"

Write-Host "Done. Files are in $out"
