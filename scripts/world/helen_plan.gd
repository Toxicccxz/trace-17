extends RefCounted
## Shared dimensions of the house. The overall width and the split between the
## garage wing and the entrance wing follow the building outline on the public
## map (about 10.4 m, garage on the west). Everything inside is inferred.
## x runs along the street with east to the right, z towards the street.
const SKIN := -3.40            # outside of the west wall
const WEST := -3.20            # inside of the west wall
const EAST := 6.80
const HALL := 1.63             # finished west wall of the front hall
const BAY := 1.48              # garage side of the same partition
const ENTRY := 3.40            # middle of the double front door
const ARCH := Vector2(2.83,4.28) # opening between dining and family room
const GARAGES: Array[float] = [-2.05,.33]
const LEAF := 2.08             # clear width of each garage door
const LIFT := 2.16             # and its height
const WINDOWS: Array[float] = [-2.05,.33,4.40]
const REAR_WINDOWS: Array[float] = [-1.12,3.93]
# The tiled passage lies behind the garage. Its builder keeps local numbers.
const PASSAGE := Vector3(-1.614,0,-4.185)
const NOOK := -.904            # room side of the passage partition
const SIDE_DOOR := 6.709       # z of the door from the passage to the lane
