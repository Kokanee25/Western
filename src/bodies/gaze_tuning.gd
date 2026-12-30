class_name GazeTuning
extends Resource
## How a man with a talking face (tools/faces/talking_face.py) looks at things: his eyes first, his
## head for the rest, as people do (eyes lead in tens of milliseconds, the head follows in a few
## hundred, the eyes counter-turning to stay on the target meanwhile; the head takes most of a
## large turn once it's held). Edit config/gaze.tres. Used by FaceGaze.

## Degrees his eyes turn at a look shape's full weight (MakeHuman's eye units: about 19).
@export var eye_range := 19.0
## Under this (degrees, from where his body faces) only the eyes move; past it his head starts.
@export var eye_comfort := 10.0
## The share of a held look his head ends up taking.
@export var head_share := 0.75
## How far his head turns over his pose (degrees): left/right, up/down.
@export var head_yaw_max := 65.0
@export var head_pitch_max := 30.0
## Time constants (seconds): his eyes to a new angle (a saccade), his head after them.
@export var eye_time := 0.035
@export var head_time := 0.18
## Small flicks while he holds a look (degrees), every so often (seconds, low..high).
@export var micro := 0.5
@export var micro_every := Vector2(0.6, 1.8)
## Looking at a face within `dart_near` (m), his eyes go about it (#2127 step 4): one eye, the other, the
## mouth, a new one every so often (seconds, low..high). Half the width between the eyes and the drop to the
## mouth (m; the angle is the distance's); `dart_mouth` the share of darts that go to the mouth, more
## (`dart_mouth_talking`) while that face is talking.
@export var dart_near := 4.0
@export var dart_every := Vector2(0.35, 1.3)
@export var dart_eye := 0.032
@export var dart_mouth_drop := 0.07
@export var dart_mouth := 0.2
@export var dart_mouth_talking := 0.45
## Blinks every so often (seconds, low..high), each `blink_time` long: his lids shut over `blink_shut` of
## it, stay shut `blink_held` of it and open over the rest (a blink shuts about twice as fast as it opens);
## with the chance `blink_double` another follows at once; and one, with the chance `blink_shift_chance`,
## when his look jumps further than `blink_on_shift` degrees.
@export var blink_every := Vector2(2.5, 6.0)
@export var blink_time := 0.24
@export var blink_shut := 0.3
@export var blink_held := 0.12
@export var blink_double := 0.12
@export var blink_on_shift := 25.0
@export var blink_shift_chance := 0.6
